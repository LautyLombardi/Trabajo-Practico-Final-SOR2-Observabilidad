import os
import time
import math
from flask import Flask, request, jsonify, Response
from prometheus_client import Counter, Histogram, Gauge, generate_latest, CONTENT_TYPE_LATEST

app = Flask(__name__)

REQUEST_COUNT = Counter(
    "flask_http_requests_total",
    "Cantidad total de requests HTTP recibidos por la aplicacion Flask",
    ["method", "endpoint", "http_status"]
)

REQUEST_LATENCY = Histogram(
    "flask_http_request_duration_seconds",
    "Duracion de requests HTTP en segundos",
    ["method", "endpoint", "http_status"],
    buckets=(0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2.5, 5, 10)
)

APP_INFO = Gauge(
    "flask_app_info",
    "Informacion fija de la aplicacion de prueba",
    ["app_name", "version"]
)

APP_INFO.labels(app_name="sor2-flask-observabilidad", version="1.0").set(1)


def limitar_valor(valor, minimo, maximo):
    try:
        valor = float(valor)
    except Exception:
        valor = minimo

    if valor < minimo:
        return minimo

    if valor > maximo:
        return maximo

    return valor


@app.before_request
def iniciar_medicion_request():
    if request.path != "/metrics":
        request.start_time = time.perf_counter()


@app.after_request
def finalizar_medicion_request(response):
    if request.path != "/metrics":
        duracion = time.perf_counter() - getattr(request, "start_time", time.perf_counter())
        endpoint = request.path

        REQUEST_COUNT.labels(
            method=request.method,
            endpoint=endpoint,
            http_status=str(response.status_code)
        ).inc()

        REQUEST_LATENCY.labels(
            method=request.method,
            endpoint=endpoint,
            http_status=str(response.status_code)
        ).observe(duracion)

    return response


@app.route("/")
def index():
    return jsonify({
        "app": "sor2-flask-observabilidad",
        "descripcion": "Aplicacion Flask para pruebas de observabilidad en contenedores Docker",
        "endpoints": {
            "/health": "verifica disponibilidad",
            "/cpu?seconds=0.5": "simula carga de CPU",
            "/memory?mb=50&seconds=2": "simula consumo de memoria",
            "/metrics": "expone metricas para Prometheus"
        }
    })


@app.route("/health")
def health():
    return jsonify({
        "status": "ok",
        "message": "Aplicacion disponible"
    })


@app.route("/cpu")
def cpu_load():
    segundos = limitar_valor(request.args.get("seconds", 0.5), 0.01, 10)

    inicio = time.perf_counter()
    fin = inicio + segundos
    iteraciones = 0
    resultado = 0.0

    while time.perf_counter() < fin:
        resultado += math.sqrt(iteraciones % 10000)
        iteraciones += 1

    duracion = time.perf_counter() - inicio

    return jsonify({
        "endpoint": "/cpu",
        "segundos_solicitados": segundos,
        "duracion_real_segundos": round(duracion, 4),
        "iteraciones": iteraciones,
        "resultado_control": round(resultado, 2)
    })


@app.route("/memory")
def memory_load():
    mb = int(limitar_valor(request.args.get("mb", 50), 1, 2048))
    segundos = limitar_valor(request.args.get("seconds", 2), 0, 30)

    try:
        bloque = bytearray(mb * 1024 * 1024)

        for i in range(0, len(bloque), 4096):
            bloque[i] = 1

        time.sleep(segundos)

        return jsonify({
            "endpoint": "/memory",
            "memoria_reservada_mb": mb,
            "segundos_retenida": segundos,
            "status": "memoria reservada y liberada correctamente"
        })

    except MemoryError:
        return jsonify({
            "endpoint": "/memory",
            "memoria_solicitada_mb": mb,
            "status": "MemoryError: no se pudo reservar memoria"
        }), 500


@app.route("/metrics")
def metrics():
    return Response(generate_latest(), mimetype=CONTENT_TYPE_LATEST)


if __name__ == "__main__":
    puerto = int(os.environ.get("PORT", 5000))
    app.run(host="0.0.0.0", port=puerto)