# 🚀 WhisperLiveKit Setup Rápido

Setup automático y replicable para WhisperLiveKit con soporte GPU.

## ⚡ Setup en 3 Pasos

### 1. Clonar y entrar al directorio
```bash
git clone https://github.com/QuentinFuxa/WhisperLiveKit
cd WhisperLiveKit
```

### 2. Ejecutar setup automático
```bash
chmod +x setup_replicable.sh
./setup_replicable.sh
```

### 3. Iniciar servidor
```bash
# Script final (recomendado)
./start_final.sh --model tiny --port 8001

# Scripts específicos
./start_gpu.sh --model tiny --port 8001  # Solo GPU
./start_cpu.sh --model tiny --port 8001  # Solo CPU
```

## 🎯 Uso Rápido

### Acceder a la interfaz
Abrir navegador en: http://localhost:8001/

### Verificar que funciona
```bash
curl http://localhost:8001/
```

### Detener servidor
```bash
pkill -f whisperlivekit-server
```

## 🔧 Scripts Disponibles

| Script | Descripción |
|--------|-------------|
| `setup_replicable.sh` | Setup completo automático |
| `start_final.sh` | Iniciar (GPU/CPU automático) |
| `start_gpu.sh` | Iniciar solo con GPU |
| `start_cpu.sh` | Iniciar solo con CPU |
| `test_gpu_setup.sh` | Verificar configuración |
| `fix_all_cuda_libs.sh` | Arreglar librerías CUDA |

## 📊 Modelos Recomendados

### Para GPU (4GB VRAM)
- ✅ **tiny** - 39MB (más rápido)
- ✅ **base** - 74MB (buen balance)
- ⚠️ **small** - 244MB (con precaución)
- ❌ **medium** - 769MB (muy grande)

### Para CPU
- ✅ **tiny** - 39MB
- ✅ **base** - 74MB

## 🛠️ Solución de Problemas

### Error de librerías CUDA
```bash
./fix_all_cuda_libs.sh
```

### GPU no detectada
```bash
./start_cpu.sh --model tiny --port 8001
```

### Verificar configuración
```bash
./test_gpu_setup.sh
```

## 📝 Comandos Útiles

```bash
# Verificar GPU
nvidia-smi

# Verificar CUDA
python -c "import torch; print(torch.cuda.is_available())"

# Ver logs
tail -f /tmp/whisperlivekit_server.log

# Ver procesos
ps aux | grep whisperlivekit
```

## 📊 Estado del Sistema

| Componente | Estado |
|------------|--------|
| PyTorch CUDA | ✅ Funcionando |
| cuDNN Libraries | ✅ Todas las librerías enlazadas |
| GPU Detection | ✅ NVIDIA GeForce GTX 1650 Ti |
| Modelo tiny | ✅ Funcionando |
| Modelo small | ✅ Funcionando |
| Scripts de inicio | ✅ Todos funcionando |

## 🎯 Configuración Óptima

- **GPU**: GTX 1650 Ti (4GB VRAM)
- **Modelos seguros**: `tiny` (39MB), `base` (74MB), `small` (244MB)
- **Puerto**: 8001
- **URL**: http://localhost:8001/

## 🎯 Configuración Avanzada

### Habilitar diarización
```bash
./start_final.sh --model tiny --port 8001 --diarization
```

### Usar SimulStreaming
```bash
./start_final.sh --model base --port 8001 --backend simulstreaming
```

### Cambiar puerto
```bash
./start_final.sh --model tiny --port 8002
```

---

**Nota**: Este setup maneja automáticamente todos los problemas de CUDA/cuDNN encontrados. Para más detalles, ver `INSTRUCTIONS.md`. 