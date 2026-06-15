#!/usr/bin/env bash
set -euo pipefail

# ============================================================
# Escenario A - Baseline sin limites
# TP SOR2 - Observabilidad Docker
# ============================================================

cd "$(dirname "$0")/.."

ESCENARIO="Escenario A - Baseline sin limites"
EVID_DIR="evidencias/escenario_a_baseline"
URL="http://localhost:5000/cpu?seconds=0.5"
HEY="hey"

mkdir -p "$EVID_DIR"

if ! command -v hey >/dev/null 2>&1; then
  if [ -x "$HOME/go/bin/hey" ]; then
    HEY="$HOME/go/bin/hey"
  else
    echo "ERROR: No se encontro hey en PATH ni en $HOME/go/bin/hey"
    echo "Instalar hey o ajustar la variable HEY en este script."
    exit 1
  fi
fi

echo "============================================================"
echo "Ejecutando $ESCENARIO"
echo "============================================================"

date > "$EVID_DIR/fecha_hora.txt"

docker compose ps > "$EVID_DIR/docker_compose_ps_antes.txt"

curl -s http://localhost:5000/health > "$EVID_DIR/health_antes.txt"

docker inspect sor2-flask-app --format='{{.HostConfig.Memory}}' > "$EVID_DIR/memory_limit.txt"
docker inspect sor2-flask-app --format='{{.HostConfig.NanoCpus}}' > "$EVID_DIR/nanocpus_limit.txt"

docker inspect sor2-flask-app --format='{{.State.OOMKilled}}' > "$EVID_DIR/oomkilled_antes.txt"

docker exec sor2-flask-app cat /sys/fs/cgroup/cpu.stat > "$EVID_DIR/cpu_stat_antes.txt"

echo "Comando: $HEY -n 100 -c 10 \"$URL\"" > "$EVID_DIR/hey_comando.txt"
"$HEY" -n 100 -c 10 "$URL" > "$EVID_DIR/hey_resultado.txt"

docker exec sor2-flask-app cat /sys/fs/cgroup/cpu.stat > "$EVID_DIR/cpu_stat_despues.txt"

docker inspect sor2-flask-app --format='{{.State.OOMKilled}}' > "$EVID_DIR/oomkilled_despues.txt"

docker stats --no-stream > "$EVID_DIR/docker_stats.txt"

curl -s http://localhost:5000/health > "$EVID_DIR/health_despues.txt"

docker logs sor2-flask-app > "$EVID_DIR/docker_logs_app.txt" 2>&1 || true

echo "============================================================"
echo "$ESCENARIO finalizado."
echo "Evidencias guardadas en: $EVID_DIR"
echo "============================================================"
