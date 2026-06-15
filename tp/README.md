# TP Final SOR2 - Observabilidad de contenedores Docker

## Tema

Observabilidad de contenedores Docker bajo restricciones de CPU y memoria usando Prometheus y Grafana.

## Pregunta de investigacion

¿Como cambia el tiempo de respuesta de una aplicacion web en Docker cuando se le restringen CPU y memoria con cgroups, y puede Prometheus alertar esa degradacion antes de que el usuario la note?

## Objetivo general

Analizar experimentalmente el impacto de limites de CPU y memoria sobre una aplicacion web containerizada, observando latencia, throughput, CPU throttling, uso de memoria y alertas generadas por Prometheus.

## Stack tecnologico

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

## Servicios y puertos

| Servicio | Contenedor | Puerto host | URL |
|---|---|---:|---|
| Flask | sor2-flask-app | 5000 | http://localhost:5000 |
| Prometheus | sor2-prometheus | 9090 | http://localhost:9090 |
| Grafana | sor2-grafana | 3000 | http://localhost:3000 |
| cAdvisor | sor2-cadvisor | 8081 | http://localhost:8081/containers/ |

Nota: cAdvisor se expone en el puerto 8081 del host porque el puerto 8080 no estaba disponible.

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

## Aplicacion Flask

La aplicacion expone los siguientes endpoints:

| Endpoint | Descripcion |
|---|---|
| `/` | Informacion general |
| `/health` | Verificacion de disponibilidad |
| `/cpu?seconds=0.5` | Simulacion de carga de CPU |
| `/memory?mb=50&seconds=2` | Simulacion de consumo de memoria |
| `/metrics` | Metricas para Prometheus |

## Instalacion de dependencias de Python

El archivo de dependencias se encuentra en:

```text
app/requirements.txt
```

Contenido:

```txt
Flask==3.0.3
prometheus_client==0.20.0
gunicorn==22.0.0
```

## Construccion de la imagen

```cmd
docker build -t sor2-flask-observabilidad:1.0 ./app
```

## Levantar el stack

```cmd
docker compose up -d
```

## Verificar contenedores

```cmd
docker compose ps
```

## Verificar aplicacion

```cmd
curl.exe http://localhost:5000/health
```

## Verificar Prometheus

Abrir:

```text
http://localhost:9090/targets
```

Targets esperados:

- prometheus
- flask_app
- cadvisor

## Verificar Grafana

Abrir:

```text
http://localhost:3000
```

Dashboard creado:

```text
SOR2 - Observabilidad Docker Flask
```

## Verificar cAdvisor

Abrir:

```text
http://localhost:8081/containers/
```

## Escenarios experimentales

### Escenario A - Baseline sin limites

La aplicacion se ejecuta sin limites explicitos de CPU ni memoria.

Fragmento del servicio `app`:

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

### Escenario B - Limite moderado

```yaml
    cpus: "0.50"
    mem_limit: 256m
```

### Escenario C - Limite agresivo

```yaml
    cpus: "0.25"
    mem_limit: 128m
```

Luego de cambiar los limites, recrear solo la app:

```cmd
docker compose up -d --no-deps --force-recreate app
```

## Prueba formal con hey

Comando utilizado en los tres escenarios:

```cmd
hey -n 100 -c 10 "http://localhost:5000/cpu?seconds=0.5"
```

Si hey no esta en el PATH:

```cmd
%USERPROFILE%\go\bin\hey.exe -n 100 -c 10 "http://localhost:5000/cpu?seconds=0.5"
```

## Scripts de carga

Se dejaron scripts en la carpeta `load`.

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

Importante: los scripts no modifican `docker-compose.yml`. Antes de ejecutar cada script se debe verificar que el escenario correspondiente tenga los limites correctos.

## Metricas principales

### Estado de la aplicacion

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

En este entorno cAdvisor no expuso las metricas clasicas:

```promql
container_cpu_cfs_throttled_periods_total
container_cpu_cfs_periods_total
```

Por ese motivo el CPU throttling se mide directamente desde cgroups:

```cmd
docker exec sor2-flask-app cat /sys/fs/cgroup/cpu.stat
```

Campos relevantes:

- `nr_throttled`
- `throttled_usec`

## OOM

```cmd
docker inspect sor2-flask-app --format="{{.State.OOMKilled}}"
```

## Alertas

Reglas configuradas en Prometheus:

- FlaskAppDown
- FlaskLatenciaP95Alta
- FlaskErrores5xx
- FlaskMemoriaAlta

La alerta `FlaskLatenciaP95Alta` fue validada y llego al estado FIRING.

## Resultados principales de hey

| Metrica | Escenario A | Escenario B | Escenario C |
|---|---:|---:|---:|
| Total prueba | 14.5902 s | 16.2765 s | 18.1605 s |
| Average | 1.4052 s | 1.5372 s | 1.7363 s |
| Latencia p95 | 1.7526 s | 1.9885 s | 2.1923 s |
| Requests/sec | 6.8539 | 6.1438 | 5.5065 |
| delta nr_throttled | 0 | 162 | 182 |
| delta throttled_sec | 0 s | 13.93 s | 25.55 s |
| OOMKilled | false | false | false |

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
