# Paso 19 - Tablas y graficos de resultados

## Tabla 1 - Configuracion de escenarios

| Escenario | CPU limite | Memoria limite | Descripcion |
|---|---:|---:|---|
| A | Sin limite explicito | Sin limite explicito | Baseline |
| B | 0.50 CPU | 256 MB | Limite moderado |
| C | 0.25 CPU | 128 MB | Limite agresivo |

## Tabla 2 - Resultados generales de hey

| Metrica | Escenario A | Escenario B | Escenario C |
|---|---:|---:|---:|
| Total prueba | 14.5902 s | 16.2765 s | 18.1605 s |
| Average | 1.4052 s | 1.5372 s | 1.7363 s |
| Fastest | 0.5461 s | 0.5832 s | 0.5618 s |
| Slowest | 2.4158 s | 2.4127 s | 2.8828 s |
| Requests/sec | 6.8539 | 6.1438 | 5.5065 |
| Status 200 | 100 | 100 | 100 |
| OOMKilled | false | false | false |

## Tabla 3 - Percentiles de latencia

| Percentil | Escenario A | Escenario B | Escenario C |
|---|---:|---:|---:|
| p10 | 1.0850 s | 1.2022 s | 1.3936 s |
| p25 | 1.2166 s | 1.3781 s | 1.6058 s |
| p50 | 1.5037 s | 1.5832 s | 1.7908 s |
| p75 | 1.5975 s | 1.7203 s | 1.9048 s |
| p90 | 1.7134 s | 1.8627 s | 2.0106 s |
| p95 | 1.7526 s | 1.9885 s | 2.1923 s |
| p99 | 2.4158 s | 2.4127 s | 2.8828 s |

## Tabla 4 - CPU throttling desde cgroups

| Metrica | Escenario A | Escenario B | Escenario C |
|---|---:|---:|---:|
| nr_throttled antes | 0 | 11 | 275 |
| nr_throttled despues | 0 | 173 | 457 |
| delta nr_throttled | 0 | 162 | 182 |
| throttled_usec antes | 0 | 558304 | 19778666 |
| throttled_usec despues | 0 | 14485885 | 45327586 |
| delta throttled_usec | 0 | 13927581 | 25548920 |
| delta throttled_sec | 0 s | 13.93 s | 25.55 s |

## Tabla 5 - Variacion respecto del baseline A

| Metrica | B vs A | C vs A |
|---|---:|---:|
| Total prueba | +11.56% | +24.47% |
| Latencia promedio | +9.39% | +23.56% |
| Latencia p95 | +13.46% | +25.08% |
| Requests/sec | -10.36% | -19.66% |

## Interpretacion para el informe

Los resultados muestran una degradacion progresiva al restringir los recursos del contenedor. El escenario A, sin limites explicitos, presenta el mejor rendimiento: menor tiempo total, menor latencia promedio, menor latencia p95 y mayor cantidad de requests por segundo.

En el escenario B, con 0.50 CPU y 256 MB de memoria, se observa una degradacion moderada: el tiempo total aumenta 11.56%, la latencia p95 sube 13.46% y el throughput baja 10.36% respecto del baseline.

En el escenario C, con 0.25 CPU y 128 MB de memoria, se observa la mayor degradacion: el tiempo total aumenta 24.47%, la latencia p95 sube 25.08% y el throughput cae 19.66% respecto del baseline.

La medicion directa desde cgroups confirma que la degradacion esta asociada principalmente a CPU throttling. En el escenario A no hubo throttling, mientras que B acumulo 13.93 segundos de tiempo limitado por CPU y C acumulo 25.55 segundos. No se registraron eventos OOM en ningun escenario, por lo que la memoria no fue el factor principal de falla en esta prueba.
