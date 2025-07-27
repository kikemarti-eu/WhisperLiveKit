# 🐧 Troubleshooting Linux - WhisperLiveKit

Problemas específicos de configuración en Linux y sus soluciones.

## 🚨 Problemas Críticos de CUDA/cuDNN

### Problema: PyTorch CPU-only en Linux
**Síntoma**: `PyTorch version: 2.7.1+cpu, CUDA available: False`

**Causa**: Instalación automática de PyTorch sin soporte CUDA

**Solución**:
```bash
# Desinstalar PyTorch CPU
pip uninstall torch torchvision torchaudio

# Instalar PyTorch con CUDA 12.1
pip install torch==2.3.1+cu121 torchvision==0.18.1+cu121 torchaudio==2.3.1+cu121 -f https://download.pytorch.org/whl/cu121/torch_stable.html
```

### Problema: Variables de entorno LD_LIBRARY_PATH
**Síntoma**: `Unable to load libcudnn_ops.so.9.1.0`

**Causa**: Linux no encuentra las librerías cuDNN en el path

**Solución automática**:
```bash
# El script setup_replicable.sh configura esto automáticamente
./setup_replicable.sh
```

**Solución manual**:
```bash
# Encontrar path de cuDNN
CUDNN_PATH=$(python -c "import nvidia.cudnn; print(nvidia.cudnn.__file__)" | sed 's/__init__.py//')

# Exportar variable
export LD_LIBRARY_PATH="$CUDNN_PATH/lib:$LD_LIBRARY_PATH"

# Hacer permanente (opcional)
echo 'CUDNN_PATH=$(python -c "import nvidia.cudnn; print(nvidia.cudnn.__file__)" | sed "s/__init__.py//")' >> ~/.bashrc
echo 'export LD_LIBRARY_PATH="$CUDNN_PATH/lib:$LD_LIBRARY_PATH"' >> ~/.bashrc
```

### Problema: Incompatibilidad versiones cuDNN
**Síntoma**: `Unable to load any of {libcudnn_ops.so.9.1.0, libcudnn_ops.so.9.1, libcudnn_ops.so.9, libcudnn_ops.so}`

**Causa**: PyTorch busca cuDNN 9.x pero el sistema tiene 8.x

**Solución automática**:
```bash
./fix_all_cuda_libs.sh
```

**Solución manual**:
```bash
cd .venv/lib/python3.11/site-packages/nvidia/cudnn/lib/

# Crear enlaces simbólicos para todas las librerías
ln -sf libcudnn_ops_infer.so.8 libcudnn_ops.so.9.1.0
ln -sf libcudnn_ops_infer.so.8 libcudnn_ops.so.9.1
ln -sf libcudnn_ops_infer.so.8 libcudnn_ops.so.9
ln -sf libcudnn_ops_infer.so.8 libcudnn_ops.so

# Repetir para todas las librerías necesarias...
```

### Problema: Librerías cuDNN Graph faltantes
**Síntoma**: `Unable to load any of {libcudnn_graph.so.9.1.0, libcudnn_graph.so.9.1, libcudnn_graph.so.9, libcudnn_graph.so}`

**Causa**: Las librerías Graph no existen en muchas instalaciones de cuDNN

**Solución**:
```bash
cd .venv/lib/python3.11/site-packages/nvidia/cudnn/lib/

# Crear enlaces fallback que apunten a la librería principal
ln -sf libcudnn.so.8 libcudnn_graph.so.9.1.0
ln -sf libcudnn.so.8 libcudnn_graph.so.9.1
ln -sf libcudnn.so.8 libcudnn_graph.so.9
ln -sf libcudnn.so.8 libcudnn_graph.so
```

## 🔧 Problemas de Permisos Linux

### Problema: Error de permisos al crear enlaces
**Síntoma**: `Permission denied` al ejecutar `fix_all_cuda_libs.sh`

**Solución**:
```bash
# Verificar ownership del directorio
ls -la .venv/lib/python3.11/site-packages/nvidia/cudnn/lib/

# Si es necesario, cambiar ownership
sudo chown -R $USER:$USER .venv/

# Ejecutar el script de nuevo
./fix_all_cuda_libs.sh
```

### Problema: Scripts sin permisos de ejecución
**Síntoma**: `Permission denied` al ejecutar scripts

**Solución**:
```bash
# Dar permisos de ejecución a todos los scripts
chmod +x *.sh

# O individualmente
chmod +x setup_replicable.sh
chmod +x start_gpu.sh
chmod +x start_cpu.sh
chmod +x test_gpu_setup.sh
chmod +x fix_all_cuda_libs.sh
```

## 🎯 Problemas Específicos de GPU en Linux

### Problema: GPU no detectada (drivers)
**Síntoma**: `nvidia-smi` no funciona

**Verificación**:
```bash
# Verificar drivers NVIDIA
nvidia-smi

# Verificar CUDA toolkit
nvcc --version

# Verificar dispositivos CUDA
ls /dev/nvidia*
```

**Solución**:
```bash
# Instalar drivers NVIDIA (Ubuntu/Debian)
sudo apt update
sudo apt install nvidia-driver-535

# Reiniciar sistema
sudo reboot
```

### Problema: CUDA no compatible con GPU
**Síntoma**: GPU detectada pero CUDA no funciona

**Verificación**:
```bash
# Verificar compatibilidad GPU
python -c "
import torch
print(f'CUDA available: {torch.cuda.is_available()}')
if torch.cuda.is_available():
    print(f'GPU: {torch.cuda.get_device_name(0)}')
    print(f'Compute capability: {torch.cuda.get_device_capability(0)}')
"
```

**Solución**: Usar CPU como fallback
```bash
./start_cpu.sh --model tiny --port 8001
```

## 🐍 Problemas de Entorno Virtual

### Problema: Conflictos entre entornos virtuales
**Síntoma**: Imports fallan o versiones incorrectas

**Solución**:
```bash
# Limpiar entorno completamente
rm -rf .venv/

# Recrear desde cero
./setup_replicable.sh
```

### Problema: Python no encuentra librerías
**Síntoma**: `ModuleNotFoundError` en runtime

**Verificación**:
```bash
# Verificar que estamos en el venv correcto
which python
pip list | grep torch
```

**Solución**:
```bash
# Activar entorno virtual
source .venv/bin/activate

# Reinstalar dependencias
pip install -r requirements.txt
```

## 📊 Diagnóstico Rápido Linux

### Script de diagnóstico completo
```bash
#!/bin/bash
echo "=== DIAGNÓSTICO WHISPERLIVEKIT LINUX ==="
echo "Sistema: $(uname -a)"
echo "Python: $(python --version)"
echo "GPU: $(nvidia-smi --query-gpu=name --format=csv,noheader,nounits 2>/dev/null || echo 'No detectada')"
echo "CUDA disponible: $(python -c 'import torch; print(torch.cuda.is_available())' 2>/dev/null || echo 'Error')"
echo "Entorno virtual: $VIRTUAL_ENV"
echo "Scripts ejecutables:"
ls -la *.sh | grep -E '^-r.xr.xr.x'
echo "=================================="
```

### Verificación post-setup
```bash
# Ejecutar después del setup
./test_gpu_setup.sh

# Si falla, verificar logs
tail -20 /tmp/whisperlivekit_server.log
```

## 🔄 Recovery automático

### Script de recovery completo
```bash
#!/bin/bash
echo "Iniciando recovery automático..."

# 1. Limpiar entorno
rm -rf .venv/

# 2. Setup completo
./setup_replicable.sh

# 3. Arreglar librerías
./fix_all_cuda_libs.sh

# 4. Test
./test_gpu_setup.sh

echo "Recovery completado"
```

---

**Nota**: La mayoría de estos problemas se resuelven automáticamente con `./setup_replicable.sh` y `./fix_all_cuda_libs.sh`.