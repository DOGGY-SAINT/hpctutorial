#!/bin/bash
# 用法: sbatch_wrapper.sh resource_type your_script.py [args...]

RESOURCE=$1
PYFILE=$2
shift 2
ARGS=("$@")

JOBNAME=$(basename "$PYFILE" .py)
SBATCH_SCRIPT=".vscode/tmp_sbatch_${JOBNAME}_$$.sh"

mkdir -p log

case "$RESOURCE" in
    A800)
        PARTITION="A800"
        GRES="--gres=gpu:a800:1"
        CPUS="--cpus-per-task=7"
        ;;
    L40)
        PARTITION="L40"
        GRES="--gres=gpu:l40:1"
        CPUS="--cpus-per-task=7"
        ;;
    intel)
        PARTITION="intel"
        GRES=""
        CPUS="--cpus-per-task=1"
        ;;
    *)
        echo "未知资源类型: $RESOURCE (A800/L40/intel)"
        exit 1
        ;;
esac

JOBID=$(sbatch <<EOF | awk '{print $4}'
#!/bin/bash
#SBATCH -J $JOBNAME
#SBATCH -p $PARTITION
#SBATCH $GRES
#SBATCH $CPUS
#SBATCH -o log/${JOBNAME}-%j.out

echo "Running on: \$(hostname)"
echo "CUDA visible devices: \$CUDA_VISIBLE_DEVICES"

module purge

uv run python "$PYFILE" ${ARGS[@]}
EOF
)

if [ -n "$JOBID" ]; then
    echo "Submitted as job $JOBID"
else
    echo "Submission failed"
fi

# cat > "$SBATCH_SCRIPT" <<EOF
# #!/bin/bash
# #SBATCH -J $JOBNAME
# #SBATCH -p $PARTITION
# #SBATCH $GRES
# #SBATCH $CPUS
# #SBATCH -o log/${JOBNAME}-%j.out

# uv run python "$PYFILE" ${ARGS[@]}
# EOF

# sbatch "$SBATCH_SCRIPT"

# JOBID=$(sbatch "$SBATCH_SCRIPT" | awk '{print $4}')
# if [ -n "$JOBID" ]; then
#     echo "Submitted as job $JOBID"
#     rm -f "$SBATCH_SCRIPT"
# else
#     echo "Submission failed, keeping script for debugging."
# fi




# #!/bin/bash
# # 用法: sbatch_wrapper.sh resource_type your_script.py [args...]

# RESOURCE=$1
# PYFILE=$2
# shift 2
# ARGS="$@"

# JOBNAME=$(basename $PYFILE .py)
# SBATCH_SCRIPT=.vscode/tmp_sbatch_${JOBNAME}_$$.sh

# mkdir -p log

# # 根据资源类型设置 sbatch 头部
# if [[ "$RESOURCE" == "A800" ]]; then
#     SBATCH_HEADER="#SBATCH -J $JOBNAME
# #SBATCH -p A800
# #SBATCH --gres=gpu:a800:1
# #SBATCH --cpus-per-task=7
# #SBATCH -o log/${JOBNAME}-%j.out"
# elif [[ "$RESOURCE" == "L40" ]]; then
#     SBATCH_HEADER="#SBATCH -J $JOBNAME
# #SBATCH -p L40
# #SBATCH --gres=gpu:l40:1
# #SBATCH --cpus-per-task=7
# #SBATCH -o log/${JOBNAME}-%j.out"
# elif [[ "$RESOURCE" == "intel" ]]; then
#     SBATCH_HEADER="#SBATCH -J $JOBNAME
# #SBATCH -p intel
# #SBATCH -c 1
# #SBATCH -o log/${JOBNAME}-%j.out"
# else
#     echo "未知资源类型: $RESOURCE (A800/L40/intel)"
#     exit 1
# fi

# cat > $SBATCH_SCRIPT <<EOF
# #!/bin/bash
# $SBATCH_HEADER

# source ~/lisheng/ls_env.sh
# conda deactivate
# source /share/home/u03205/lisheng/circuit/.venv/bin/activate
# module load cuda/12.6
# cd $(pwd)
# uv run python $PYFILE $ARGS
# EOF

# sbatch $SBATCH_SCRIPT 