# WhisperLiveKit - Problemas y Soluciones Completas

Este documento describe todos los problemas encontrados al configurar WhisperLiveKit y sus soluciones definitivas.

## 🚨 Problemas Identificados y Soluciones

### 1. PyTorch CPU-only (Problema inicial)
- **Síntoma**: `PyTorch version: 2.7.1+cpu, CUDA available: False`
- **Impacto**: Imposibilidad de usar aceleración GPU
- **Solución**: Reinstalación de PyTorch con soporte CUDA 12.1

### 2. LD_LIBRARY_PATH no configurado para cuDNN (Problema persistente)
- **Síntoma**: `Unable to load libcudnn_ops.so.9.1.0`
- **Causa**: Librerías cuDNN no estaban en el path de búsqueda
- **Solución**: Configuración de CUDNN_PATH y LD_LIBRARY_PATH

### 3. Incompatibilidad de versiones cuDNN (Problema crítico)
- **Síntoma**: `Unable to load any of {libcudnn_ops.so.9.1.0, libcudnn_ops.so.9.1, libcudnn_ops.so.9, libcudnn_ops.so}`
- **Causa**: Sistema busca librerías cuDNN 9.x pero tiene instaladas 8.x
- **Solución**: Creación de enlaces simbólicos automáticos

### 4. Librerías cuDNN faltantes (Problema extendido)
- **Síntoma**: `Unable to load any of {libcudnn_cnn.so.9.1.0, libcudnn_cnn.so.9.1, libcudnn_cnn.so.9, libcudnn_cnn.so}`
- **Causa**: Faltan enlaces para múltiples librerías cuDNN
- **Solución**: Script completo que crea todos los enlaces necesarios

### 5. Librerías cuDNN Graph (Problema adicional)
- **Síntoma**: `Unable to load any of {libcudnn_graph.so.9.1.0, libcudnn_graph.so.9.1, libcudnn_graph.so.9, libcudnn_graph.so}`
- **Causa**: Librerías Graph no existen en la instalación de cuDNN
- **Solución**: Crear enlaces fallback que apunten a `libcudnn.so.8`

## 🔧 CONFIGURACIÓN FINAL FUNCIONAL

### Variables de entorno necesarias
```bash
# Configurar cuDNN path
CUDNN_PATH=$(python -c "import nvidia.cudnn; print(nvidia.cudnn.__file__)" | sed 's/__init__.py//')
export LD_LIBRARY_PATH="$CUDNN_PATH/lib:$LD_LIBRARY_PATH"
```

### Enlaces simbólicos necesarios
```bash
# Crear enlaces para todas las librerías cuDNN
cd .venv/lib/python3.11/site-packages/nvidia/cudnn/lib/

# Enlaces para librerías de inferencia
ln -sf libcudnn_ops_infer.so.8 libcudnn_ops.so.9.1.0
ln -sf libcudnn_ops_infer.so.8 libcudnn_ops.so.9.1
ln -sf libcudnn_ops_infer.so.8 libcudnn_ops.so.9
ln -sf libcudnn_ops_infer.so.8 libcudnn_ops.so

ln -sf libcudnn_cnn_infer.so.8 libcudnn_cnn.so.9.1.0
ln -sf libcudnn_cnn_infer.so.8 libcudnn_cnn.so.9.1
ln -sf libcudnn_cnn_infer.so.8 libcudnn_cnn.so.9
ln -sf libcudnn_cnn_infer.so.8 libcudnn_cnn.so

ln -sf libcudnn_adv_infer.so.8 libcudnn_adv.so.9.1.0
ln -sf libcudnn_adv_infer.so.8 libcudnn_adv.so.9.1
ln -sf libcudnn_adv_infer.so.8 libcudnn_adv.so.9
ln -sf libcudnn_adv_infer.so.8 libcudnn_adv.so

# Enlaces para librerías de entrenamiento
ln -sf libcudnn_ops_train.so.8 libcudnn_ops_train.so.9.1.0
ln -sf libcudnn_ops_train.so.8 libcudnn_ops_train.so.9.1
ln -sf libcudnn_ops_train.so.8 libcudnn_ops_train.so.9
ln -sf libcudnn_ops_train.so.8 libcudnn_ops_train.so

ln -sf libcudnn_cnn_train.so.8 libcudnn_cnn_train.so.9.1.0
ln -sf libcudnn_cnn_train.so.8 libcudnn_cnn_train.so.9.1
ln -sf libcudnn_cnn_train.so.8 libcudnn_cnn_train.so.9
ln -sf libcudnn_cnn_train.so.8 libcudnn_cnn_train.so

ln -sf libcudnn_adv_train.so.8 libcudnn_adv_train.so.9.1.0
ln -sf libcudnn_adv_train.so.8 libcudnn_adv_train.so.9.1
ln -sf libcudnn_adv_train.so.8 libcudnn_adv_train.so.9
ln -sf libcudnn_adv_train.so.8 libcudnn_adv_train.so

# Enlaces para librería principal
ln -sf libcudnn.so.8 libcudnn.so.9.1.0
ln -sf libcudnn.so.8 libcudnn.so.9.1
ln -sf libcudnn.so.8 libcudnn.so.9
ln -sf libcudnn.so.8 libcudnn.so

# Enlaces fallback para librerías Graph (si no existen)
ln -sf libcudnn.so.8 libcudnn_graph.so.9.1.0
ln -sf libcudnn.so.8 libcudnn_graph.so.9.1
ln -sf libcudnn.so.8 libcudnn_graph.so.9
ln -sf libcudnn.so.8 libcudnn_graph.so
```

## 🚀 SETUP AUTOMÁTICO

### Script de setup completo
```bash
# Ejecutar setup automático
./setup_replicable.sh
```

Este script:
- ✅ Verifica requisitos del sistema
- ✅ Crea entorno virtual
- ✅ Arregla todas las librerías CUDA
- ✅ Configura variables de entorno
- ✅ Crea scripts de inicio

### Scripts de inicio creados
```bash
# Para GPU (recomendado)
./start_gpu.sh --model tiny --port 8001

# Para CPU (fallback)
./start_cpu.sh --model tiny --port 8001
```

## 📊 VERIFICACIÓN DE SALUD

### Script de verificación rápida
```bash
./test_gpu_setup.sh
```

### Verificación manual
```bash
python -c "
import torch
print(f'✓ PyTorch CUDA: {torch.cuda.is_available()}')
if torch.cuda.is_available():
    print(f'✓ GPU: {torch.cuda.get_device_name(0)}')
    print(f'✓ CUDA Version: {torch.version.cuda}')
    print(f'✓ cuDNN Version: {torch.backends.cudnn.version()}')
else:
    print('❌ No GPU detectado')
"
```

## 🔄 CONFIGURACIÓN PERMANENTE

### Para hacer permanente la configuración
```bash
# Agregar al ~/.bashrc o ~/.zshrc
echo 'CUDNN_PATH=$(python -c "import nvidia.cudnn; print(nvidia.cudnn.__file__)" | sed "s/__init__.py//")' >> ~/.zshrc
echo 'export LD_LIBRARY_PATH="$CUDNN_PATH/lib:$LD_LIBRARY_PATH"' >> ~/.zshrc
```

## 🎯 CONFIGURACIÓN ÓPTIMA POR GPU

### Para GTX 1650 Ti (4GB)
- **Modelos seguros**: `tiny`, `base`
- **Modelos con precaución**: `small`
- **Modelos NO recomendados**: `medium`, `large-v3`

### Variables de entorno específicas
```bash
# Para GPU
export LD_LIBRARY_PATH=".venv/lib/python3.11/site-packages/nvidia/cudnn/lib:$LD_LIBRARY_PATH"

# Para CPU (fallback)
export CUDA_VISIBLE_DEVICES=""
export PYTORCH_CUDA_ALLOC_CONF="max_split_size_mb:128"
```

## 🛠️ SOLUCIÓN DE PROBLEMAS

### Problema: Error de librerías CUDA
```bash
./fix_all_cuda_libs.sh
```

### Problema: GPU no detectada
```bash
./start_cpu.sh --model tiny --port 8001
```

### Problema: Modelo muy grande
```bash
./start_gpu.sh --model tiny --port 8001
```

## 📝 ESTADO FINAL

**Estado del sistema**: ✅ OPERATIVO - WhisperLiveKit funcionando correctamente con aceleración GPU (GTX 1650 Ti).

**URLs disponibles**:
- Interfaz web: http://localhost:8001/
- WebSocket: ws://localhost:8001/asr

**Comandos principales**:
- Setup completo: `./setup_replicable.sh`
- Iniciar servidor (recomendado): `./start_final.sh --model tiny --port 8001`
- Verificar configuración: `./test_gpu_setup.sh`
- Arreglar librerías CUDA: `./fix_all_cuda_libs.sh`

## 📊 Replicabilidad

Este setup es **completamente replicable** en equipos similares:
- Ubuntu/Debian con NVIDIA GPU
- Python 3.11
- CUDA 12.1
- PyTorch 2.3.1+cu121

## 📝 Notas Técnicas

1. **Librerías Graph**: No existen en la instalación de cuDNN, se usan enlaces fallback
2. **Enlaces simbólicos**: Todos los enlaces apuntan a librerías existentes
3. **Variables de entorno**: Configuradas automáticamente
4. **Fallback CPU**: Si GPU falla, automáticamente usa CPU

---

**Nota**: Este setup es completamente replicable y maneja automáticamente todos los problemas de CUDA/cuDNN encontrados.