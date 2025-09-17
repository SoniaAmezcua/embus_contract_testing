# 📦 Pruebas de Contrato

Este proyecto contiene pruebas de contrato para los servicios del backend de **Nombre_proyecto**, utilizando **CodeceptJS** con **TypeScript** y estructura modular para facilitar el mantenimiento, escalabilidad y soporte multientorno.

* Instalación
Clonarlo desde el repositorio y luego instalar las dependencias:
git clone .

* Dependencias
pip3 install schemathesis
brew install allure

* Ejecutar pruebas
bash run_contract_test.bash


## 📚 Estructura del Proyecto
configs/                 # Archivos de configuración general de Schemathesis           
contratos/             # Contratos versionados por tipo (OpenAPI / GraphQL)
scripts/                 # Scripts de ejecución automatizada


## 🧪 Convención de Archivos
schema_openapi.yaml → nombre del contrato OpenAPI para cada release o API versionada.
schema.graphql → nombre del esquema GraphQL.
schemathesis-config.yaml → configuración reutilizable de Schemathesis (por ejemplo, parámetros globales).
run_contract_tests.bash → script principal de ejecución.


📞 Contacto
Para soporte técnico, dudas o mejoras, contactar al equipo de QA Backend – Nombre del proyecto.