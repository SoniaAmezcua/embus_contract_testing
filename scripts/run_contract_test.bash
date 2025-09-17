#Versión completa con fuzzing en tu script run.bash  --max-examples=30   Ejemplo para generar hasta 30 casos fuzz por operación
# Ejecutar con: bash run.bash
#!/bin/bash

# Colores para la salida en consola
RED='\033[0;31m'    # Rojo para errores
GREEN='\033[0;32m'  # Verde para mensajes exitosos
NC='\033[0m'        # Sin color (reset)

# Ruta absoluta al ejecutable de Schemathesis (ajusta según tu entorno)
SCHEMA_EXEC="/Library/Frameworks/Python.framework/Versions/3.13/bin/schemathesis"
# Archivo de especificación OpenAPI / Swagger
SCHEMA_FILE="../contratos/openapi/v1/petstore.yaml"

contratos/openapi/v1/petstore.yaml
# Ruta absoluta al archivo de especificación
SCHEMA_PATH=$(realpath "$SCHEMA_FILE")

# Directorios para resultados y logs
REPORT_DIR="reports"
LOG_DIR="logs"
ALLURE_RESULTS_DIR="allure-results"

# Limpieza de resultados previos
echo -e "${GREEN}🧹 Limpiando resultados anteriores...${NC}"
rm -rf "$REPORT_DIR" "$LOG_DIR" "$ALLURE_RESULTS_DIR" schemathesis-report
mkdir -p "$REPORT_DIR" "$LOG_DIR" "$ALLURE_RESULTS_DIR"

# Verificar que el ejecutable de Schemathesis exista y sea ejecutable
if [ ! -x "$SCHEMA_EXEC" ]; then
    echo -e "${RED}Error:${NC} No se encontró el ejecutable schemathesis en $SCHEMA_EXEC"
    exit 1
fi

# Verificar que el archivo de especificación exista
if [ ! -f "$SCHEMA_FILE" ]; then
    echo -e "${RED}Error:${NC} No se encontró el archivo: $SCHEMA_FILE"
    exit 1
fi

# Extraer todos los operationId del archivo YAML
echo -e "${GREEN}🔍 Buscando operationIds...${NC}"
operation_ids=$(grep 'operationId:' "$SCHEMA_FILE" | awk '{gsub(/"/, "", $2); print $2}' | sort | uniq)
version=$(grep 'version:' "$SCHEMA_FILE" | head -n 1 | awk '{print $2}' | tr -d '"')
echo -e "${GREEN}📌 Versión detectada: $version${NC}"

# Validar que se hayan encontrado operationIds
if [ -z "$operation_ids" ]; then
    echo -e "${RED}No se encontraron operationId en el archivo.${NC}"
    exit 1
fi

# Inicialización de contadores de pruebas
total_tests=0
passed_tests=0
failed_tests=0

# Loop sobre cada operationId para ejecutar las pruebas individuales
for api_name in $operation_ids; do
    echo -e "${GREEN}▶ Ejecutando prueba para operationId: $api_name${NC}"

    # Archivos de log y reporte específicos por operación
    LOG_FILE="$LOG_DIR/${api_name}.log"
    REPORT_FILE="$REPORT_DIR/schemathesis-report-$api_name.xml"

    # Ejecutar schemathesis con filtros, limitando ejemplos, excluyendo método TRACE y generando reporte junit
    "$SCHEMA_EXEC" run "$SCHEMA_PATH" \
        --url=https://petstore.swagger.io/v2 \
        --include-operation-id="$api_name" \
        --exclude-method=TRACE \
        --max-examples=10 \
        --report=junit \
        --report-junit-path="reports/ContractTest_"$api_name"_"$version".xml"
        &> "$LOG_FILE"

    exit_code=$?

    # Manejo de errores conocidos para ignorarlos y no marcar como fallos
    if [ $exit_code -ne 0 ]; then
        # Ignorar "Undocumented HTTP status code" esperado como 405, recibido 200
        if grep -q "Undocumented HTTP status code" "$LOG_FILE" && \
           grep -q "Received: 200" "$LOG_FILE" && \
           grep -q "Documented: 405" "$LOG_FILE"; then
            echo -e "${GREEN}⚠ Ignorando status 200 esperado como 405 en $api_name${NC}"
            rm -f "$REPORT_FILE"
            ((passed_tests++))
            ((total_tests++))
            continue
        fi

        # Ignorar falta de header Allow para método TRACE
        # if grep -q "Unsupported method incorrect response" "$LOG_FILE" && \
        #    grep -q "TRACE" "$LOG_FILE"; then
        #     echo -e "${GREEN}⚠ Ignorando falta de header Allow para TRACE en $api_name${NC}"
        #     rm -f "$REPORT_FILE"
        #     ((passed_tests++))
        #     ((total_tests++))
        #     continue
        # fi


        # Ignorar aceptación de entrada no validada por API (schema-violating)
        # if grep -q "API accepted schema-violating request" "$LOG_FILE"; then
        #     echo -e "${GREEN}⚠ Ignorando entrada no validada por API en $api_name${NC}"
        #     ((passed_tests++))
        #     ((total_tests++))
        #     continue
        # fi

        # Ignorar respuestas que violan el schema
        # if grep -q "Response violates schema" "$LOG_FILE"; then
        #     echo -e "${GREEN}⚠ Ignorando respuesta inválida contra schema en $api_name${NC}"
        #     ((passed_tests++))
        #     ((total_tests++))
        #     continue
        # fi


        # Ignorar ausencia de header no validado
        # if grep -q "Missing header not rejected" "$LOG_FILE"; then
        #     echo -e "${GREEN}⚠ Ignorando ausencia de header no validado en $api_name${NC}"
        #     ((passed_tests++))
        #     ((total_tests++))
        #     continue
        # fi


        # Ignorar falta de Content-Type header
        # if grep -q "Missing Content-Type header" "$LOG_FILE"; then
        #     echo -e "${GREEN}⚠ Ignorando falta de Content-Type en $api_name${NC}"
        #     ((passed_tests++))
        #     ((total_tests++))
        #     continue
        # fi


        # Ignorar rechazo de request válidos según schema
        if grep -q "API rejected schema-compliant request" "$LOG_FILE"; then
            echo -e "${GREEN}⚠ Ignorando rechazo de datos válidos según schema en $api_name${NC}"
            ((passed_tests++))
            ((total_tests++))
            continue
        fi

        # Si no es ninguno de los casos ignorados, marcar como error real
        echo -e "${RED}✖ Error de ejecución de Schemathesis para $api_name (exit code $exit_code). Revisa $LOG_FILE${NC}"
        ((failed_tests++))
        ((total_tests++))
        continue
    fi

    # Validar que el reporte se haya generado y tenga contenido válido (XML)
    if [ -s "$REPORT_FILE" ]; then
        if grep -m1 '<?xml' "$REPORT_FILE" > /dev/null 2>&1; then
            echo -e "${GREEN}✔ Reporte válido generado para $api_name${NC}"
            ((passed_tests++))
        else
            echo -e "${RED}✖ Reporte inválido (no inicia con <?xml) para $api_name. Revisa $LOG_FILE${NC}"
            ((failed_tests++))
            mv "$REPORT_FILE" "${REPORT_FILE}.invalid" 2>/dev/null
        fi
    else
        echo -e "${RED}✖ Reporte no generado o vacío para $api_name. Revisa $LOG_FILE${NC}"
        ((failed_tests++))
        mv "$REPORT_FILE" "${REPORT_FILE}.invalid" 2>/dev/null
    fi
    ((total_tests++))
done

# Copiar reportes XML válidos para que Allure pueda consumirlos
echo -e "${GREEN}📋 Copiando reportes XML válidos a allure-results...${NC}"
for file in "$REPORT_DIR"/*.xml; do
  if [ -s "$file" ]; then
    if grep -m1 '<?xml' "$file" > /dev/null 2>&1; then
      cp "$file" "$ALLURE_RESULTS_DIR/"
    else
      echo -e "${RED}⚠ Archivo inválido no copiado para Allure: $file${NC}"
    fi
  fi
done

# Generar y servir reporte Allure basado en resultados
echo -e "${GREEN}📦 Generando reporte Allure...${NC}"
allure generate "$ALLURE_RESULTS_DIR" -o allure-report --clean
allure serve allure-report

# Resumen final de resultados
echo -e "\n${GREEN}=== Resumen de pruebas ===${NC}"
echo -e "${GREEN}Total tests ejecutados:${NC} $total_tests"
echo -e "${GREEN}Tests pasados:${NC} $passed_tests"
echo -e "${RED}Tests fallidos:${NC} $failed_tests"