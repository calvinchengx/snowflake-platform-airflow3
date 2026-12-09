#!/bin/sh
# Print the end of one task instance's own log:  task-log.sh DAG RUN TASK [MAP_INDEX]
#
# Runs INSIDE the Airflow container, fed on stdin by `make verify`. Airflow 3
# has no `airflow tasks logs`, so this reads the file the task wrote:
# <base_log_folder>/dag_id=DAG/run_id=RUN/task_id=TASK/attempt=N.log, with a
# map_index=N/ directory before the file for a mapped task instance (witnessed
# on 3.3.1; map_index is -1 in the database for a task that is not mapped).
# The highest attempt is the one that decided the run's verdict. Every path
# component is named exactly: a glob on the task id would also read `land_erp`
# when asked for `land`, and another map index's log for the one that failed.
dag=$1 run=$2 task=$3 map=${4:--1}
base=${AIRFLOW__LOGGING__BASE_LOG_FOLDER:-${AIRFLOW_HOME:-/opt/airflow}/logs}
dir="$base/dag_id=$dag/run_id=$run/task_id=$task"
[ "$map" -ge 0 ] && dir="$dir/map_index=$map"
# attempt=10 sorts before attempt=2 as text, so order by the number.
last=$(ls "$dir" 2>/dev/null | sed -n 's/^attempt=\([0-9][0-9]*\)\.log$/\1/p' | sort -n | tail -1)
if [ -z "$last" ]; then
  echo "no task log under $dir"
  exit 1
fi
tail -n "${TAIL:-80}" "$dir/attempt=$last.log"
