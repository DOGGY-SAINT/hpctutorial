#!/bin/bash
RESOURCE=$1
PROJECT_DIR=$2
FILE=$3

echo "=============================="
echo "Resource     : $RESOURCE"
echo "Project root : $PROJECT_DIR"
echo "Running file : $FILE"
echo "=============================="

case "$RESOURCE" in
  "A800")
    srun --job-name=ls_run \
         -p A800 \
         --gres=gpu:a800:1 \
         --cpus-per-task=7 \
         --chdir="$PROJECT_DIR" \
         uv run python "$FILE"
    ;;

  "L40")
    srun --job-name=ls_run \
         -p L40 \
         --gres=gpu:l40:1 \
         --cpus-per-task=7 \
         --chdir="$PROJECT_DIR" \
         uv run python "$FILE"
    ;;

  "intel")
    srun --job-name=ls_run \
         -p intel \
         -c 1 \
         --chdir="$PROJECT_DIR" \
         uv run python "$FILE"
    ;;

  *)
    echo "Unknown resource: $RESOURCE"
    exit 1
    ;;
esac
