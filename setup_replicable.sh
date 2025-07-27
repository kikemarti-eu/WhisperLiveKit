#!/bin/bash

# WhisperLiveKit Replicable Setup Script
# Este script configura WhisperLiveKit para uso con GPU de forma replicable

set -e  # Exit on any error

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🚀 WhisperLiveKit Replicable Setup Script${NC}"
echo "================================================"

# Verificar requisitos del sistema
check_system_requirements() {
    echo -e "${BLUE}🔍 Verificando requisitos del sistema...${NC}"
    
    # Verificar que estamos en el directorio correcto
    if [ ! -f "setup.py" ] || [ ! -f "INSTRUCTIONS.md" ]; then
        echo -e "${RED}❌ Error: Ejecuta este script desde el directorio WhisperLiveKit${NC}"
        exit 1
    fi
    
    # Verificar que uv está instalado
    if ! command -v uv &> /dev/null; then
        echo -e "${RED}❌ Error: uv no está instalado. Instala uv primero:${NC}"
        echo "   curl -LsSf https://astral.sh/uv/install.sh | sh"
        exit 1
    fi
    
    # Verificar GPU
    if command -v nvidia-smi &> /dev/null; then
        echo -e "${GREEN}✅ GPU NVIDIA detectada${NC}"
        nvidia-smi --query-gpu=name,memory.total --format=csv,noheader,nounits
    else
        echo -e "${YELLOW}⚠️  GPU NVIDIA no detectada - se usará CPU${NC}"
    fi
    
    echo -e "${GREEN}✅ Requisitos del sistema verificados${NC}"
}

# Configurar entorno virtual
setup_virtual_environment() {
    echo -e "${BLUE}📦 Configurando entorno virtual...${NC}"
    
    # Crear entorno virtual si no existe
    if [ ! -d ".venv" ]; then
        echo "   Creando entorno virtual uv..."
        uv venv
    fi
    
    # Activar entorno virtual
    source .venv/bin/activate
    
    # Instalar WhisperLiveKit en modo desarrollo
    if ! python -c "import whisperlivekit" 2>/dev/null; then
        echo "   Instalando WhisperLiveKit..."
        uv pip install -e .[simulstreaming,whisper]
    fi
    
    echo -e "${GREEN}✅ Entorno virtual configurado${NC}"
}

# Arreglar librerías CUDA
fix_cuda_libraries() {
    echo -e "${BLUE}🔧 Arreglando librerías CUDA...${NC}"
    
    CUDNN_LIB_DIR=".venv/lib/python3.11/site-packages/nvidia/cudnn/lib"
    
    if [ -d "$CUDNN_LIB_DIR" ]; then
        cd "$CUDNN_LIB_DIR"
        
        # Función para crear enlaces si el archivo fuente existe
        create_links() {
            local source_file="$1"
            local base_name="$2"
            
            if [ -f "$source_file" ]; then
                echo "   Creando enlaces para $base_name..."
                
                # Crear enlaces para versiones 9.x
                ln -sf "$source_file" "${base_name}.so.9.1.0"
                ln -sf "$source_file" "${base_name}.so.9.1"
                ln -sf "$source_file" "${base_name}.so.9"
                ln -sf "$source_file" "${base_name}.so"
                
                echo "   ✅ Enlaces creados para $base_name"
            else
                echo "   ⚠️  Archivo fuente no encontrado: $source_file"
            fi
        }
        
        # Crear enlaces para todas las librerías necesarias
        create_links "libcudnn_ops_infer.so.8" "libcudnn_ops"
        create_links "libcudnn_cnn_infer.so.8" "libcudnn_cnn"
        create_links "libcudnn_adv_infer.so.8" "libcudnn_adv"
        create_links "libcudnn.so.8" "libcudnn"
        
        cd - > /dev/null
        echo -e "${GREEN}✅ Librerías CUDA arregladas${NC}"
    else
        echo -e "${YELLOW}⚠️  Librerías cuDNN no encontradas - se usará CPU${NC}"
    fi
}

# Configurar variables de entorno
setup_environment_variables() {
    echo -e "${BLUE}🔧 Configurando variables de entorno...${NC}"
    
    # Configurar variables CUDA si están disponibles
    if python -c "import nvidia.cudnn" 2>/dev/null; then
        CUDNN_PATH=$(python -c "import nvidia.cudnn; print(nvidia.cudnn.__file__)" | sed 's/__init__.py//')
        export LD_LIBRARY_PATH="$CUDNN_PATH/lib:$LD_LIBRARY_PATH"
        echo -e "${GREEN}✅ Variables CUDA configuradas:${NC}"
        echo "   CUDNN_PATH: $CUDNN_PATH"
        echo "   LD_LIBRARY_PATH: $LD_LIBRARY_PATH"
    else
        echo -e "${YELLOW}⚠️  CUDA no disponible - configurando para CPU${NC}"
        export CUDA_VISIBLE_DEVICES=""
    fi
}

# Verificar que todo funciona
test_setup() {
    echo -e "${BLUE}🧪 Verificando configuración...${NC}"
    
    python -c "
import torch
print(f'✓ PyTorch version: {torch.__version__}')
print(f'✓ CUDA available: {torch.cuda.is_available()}')

if torch.cuda.is_available():
    print(f'✓ GPU: {torch.cuda.get_device_name(0)}')
    print(f'✓ CUDA Version: {torch.version.cuda}')
    try:
        print(f'✓ cuDNN Version: {torch.backends.cudnn.version()}')
        print('✅ Configuración GPU lista')
    except Exception as e:
        print(f'⚠️  cuDNN Error: {e}')
        print('   Configurando para CPU...')
        import os
        os.environ['CUDA_VISIBLE_DEVICES'] = ''
else:
    print('❌ CUDA no disponible - usando CPU')
" || {
    echo -e "${YELLOW}⚠️  Problemas con CUDA - configurando para CPU${NC}"
    export CUDA_VISIBLE_DEVICES=""
}

echo -e "${GREEN}✅ Configuración verificada${NC}"
}

# Crear scripts de inicio
create_startup_scripts() {
    echo -e "${BLUE}📝 Creando scripts de inicio...${NC}"
    
    # Script para iniciar servidor con GPU
    cat > start_gpu.sh << 'EOF'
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
EOF

    # Script para iniciar servidor con CPU
    cat > start_cpu.sh << 'EOF'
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
EOF

    # Hacer ejecutables los scripts
    chmod +x start_gpu.sh start_cpu.sh
    
    echo -e "${GREEN}✅ Scripts de inicio creados${NC}"
}

# Función principal
main() {
    echo -e "${BLUE}🔧 Iniciando setup replicable...${NC}"
    
    check_system_requirements
    setup_virtual_environment
    fix_cuda_libraries
    setup_environment_variables
    test_setup
    create_startup_scripts
    
    echo ""
    echo -e "${GREEN}🎉 Setup completado exitosamente!${NC}"
    echo ""
    echo -e "${BLUE}📝 Comandos disponibles:${NC}"
    echo "   Para GPU: ./start_gpu.sh --model tiny --port 8001"
    echo "   Para CPU: ./start_cpu.sh --model tiny --port 8001"
    echo ""
    echo -e "${BLUE}📊 Información del sistema:${NC}"
    if command -v nvidia-smi &> /dev/null; then
        echo "   GPU: $(nvidia-smi --query-gpu=name --format=csv,noheader,nounits)"
        echo "   Memoria: $(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits) MB"
    else
        echo "   GPU: No disponible (usando CPU)"
    fi
    echo ""
    echo -e "${BLUE}💡 Recomendaciones:${NC}"
    echo "   - Para GPU: usa modelos tiny, base, o small"
    echo "   - Para CPU: usa solo modelos tiny o base"
    echo "   - Puerto por defecto: 8001"
    echo ""
    echo -e "${GREEN}✅ Setup replicable listo para usar${NC}"
}

# Ejecutar función principal
main 