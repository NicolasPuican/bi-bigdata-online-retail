
# BI + Big Data para el análisis de cancelaciones – Online Retail II

**Curso:** Base de Datos Avanzadas y Big Data (BASAV)  
**Periodo:** 2026-2  
**NRC:** 19563

## 1. Descripción del proyecto

Este proyecto desarrolla una solución de Business Intelligence (BI) y Big Data para analizar las cancelaciones de transacciones comerciales utilizando el conjunto de datos **Online Retail II**.

La solución integra un almacén de datos dimensional en SQL Server, procesos de extracción y transformación de datos, visualización mediante Power BI y procesamiento distribuido con Apache Spark.

## 2. Problemática

El análisis de grandes volúmenes de transacciones comerciales requiere identificar patrones de cancelación, productos involucrados, comportamiento por país y evolución temporal.

Por ello, se plantea una solución que permita organizar, procesar y analizar la información para facilitar la interpretación de los datos y apoyar la toma de decisiones.

## 3. Objetivos

- Implementar un almacén de datos dimensional para organizar la información comercial.
- Desarrollar procesos de carga y transformación de datos.
- Analizar las cancelaciones mediante consultas SQL.
- Construir indicadores y dashboards en Power BI.
- Aplicar procesamiento de datos con Apache Spark.
- Evaluar el rendimiento de las consultas mediante experimentos.

## 4. Tecnologías utilizadas

| Tecnología | Aplicación |
|---|---|
| SQL Server | Almacén de datos y consultas |
| SQL | Procesos de carga, transformación y análisis |
| Power BI Desktop | Indicadores y dashboards |
| Python | Desarrollo del procesamiento de datos |
| PySpark | Procesamiento distribuido |
| Google Colab | Ejecución de notebooks Spark |
| Parquet | Almacenamiento de datos procesados |
| GitHub | Control de versiones y documentación |

## 5. Estructura del repositorio

```text
bi-bigdata-online-retail/
│
├── CONSULTAS/
│   ├── 05_usp_CargaMaestra.sql
│   ├── 09_memoria_sqlserver.sql
│   ├── CARGADEDIMENSIONES.sql
│   ├── CATALOGODENOPRODUCTOS.sql
│   ├── CREARESQUEMASYMOVERELSTAGING.sql
│   ├── ConsultaDeCalendarioCompletado.sql
│   ├── ConsultasInforme.sql
│   ├── ConsultasParaVerEltiempoDeEjecucion.sql
│   └── ...
│
├── SPARK/
│   └── Spark_OnlineRetail.ipynb
│
├── LICENSE
├── .gitignore
└── README.md
```

## 6. Requisitos y entorno de ejecución

| Tecnología | Versión / Entorno |
|---|---|
| SQL Server | 2025 RTM (17.0.1000.7), Developer Edition (64-bit) |
| SQL Server Management Studio (SSMS) | 22.10.2+224.12217.157 |
| Power BI Desktop | 2.160.1151.0 (64-bit), noviembre de 2026 |
| Python | 3.13.18 |
| Apache Spark / PySpark | 4.0.5 |
| Google Colab | 2 núcleos y 13.6 GB de RAM |

## 7. Recursos complementarios

- **Dashboard Power BI:** archivo PBIX entregado mediante Google Drive.
- **Evidencias del proyecto:** documento con capturas de los procesos, resultados y visualizaciones.

Los archivos complementarios se comparten mediante enlaces de acceso autorizados para fines académicos.

## 8. Componentes de la solución

### 8.1. Business Intelligence

Se implementa un almacén de datos dimensional en SQL Server, acompañado de procesos de carga y transformación. Posteriormente, se utiliza Power BI para construir indicadores y dashboards orientados al análisis de las cancelaciones.

### 8.2. Big Data

Se utiliza Apache Spark mediante PySpark en Google Colab para procesar y analizar los datos. Asimismo, se emplea el formato Parquet para el almacenamiento de información procesada.

## 9. Estado de los experimentos

| Experimento | Estado |
|---|---|
| EXP-01 | Realizado |
| EXP-02 | Realizado |
| EXP-03 | Realizado |
| EXP-04 | Realizado |
| EXP-05 | Pendiente |

Los resultados y las conclusiones experimentales se incorporarán en la documentación final del proyecto.

## 10. Fuente de datos

Chen, D. (2012). **Online Retail II**. UCI Machine Learning Repository.

https://doi.org/10.24432/C5CG6D

El conjunto de datos se utiliza con fines académicos y de investigación. Los archivos originales de datos no se incluyen en este repositorio.

## 11. Integrantes

- Martinez Rios, Otto Morgan
- Martinez Mayhuasca, Alexander
- Puican Carrion, Josué Nicolás
- Yauri Cruz, Sebastian Alejandro

## 12. Licencia

El código fuente de este repositorio se distribuye bajo la licencia MIT. Consulta el archivo `LICENSE` para conocer sus condiciones.
