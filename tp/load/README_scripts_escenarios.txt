Scripts de carga por escenario

Antes de ejecutar un script, verificar que docker-compose.yml tenga la configuracion del escenario correspondiente.

Escenario A:
- Sin cpus
- Sin mem_limit

Escenario B:
- cpus: "0.50"
- mem_limit: 256m

Escenario C:
- cpus: "0.25"
- mem_limit: 128m

Ejecutar desde la raiz del proyecto o doble click desde load:

Windows CMD:
load\escenario_a_baseline.bat
load\escenario_b_moderado.bat
load\escenario_c_agresivo.bat

Git Bash / WSL / Linux:
bash load/escenario_a_baseline.sh
bash load/escenario_b_moderado.sh
bash load/escenario_c_agresivo.sh

Cada script guarda evidencias en:
evidencias\escenario_a_baseline
evidencias\escenario_b_moderado
evidencias\escenario_c_agresivo
