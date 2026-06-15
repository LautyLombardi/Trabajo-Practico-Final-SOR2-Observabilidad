# Consultas y métricas del TP SOR2

## Paso 11 - Definición de métricas de observabilidad

Este documento resume las consultas y comandos que se utilizarán durante el trabajo para medir el comportamiento de la aplicación Flask containerizada bajo diferentes restricciones de CPU y memoria.

Las métricas principales del experimento serán:

- Estado de disponibilidad de la aplicación.
- Requests HTTP por segundo.
- Latencia p95.
- Uso de CPU del contenedor.
- Uso de memoria del contenedor.
- Errores HTTP 5xx.
- CPU throttling mediante cgroups.
- Eventos OOM mediante Docker.

El objetivo es utilizar estas métricas para comparar tres escenarios experimentales:

| Escenario | Descripción |
|---|---|
| A | Aplicación sin límites de recursos |
| B | Aplicación con límite moderado de CPU y memoria |
| C | Aplicación con límite agresivo de CPU y memoria |

---

## 1. Estado de la aplicación

Consulta PromQL:

```promql
up{job="flask_app"}
```

### Interpretación

Esta métrica indica si Prometheus puede consultar correctamente el endpoint `/metrics` de la aplicación Flask.

| Valor | Interpretación |
|---:|---|
| 1 | La aplicación está disponible para Prometheus |
| 0 | La aplicación no está disponible para Prometheus |

Esta consulta sirve como verificación básica de disponibilidad desde el punto de vista del sistema de monitoreo.

---

## 2. Requests por segundo

Consulta PromQL:

```promql
sum(rate(flask_http_requests_total[5m]))
```

### Interpretación

Esta consulta calcula la tasa promedio de requests HTTP por segundo recibidas por la aplicación durante los últimos cinco minutos.

Se utiliza para observar la carga que recibe la aplicación en cada escenario experimental. Durante las pruebas con generadores de carga como `hey` o `wrk`, este valor debería aumentar.

---

## 3. Latencia p95

Consulta PromQL:

```promql
histogram_quantile(0.95, sum(rate(flask_http_request_duration_seconds_bucket[5m])) by (le)) * 1000
```

### Interpretación

Esta consulta calcula la latencia p95 en milisegundos.

La latencia p95 indica que el 95% de las requests respondieron en un tiempo menor o igual al valor observado.

Por ejemplo:

| Valor | Interpretación |
|---:|---|
| 200 ms | El 95% de los pedidos respondió en 200 ms o menos |
| 500 ms | El 95% de los pedidos respondió en 500 ms o menos |
| 1000 ms | El 95% de los pedidos respondió en 1 segundo o menos |

Esta es una de las métricas centrales del TP, porque permite analizar cómo cambia el tiempo de respuesta cuando el contenedor tiene restricciones de CPU y memoria.

---

## 4. Uso de CPU del contenedor Flask

Consulta PromQL principal:

```promql
rate(container_cpu_usage_seconds_total{container_label_com_docker_compose_service="app"}[5m])
```

Consulta alternativa:

```promql
rate(container_cpu_usage_seconds_total{name=~".*sor2-flask-app.*"}[5m])
```

### Interpretación

Esta consulta mide el uso de CPU del contenedor de la aplicación Flask.

El valor representa uso de CPU en núcleos.

| Valor aproximado | Interpretación |
|---:|---|
| 0.10 | 10% de un núcleo |
| 0.50 | Medio núcleo |
| 1.00 | Un núcleo completo |

Esta métrica permite observar si la aplicación consume más CPU durante los endpoints de carga, especialmente `/cpu`.

---

## 5. Uso de memoria del contenedor Flask

Consulta PromQL principal:

```promql
container_memory_usage_bytes{container_label_com_docker_compose_service="app"} / 1024 / 1024
```

Consulta alternativa:

```promql
container_memory_usage_bytes{name=~".*sor2-flask-app.*"} / 1024 / 1024
```

### Interpretación

Esta consulta mide la memoria usada por el contenedor Flask en MB.

Se utilizará para comparar el consumo de memoria entre el escenario sin límites y los escenarios con límites moderados o agresivos.

Esta métrica será especialmente relevante al ejecutar el endpoint `/memory`, que simula presión de memoria dentro del contenedor.

---

## 6. Errores HTTP 5xx

Consulta PromQL:

```promql
sum(rate(flask_http_requests_total{http_status=~"5.."}[5m]))
```

### Interpretación

Esta consulta mide la tasa de errores HTTP 5xx por segundo.

Los errores 5xx representan fallas del lado del servidor. Si esta métrica aumenta durante los escenarios B o C, puede indicar que las restricciones de CPU o memoria están provocando degradación o fallas en la aplicación.

---

## 7. CPU throttling

Durante la verificación del entorno se observó que cAdvisor no expuso en Prometheus las métricas clásicas de CPU throttling:

```promql
container_cpu_cfs_throttled_periods_total
```

```promql
container_cpu_cfs_periods_total
```

Estas consultas devolvieron resultados vacíos en el entorno utilizado.

Por este motivo, la medición de CPU throttling se realizará directamente desde cgroups mediante el archivo `cpu.stat` del contenedor.

Comando:

```powershell
docker exec sor2-flask-app cat /sys/fs/cgroup/cpu.stat
```

### Campos relevantes

| Campo | Interpretación |
|---|---|
| nr_periods | Cantidad de períodos de planificación de CPU registrados por el cgroup |
| nr_throttled | Cantidad de veces que el cgroup fue limitado por CPU |
| throttled_usec | Tiempo total, en microsegundos, durante el cual el contenedor fue limitado por CPU |

### Forma de medición

En cada escenario se tomará una medición antes y después de generar carga:

```powershell
docker exec sor2-flask-app cat /sys/fs/cgroup/cpu.stat
```

Luego se calcularán las diferencias:

```text
Delta nr_throttled = nr_throttled después - nr_throttled antes
Delta throttled_usec = throttled_usec después - throttled_usec antes
```

Estas diferencias permitirán comparar el nivel de CPU throttling entre los escenarios A, B y C.

---

## 8. Eventos OOM

Para verificar si el contenedor fue terminado por falta de memoria se utilizará el siguiente comando:

```powershell
docker inspect sor2-flask-app --format="{{.State.OOMKilled}}"
```

### Interpretación

| Valor | Interpretación |
|---|---|
| false | El contenedor no fue terminado por OOM |
| true | El contenedor fue terminado por falta de memoria |

También se podrá complementar el análisis con:

```powershell
docker inspect sor2-flask-app --format="{{.State.ExitCode}}"
```

y:

```powershell
docker logs sor2-flask-app
```

Estos comandos permitirán verificar si el contenedor falló, se reinició o registró errores durante las pruebas de memoria.

---

## 9. Relación con la pregunta de investigación

La pregunta de investigación del trabajo es:

> ¿Cómo cambia el tiempo de respuesta de una aplicación web en Docker cuando se le restringen CPU y memoria con cgroups, y puede Prometheus alertar esa degradación antes de que el usuario la note?

Las métricas definidas permiten responder esa pregunta de la siguiente manera:

| Aspecto de la pregunta | Métrica utilizada |
|---|---|
| Tiempo de respuesta | Latencia p95 |
| Restricción de CPU | CPU del contenedor y cpu.stat |
| Restricción de memoria | Memoria del contenedor y OOMKilled |
| Degradación observable | Requests por segundo, latencia p95 y errores 5xx |
| Detección por monitoreo | Estado de la app, paneles de Grafana y futuras alertas |

---

## 10. Uso posterior en los escenarios

Estas consultas y comandos se utilizarán durante los escenarios experimentales:

| Escenario | Uso esperado |
|---|---|
| A - Baseline | Obtener valores de referencia sin restricciones |
| B - Límite moderado | Comparar degradación leve o moderada contra A |
| C - Límite agresivo | Observar degradación fuerte, throttling y posibles eventos OOM |

Los resultados obtenidos se registrarán en tablas comparativas para analizar la evolución de la latencia, el consumo de CPU, el uso de memoria, los eventos de throttling y los posibles errores bajo cada condición.