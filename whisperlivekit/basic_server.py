from contextlib import asynccontextmanager
from fastapi import FastAPI, WebSocket, WebSocketDisconnect
from fastapi.responses import HTMLResponse, JSONResponse
from fastapi.middleware.cors import CORSMiddleware
from whisperlivekit import TranscriptionEngine, AudioProcessor, get_web_interface_html, parse_args
import asyncio
import logging
from datetime import datetime

logging.basicConfig(level=logging.INFO, format="%(asctime)s - %(levelname)s - %(message)s")
logging.getLogger().setLevel(logging.WARNING)
logger = logging.getLogger(__name__)
logger.setLevel(logging.DEBUG)

args = parse_args()
transcription_engine = None

@asynccontextmanager
async def lifespan(app: FastAPI):
    global transcription_engine
    transcription_engine = TranscriptionEngine(
        **vars(args),
    )
    yield

app = FastAPI(lifespan=lifespan)
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

@app.get("/")
async def get():
    return HTMLResponse(get_web_interface_html())


@app.get("/health")
async def health_check():
    """Health check endpoint for monitoring and load balancers."""
    global transcription_engine
    
    # Basic health check
    health_status = {
        "status": "healthy",
        "timestamp": datetime.now().isoformat(),
        "service": "whisperlivekit",
        "version": "0.2.2"
    }
    
    # Check if transcription engine is initialized
    if transcription_engine is not None:
        health_status["transcription_engine"] = "initialized"
    else:
        health_status["transcription_engine"] = "not_initialized"
        health_status["status"] = "degraded"
    
    return JSONResponse(content=health_status, status_code=200)


@app.get("/status")
async def status_check():
    """Detailed status endpoint with more information."""
    global transcription_engine
    
    status_info = {
        "status": "running",
        "timestamp": datetime.now().isoformat(),
        "service": "whisperlivekit",
        "version": "0.2.2",
        "endpoints": {
            "web_interface": "/",
            "websocket": "/asr",
            "health": "/health",
            "status": "/status"
        }
    }
    
    # Add transcription engine status
    if transcription_engine is not None:
        status_info["transcription_engine"] = {
            "status": "initialized",
            "model": getattr(transcription_engine, 'model', 'unknown'),
            "backend": getattr(transcription_engine, 'backend', 'unknown'),
            "diarization": getattr(transcription_engine, 'diarization', False)
        }
    else:
        status_info["transcription_engine"] = {
            "status": "not_initialized"
        }
    
    return JSONResponse(content=status_info, status_code=200)


async def handle_websocket_results(websocket, results_generator):
    """Consumes results from the audio processor and sends them via WebSocket."""
    try:
        async for response in results_generator:
            # Log transcription delta being sent to client
            transcribed_text = ""
            
            # Collect text from finalized lines
            if "lines" in response and response["lines"]:
                lines_text = " ".join([line.get("text", "") for line in response["lines"]])
                transcribed_text += lines_text
            
            # Add buffer text (partial transcriptions)
            if "buffer_transcription" in response and response["buffer_transcription"]:
                if transcribed_text:
                    transcribed_text += " "
                transcribed_text += response["buffer_transcription"]
            
            # Add diarization buffer text
            if "buffer_diarization" in response and response["buffer_diarization"]:
                if transcribed_text:
                    transcribed_text += " "
                transcribed_text += response["buffer_diarization"]
            
            # Log the transcription delta if there's text content
            if transcribed_text.strip():
                # Truncate text if longer than 100 characters (50 first + 50 last)
                if len(transcribed_text) > 100:
                    truncated_text = transcribed_text[:50] + "..." + transcribed_text[-50:]
                else:
                    truncated_text = transcribed_text
                
                logger.info(f"Sending transcription delta to client: '{truncated_text.strip()}'")
            
            await websocket.send_json(response)
        # when the results_generator finishes it means all audio has been processed
        logger.info("Results generator finished. Sending 'ready_to_stop' to client.")
        await websocket.send_json({"type": "ready_to_stop"})
    except WebSocketDisconnect:
        logger.info("WebSocket disconnected while handling results (client likely closed connection).")
    except Exception as e:
        logger.warning(f"Error in WebSocket results handler: {e}")


@app.websocket("/asr")
async def websocket_endpoint(websocket: WebSocket):
    
    global transcription_engine
    audio_processor = AudioProcessor(
        transcription_engine=transcription_engine,
        input_format=args.input_format,
    )
    await websocket.accept()
    logger.info(f"WebSocket connection opened with input format: {args.input_format}")
            
    results_generator = await audio_processor.create_tasks()
    websocket_task = asyncio.create_task(handle_websocket_results(websocket, results_generator))

    try:
        while True:
            message = await websocket.receive_bytes()
            await audio_processor.process_message(message)
    except KeyError as e:
        if 'bytes' in str(e):
            logger.warning(f"Client has closed the connection.")
        else:
            logger.error(f"Unexpected KeyError in websocket_endpoint: {e}", exc_info=True)
    except WebSocketDisconnect:
        logger.info("WebSocket disconnected by client during message receiving loop.")
    except Exception as e:
        logger.error(f"Unexpected error in websocket_endpoint main loop: {e}", exc_info=True)
    finally:
        
        logger.info("Cleaning up WebSocket endpoint...")
        if not websocket_task.done():
            websocket_task.cancel()
        try:
            await websocket_task
        except asyncio.CancelledError:
            logger.info("WebSocket results handler task was cancelled.")
        except Exception as e:
            logger.warning(f"Exception while awaiting websocket_task completion: {e}")
            
        await audio_processor.cleanup()
        logger.info("WebSocket endpoint cleaned up successfully.")

def main():
    """Entry point for the CLI command."""
    import uvicorn
    
    uvicorn_kwargs = {
        "app": "whisperlivekit.basic_server:app",
        "host":args.host, 
        "port":args.port, 
        "reload": False,
        "log_level": "info",
        "lifespan": "on",
    }
    
    ssl_kwargs = {}
    if args.ssl_certfile or args.ssl_keyfile:
        if not (args.ssl_certfile and args.ssl_keyfile):
            raise ValueError("Both --ssl-certfile and --ssl-keyfile must be specified together.")
        ssl_kwargs = {
            "ssl_certfile": args.ssl_certfile,
            "ssl_keyfile": args.ssl_keyfile
        }

    if ssl_kwargs:
        uvicorn_kwargs = {**uvicorn_kwargs, **ssl_kwargs}

    uvicorn.run(**uvicorn_kwargs)

if __name__ == "__main__":
    main()
