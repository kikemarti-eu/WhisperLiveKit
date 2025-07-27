#!/bin/bash
# Script para iniciar WhisperLiveKit con GPU

set -e

# Colores
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}🚀 Iniciando WhisperLiveKit con GPU...${NC}"

# Activar entorno virtual
source .venv/bin/activate

# Configurar variables CUDA
if python -c "import nvidia.cudnn" 2>/dev/null; then
    CUDNN_PATH=$(python -c "import nvidia.cudnn; print(nvidia.cudnn.__file__)" | sed 's/__init__.py//')
    export LD_LIBRARY_PATH="$CUDNN_PATH/lib:$LD_LIBRARY_PATH"
    echo -e "${GREEN}✅ GPU configurada${NC}"
else
    echo "⚠️  GPU no disponible, usando CPU"
    export CUDA_VISIBLE_DEVICES=""
fi

# Iniciar servidor
whisperlivekit-server "$@"
