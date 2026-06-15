# TP Final SOR2 - Observabilidad de contenedores Docker

Trabajo Final Integrador de **Sistemas Operativos y Redes 2**.

El proyecto implementa un laboratorio de observabilidad para analizar cómo cambia el tiempo de respuesta de una aplicación web containerizada cuando se aplican límites de CPU y memoria mediante Docker/cgroups. El stack permite recolectar métricas, visualizarlas en dashboards y disparar alertas ante degradación de rendimiento.

## Pregunta de investigación

> ¿Cómo cambia el tiempo de respuesta de una aplicación web en Docker cuando se le restringen CPU y memoria con cgroups, y puede Prometheus alertar esa degradación antes de que el usuario la note?

## Objetivo

Diseñar, implementar y evaluar un entorno de observabilidad basado en Docker, Prometheus, Grafana y cAdvisor para comparar el comportamiento de una aplicación Flask en tres escenarios de recursos:

| Escenario | CPU | Memoria | Descripción |
|---|---:|---:|---|
| A | Sin límite explícito | Sin límite explícito | Baseline |
| B | 0.50 CPU | 256 MB | Límite moderado |
| C | 0.25 CPU | 128 MB | Límite agresivo |

## Stack utilizado

- Docker
- Docker Compose
- Flask
- Gunicorn
- prometheus_client
- Prometheus
- Grafana
- cAdvisor
- hey
- Windows CMD

## Servicios

| Servicio | Contenedor | Puerto host | URL |
|---|---|---:|---|
| Aplicación Flask | `sor2-flask-app` | 5000 | http://localhost:5000 |
| Prometheus | `sor2-prometheus` | 9090 | http://localhost:9090 |
| Grafana | `sor2-grafana` | 3000 | http://localhost:3000 |
| cAdvisor | `sor2-cadvisor` | 8081 | http://localhost:8081/containers/ |

> Nota: cAdvisor se publica en el puerto `8081` del host porque durante la implementación el puerto `8080` no estaba disponible. Internamente, Prometheus sigue consultando a cAdvisor por `cadvisor:8080`.

## Estructura del proyecto

```text
tp/
├── app/
│   ├── app.py
│   ├── requirements.txt
│   ├── Dockerfile
│   └── .dockerignore
├── prometheus/
│   ├── prometheus.yml
│   └── alert_rules.yml
├── grafana/
│   └── dashboards/
├── load/
│   ├── escenario_a_baseline.bat
│   ├── escenario_b_moderado.bat
│   ├── escenario_c_agresivo.bat
│   ├── escenario_a_baseline.sh
│   ├── escenario_b_moderado.sh
│   └── escenario_c_agresivo.sh
├── evidencias/
├── docs/
├── docker-compose.yml
└── README.md
```

## Requisitos previos

Antes de ejecutar el proyecto se necesita tener instalado:

1. Docker Desktop.
2. Docker Compose.
3. Git, opcional.
4. hey para pruebas de carga.

Verificación rápida:

```cmd
docker --version
docker compose version
hey -h
```

Si `hey` no está instalado en el PATH, se puede ejecutar desde la ubicación de Go:

```cmd
%USERPROFILE%\go\bin\hey.exe -h
```

## Aplicación de prueba

La aplicación está desarrollada en Flask y expone endpoints simples para simular disponibilidad, carga de CPU, consumo de memoria y métricas Prometheus.

| Endpoint | Descripción |
|---|---|
| `/` | Información general |
| `/health` | Verificación de disponibilidad |
| `/cpu?seconds=0.5` | Simula carga de CPU |
| `/memory?mb=50&seconds=2` | Simula consumo de memoria |
| `/metrics` | Expone métricas para Prometheus |

Dependencias principales:

```txt
Flask==3.0.3
prometheus_client==0.20.0
gunicorn==22.0.0
```

## Construir la imagen

Desde la raíz del proyecto:

```cmd
docker build -t sor2-flask-observabilidad:1.0 ./app
```

## Levantar el stack

```cmd
docker compose up -d
```

Verificar contenedores:

```cmd
docker compose ps
```

Verificar la aplicación:

```cmd
curl.exe http://localhost:5000/health
```

Verificar Prometheus:

```text
http://localhost:9090/targets
```

Targets esperados:

- `prometheus`
- `flask_app`
- `cadvisor`

Verificar Grafana:

```text
http://localhost:3000
```

Verificar cAdvisor:

```text
http://localhost:8081/containers/
```

## Configuración de escenarios

Los escenarios se ejecutan modificando el servicio `app` dentro de `docker-compose.yml`.

### Escenario A - Baseline sin límites

```yaml
  app:
    build:
      context: ./app
    image: sor2-flask-observabilidad:1.0
    container_name: sor2-flask-app
    ports:
      - "5000:5000"
    environment:
      - PORT=5000
```

### Escenario B - Límite moderado

```yaml
  app:
    build:
      context: ./app
    image: sor2-flask-observabilidad:1.0
    container_name: sor2-flask-app
    ports:
      - "5000:5000"
    environment:
      - PORT=5000
    cpus: "0.50"
    mem_limit: 256m
```

### Escenario C - Límite agresivo

```yaml
  app:
    build:
      context: ./app
    image: sor2-flask-observabilidad:1.0
    container_name: sor2-flask-app
    ports:
      - "5000:5000"
    environment:
      - PORT=5000
    cpus: "0.25"
    mem_limit: 128m
```

Después de cambiar los límites, recrear solo la aplicación:

```cmd
docker compose up -d --no-deps --force-recreate app
```

Verificar límites aplicados:

```cmd
docker inspect sor2-flask-app --format="{{.HostConfig.Memory}}"
docker inspect sor2-flask-app --format="{{.HostConfig.NanoCpus}}"
```

Valores esperados:

| Escenario | Memory | NanoCpus |
|---|---:|---:|
| A | 0 | 0 |
| B | 268435456 | 500000000 |
| C | 134217728 | 250000000 |

## Ejecutar prueba de carga con hey

La misma prueba se ejecuta en los tres escenarios para que la comparación sea consistente.

```cmd
hey -n 100 -c 10 "http://localhost:5000/cpu?seconds=0.5"
```

Si `hey` no está en el PATH:

```cmd
%USERPROFILE%\go\bin\hey.exe -n 100 -c 10 "http://localhost:5000/cpu?seconds=0.5"
```

Parámetros:

| Parámetro | Valor |
|---|---:|
| Requests totales | 100 |
| Concurrencia | 10 |
| Endpoint | `/cpu?seconds=0.5` |

## Scripts de carga

En la carpeta `load` se incluyen scripts para automatizar la recolección de evidencias.

Para Windows CMD:

```cmd
load\escenario_a_baseline.bat
load\escenario_b_moderado.bat
load\escenario_c_agresivo.bat
```

Para Git Bash, WSL o Linux:

```bash
bash load/escenario_a_baseline.sh
bash load/escenario_b_moderado.sh
bash load/escenario_c_agresivo.sh
```

Importante: los scripts no modifican automáticamente `docker-compose.yml`. Antes de ejecutar cada script se debe verificar que el escenario correspondiente esté configurado.

Cada script guarda:

- límites Docker;
- estado OOMKilled antes y después;
- `cpu.stat` antes y después;
- resultado de `hey`;
- `docker stats`;
- logs de la aplicación;
- verificación `/health`.

## Métricas principales

### Estado de la aplicación

```promql
up{job="flask_app"}
```

### Requests por segundo

```promql
sum(rate(flask_http_requests_total[5m]))
```

### Latencia p95

```promql
histogram_quantile(0.95, sum(rate(flask_http_request_duration_seconds_bucket[5m])) by (le)) * 1000
```

### CPU del contenedor

```promql
rate(container_cpu_usage_seconds_total{container_label_com_docker_compose_service="app"}[5m])
```

### Memoria del contenedor

```promql
container_memory_usage_bytes{container_label_com_docker_compose_service="app"} / 1024 / 1024
```

### Errores HTTP 5xx

```promql
sum(rate(flask_http_requests_total{http_status=~"5.."}[5m]))
```

## CPU throttling

Durante la implementación se observó que cAdvisor no exponía en Prometheus las métricas clásicas:

```promql
container_cpu_cfs_throttled_periods_total
container_cpu_cfs_periods_total
```

Por ese motivo, el CPU throttling se mide directamente desde cgroups:

```cmd
docker exec sor2-flask-app cat /sys/fs/cgroup/cpu.stat
```

Campos utilizados:

| Campo | Significado |
|---|---|
| `nr_throttled` | Cantidad de veces que el cgroup fue limitado por CPU |
| `throttled_usec` | Tiempo total limitado por CPU en microsegundos |

## OOM

Para verificar si el contenedor fue terminado por falta de memoria:

```cmd
docker inspect sor2-flask-app --format="{{.State.OOMKilled}}"
```

## Alertas

Las reglas de alerta se encuentran en:

```text
prometheus/alert_rules.yml
```

Alertas configuradas:

| Alerta | Descripción |
|---|---|
| `FlaskAppDown` | La aplicación no está disponible para Prometheus |
| `FlaskLatenciaP95Alta` | La latencia p95 supera el umbral definido |
| `FlaskErrores5xx` | La aplicación devuelve errores HTTP 5xx |
| `FlaskMemoriaAlta` | El contenedor supera el umbral de memoria definido |

La alerta `FlaskLatenciaP95Alta` fue validada y llegó al estado `FIRING`.

## Resultados principales

Resultados obtenidos con:

```cmd
hey -n 100 -c 10 "http://localhost:5000/cpu?seconds=0.5"
```

| Métrica | Escenario A | Escenario B | Escenario C |
|---|---:|---:|---:|
| CPU límite | Sin límite | 0.50 CPU | 0.25 CPU |
| Memoria límite | Sin límite | 256 MB | 128 MB |
| Total prueba | 14.5902 s | 16.2765 s | 18.1605 s |
| Average | 1.4052 s | 1.5372 s | 1.7363 s |
| Latencia p95 | 1.7526 s | 1.9885 s | 2.1923 s |
| Requests/sec | 6.8539 | 6.1438 | 5.5065 |
| Status 200 | 100 | 100 | 100 |
| delta nr_throttled | 0 | 162 | 182 |
| delta throttled_sec | 0 s | 13.93 s | 25.55 s |
| OOMKilled | false | false | false |

## Interpretación resumida

Los resultados muestran una degradación progresiva al restringir los recursos del contenedor. El escenario A, sin límites explícitos, obtuvo el mejor rendimiento. El escenario B presentó una degradación moderada y el escenario C mostró la mayor degradación, con mayor latencia p95, menor cantidad de requests por segundo y mayor tiempo acumulado de CPU throttling.

No se registraron eventos OOM en ninguno de los tres escenarios. Por lo tanto, para esta prueba la degradación principal estuvo asociada a la restricción de CPU y no al agotamiento de memoria.

## Pausar el trabajo

```cmd
docker compose stop
```

## Reanudar el trabajo

```cmd
cd C:\Users\Llombardi\Desktop\TrabajoPracticoFinal\tp
docker compose up -d
docker compose ps
curl.exe http://localhost:5000/health
```

## Apagar y limpiar contenedores

```cmd
docker compose down
```

Esto elimina los contenedores, pero conserva archivos, imágenes y configuraciones locales.
