#!/bin/bash

# Script de prueba para verificar que el setup GPU funciona

# Colores
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${BLUE}🧪 Test GPU Setup Script${NC}"
echo "=========================="

# Activar entorno virtual
source .venv/bin/activate

# Configurar variables CUDA
if python -c "import nvidia.cudnn" 2>/dev/null; then
    CUDNN_PATH=$(python -c "import nvidia.cudnn; print(nvidia.cudnn.__file__)" | sed 's/__init__.py//')
    export LD_LIBRARY_PATH="$CUDNN_PATH/lib:$LD_LIBRARY_PATH"
    echo -e "${GREEN}✅ Variables CUDA configuradas${NC}"
else
    echo -e "${YELLOW}⚠️  CUDA no disponible, usando CPU${NC}"
    export CUDA_VISIBLE_DEVICES=""
fi

# Probar PyTorch
echo -e "${BLUE}🔍 Probando PyTorch...${NC}"
python -c "
import torch
print(f'PyTorch version: {torch.__version__}')
print(f'CUDA available: {torch.cuda.is_available()}')
if torch.cuda.is_available():
    print(f'GPU: {torch.cuda.get_device_name(0)}')
    print(f'CUDA Version: {torch.version.cuda}')
    try:
        print(f'cuDNN Version: {torch.backends.cudnn.version()}')
        print('✅ CUDA/cuDNN funcionando correctamente')
    except Exception as e:
        print(f'❌ Error cuDNN: {e}')
else:
    print('⚠️  Usando CPU')
"

# Probar WhisperLiveKit
echo -e "${BLUE}🔍 Probando WhisperLiveKit...${NC}"
python -c "
import whisperlivekit
print('✅ WhisperLiveKit importado correctamente')
"

# Probar servidor (solo verificar que se puede iniciar)
echo -e "${BLUE}🔍 Probando servidor...${NC}"
timeout 10s whisperlivekit-server --model tiny --port 8002 --host localhost > /tmp/test_server.log 2>&1 &
SERVER_PID=$!

sleep 3

if kill -0 $SERVER_PID 2>/dev/null; then
    echo -e "${GREEN}✅ Servidor iniciado correctamente${NC}"
    kill $SERVER_PID 2>/dev/null
else
    echo -e "${RED}❌ Error iniciando servidor${NC}"
    echo "Log del servidor:"
    cat /tmp/test_server.log
fi

echo ""
echo -e "${GREEN}🎉 Test completado${NC}"
echo ""
echo -e "${BLUE}📝 Para usar el servidor:${NC}"
echo "   ./start_gpu.sh --model tiny --port 8001"
echo "   ./start_cpu.sh --model tiny --port 8001" 