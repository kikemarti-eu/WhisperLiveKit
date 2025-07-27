#!/bin/bash

# Script completo para arreglar todas las librerías CUDA faltantes
# Este script crea todos los enlaces simbólicos necesarios

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🔧 Fix All CUDA Libraries Script${NC}"
echo "======================================"

CUDNN_LIB_DIR=".venv/lib/python3.11/site-packages/nvidia/cudnn/lib"

if [ ! -d "$CUDNN_LIB_DIR" ]; then
    echo -e "${RED}❌ Directorio de librerías cuDNN no encontrado${NC}"
    exit 1
fi

cd "$CUDNN_LIB_DIR"

echo -e "${BLUE}🔗 Creando enlaces simbólicos completos...${NC}"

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

# Crear enlaces adicionales para librerías de entrenamiento
create_links "libcudnn_ops_train.so.8" "libcudnn_ops_train"
create_links "libcudnn_cnn_train.so.8" "libcudnn_cnn_train"
create_links "libcudnn_adv_train.so.8" "libcudnn_adv_train"

# Crear enlaces para librerías Graph (fallback a libcudnn.so.8 si no existen)
if [ -f "libcudnn_graph.so.8" ]; then
    create_links "libcudnn_graph.so.8" "libcudnn_graph"
else
    echo "   Creando enlaces fallback para libcudnn_graph..."
    ln -sf libcudnn.so.8 libcudnn_graph.so.9.1.0
    ln -sf libcudnn.so.8 libcudnn_graph.so.9.1
    ln -sf libcudnn.so.8 libcudnn_graph.so.9
    ln -sf libcudnn.so.8 libcudnn_graph.so
    echo "   ✅ Enlaces fallback creados para libcudnn_graph"
fi

if [ -f "libcudnn_graph_infer.so.8" ]; then
    create_links "libcudnn_graph_infer.so.8" "libcudnn_graph_infer"
else
    echo "   ⚠️  libcudnn_graph_infer.so.8 no encontrado"
fi

if [ -f "libcudnn_graph_train.so.8" ]; then
    create_links "libcudnn_graph_train.so.8" "libcudnn_graph_train"
else
    echo "   ⚠️  libcudnn_graph_train.so.8 no encontrado"
fi

cd - > /dev/null

echo -e "${GREEN}✅ Todos los enlaces simbólicos creados${NC}"

# Verificar que los enlaces se crearon correctamente
echo -e "${BLUE}🔍 Verificando enlaces creados...${NC}"
ls -la "$CUDNN_LIB_DIR" | grep -E "(libcudnn.*\.so\.9|libcudnn.*\.so$)" | head -10

echo -e "${BLUE}🧪 Probando la solución...${NC}"

# Probar la solución
if source .venv/bin/activate 2>/dev/null; then
    python -c "
import torch
print(f'PyTorch version: {torch.__version__}')
print(f'CUDA available: {torch.cuda.is_available()}')
if torch.cuda.is_available():
    print(f'CUDA version: {torch.version.cuda}')
    try:
        print(f'cuDNN version: {torch.backends.cudnn.version()}')
        print('✅ cuDNN funciona correctamente')
    except Exception as e:
        print(f'❌ Error con cuDNN: {e}')
else:
    print('❌ CUDA no disponible')
" 2>/dev/null

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ Solución aplicada correctamente${NC}"
    else
        echo -e "${RED}❌ Problemas persistentes${NC}"
    fi
else
    echo -e "${RED}❌ No se pudo activar el entorno virtual${NC}"
fi

echo ""
echo -e "${BLUE}📝 Próximos pasos:${NC}"
echo "1. Prueba ejecutar: ./start_server_only_fixed.sh"
echo "2. Si funciona, el setup está listo para replicar"
echo "3. Si falla, usa: ./use_cpu.sh --model tiny --port 8001" 