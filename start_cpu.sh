#!/bin/bash
# Script para iniciar WhisperLiveKit con CPU

set -e

# Colores
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}🖥️  Iniciando WhisperLiveKit con CPU...${NC}"

# Activar entorno virtual
source .venv/bin/activate

# Configurar para CPU
export CUDA_VISIBLE_DEVICES=""
export PYTORCH_CUDA_ALLOC_CONF="max_split_size_mb:128"

echo -e "${GREEN}✅ CPU configurada${NC}"

# Iniciar servidor
whisperlivekit-server "$@"
