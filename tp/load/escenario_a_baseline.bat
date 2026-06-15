@echo off
setlocal

REM ============================================================
REM Escenario A - Baseline sin limites
REM TP SOR2 - Observabilidad Docker
REM ============================================================

cd /d "%~dp0.."

set ESCENARIO=Escenario A - Baseline sin limites
set EVID_DIR=evidencias\escenario_a_baseline
set URL=http://localhost:5000/cpu?seconds=0.5
set HEY=hey

if not exist "%EVID_DIR%" mkdir "%EVID_DIR%"

where hey >nul 2>nul
if errorlevel 1 (
    if exist "%USERPROFILE%\go\bin\hey.exe" (
        set HEY=%USERPROFILE%\go\bin\hey.exe
    ) else (
        echo ERROR: No se encontro hey en PATH ni en %%USERPROFILE%%\go\bin\hey.exe
        echo Instalar hey o ajustar la variable HEY en este script.
        pause
        exit /b 1
    )
)

echo ============================================================
echo Ejecutando %ESCENARIO%
echo ============================================================

echo Fecha y hora de ejecucion > "%EVID_DIR%\fecha_hora.txt"
date /t >> "%EVID_DIR%\fecha_hora.txt"
time /t >> "%EVID_DIR%\fecha_hora.txt"

docker compose ps > "%EVID_DIR%\docker_compose_ps_antes.txt"

curl.exe http://localhost:5000/health > "%EVID_DIR%\health_antes.txt"

docker inspect sor2-flask-app --format="{{.HostConfig.Memory}}" > "%EVID_DIR%\memory_limit.txt"
docker inspect sor2-flask-app --format="{{.HostConfig.NanoCpus}}" > "%EVID_DIR%\nanocpus_limit.txt"

docker inspect sor2-flask-app --format="{{.State.OOMKilled}}" > "%EVID_DIR%\oomkilled_antes.txt"

docker exec sor2-flask-app cat /sys/fs/cgroup/cpu.stat > "%EVID_DIR%\cpu_stat_antes.txt"

echo Comando: %HEY% -n 100 -c 10 "%URL%" > "%EVID_DIR%\hey_comando.txt"
%HEY% -n 100 -c 10 "%URL%" > "%EVID_DIR%\hey_resultado.txt"

docker exec sor2-flask-app cat /sys/fs/cgroup/cpu.stat > "%EVID_DIR%\cpu_stat_despues.txt"

docker inspect sor2-flask-app --format="{{.State.OOMKilled}}" > "%EVID_DIR%\oomkilled_despues.txt"

docker stats --no-stream > "%EVID_DIR%\docker_stats.txt"

curl.exe http://localhost:5000/health > "%EVID_DIR%\health_despues.txt"

docker logs sor2-flask-app > "%EVID_DIR%\docker_logs_app.txt" 2>&1

echo ============================================================
echo %ESCENARIO% finalizado.
echo Evidencias guardadas en: %EVID_DIR%
echo ============================================================

endlocal
