#!/bin/bash

# Colores para la salida en consola
RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m'

# Ruta al ejecutable de Schemathesis (ajústalo según tu sistema)
SCHEMA_EXEC="/Library/Frameworks/Python.framework/Versions/3.13/bin/schemathesis"

# Archivo de esquema GraphQL
SCHEMA_FILE="../contratos/graphql/v1/schema.graphql"
SCHEMA_PATH=$(realpath "$SCHEMA_FILE")

# URL del endpoint a probar
GRAPHQL_URL="https://rickandmortyapi.com/graphql"

# Directorios
REPORT_DIR="reports"
LOG_DIR="logs"
ALLURE_RESULTS_DIR="allure-results"

# Limpieza
echo -e "${GREEN}🧹 Limpiando resultados anteriores...${NC}"
rm -rf "$REPORT_DIR" "$LOG_DIR" "$ALLURE_RESULTS_DIR" schemathesis-report
mkdir -p "$REPORT_DIR" "$LOG_DIR" "$ALLURE_RESULTS_DIR"

# Verificar existencia de binario y archivo schema
if [ ! -x "$SCHEMA_EXEC" ]; then
    echo -e "${RED}Error:${NC} No se encontró Schemathesis en $SCHEMA_EXEC"
    exit 1
fi

if [ ! -f "$SCHEMA_FILE" ]; then
    echo -e "${RED}Error:${NC} No se encontró el archivo: $SCHEMA_FILE"
    exit 1
fi

# Ejecutar prueba única para el schema completo
echo -e "${GREEN}▶ Ejecutando fuzzing GraphQL con schema local${NC}"

LOG_FILE="$LOG_DIR/graphql.log"
REPORT_FILE="$REPORT_DIR/schemathesis-graphql-report.xml"

"$SCHEMA_EXEC" run "$SCHEMA_PATH" \
    --url="$GRAPHQL_URL" \
    --max-examples=30 \
    --checks all \
    --report=junit \
    --report-junit-path="$REPORT_FILE" \
    &> "$LOG_FILE"


exit_code=$?

if [ $exit_code -ne 0 ]; then
    echo -e "${RED}✖ Schemathesis reportó errores. Revisa $LOG_FILE${NC}"
else
    echo -e "${GREEN}✔ Pruebas ejecutadas correctamente${NC}"
fi

# Copiar si es válido
if [ -s "$REPORT_FILE" ]; then
    if grep -m1 '<?xml' "$REPORT_FILE" > /dev/null 2>&1; then
        cp "$REPORT_FILE" "$ALLURE_RESULTS_DIR/"
    else
        echo -e "${RED}✖ Reporte inválido (no XML).${NC}"
        mv "$REPORT_FILE" "${REPORT_FILE}.invalid"
    fi
else
    echo -e "${RED}✖ Reporte no generado o vacío.${NC}"
fi

# Generar Allure report
echo -e "${GREEN}📦 Generando reporte Allure...${NC}"
allure generate "$ALLURE_RESULTS_DIR" -o allure-report --clean
allure serve allure-report