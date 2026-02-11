#!/bin/bash

FILE=$1
RESOURCE=$2
PROJECT_DIR=$3

# 随机端口
port=$((10000 + RANDOM % 55536))

echo "=============================="
echo "Debug file  : $FILE"
echo "Resource    : $RESOURCE"
echo "Project root: $PROJECT_DIR"
echo "Port        : $port"
echo "=============================="

# ===== 资源申请 =====
case "$RESOURCE" in
  "intel")
    command='salloc --job-name ls_debug -p intel -c 1 --no-shell'
    ;;
  "L40")
    command='salloc --job-name ls_debug -p L40 --gres=gpu:l40:1 --cpus-per-task=7 --no-shell'
    ;;
  "A800")
    command='salloc --job-name ls_debug -p A800 --gres=gpu:a800:1 --cpus-per-task=7 --no-shell'
    ;;
  *)
    echo "Unknown resource: $RESOURCE"
    exit 1
    ;;
esac

# 捕获 salloc 输出
salloc_output=$(eval $command 2>&1)
echo "$salloc_output"

if echo "$salloc_output" | grep -q "Nodes .* are ready for job"; then
    jobid=$(echo "$salloc_output" | grep -oP 'allocation \K\d+' | head -n1)
    host=$(echo "$salloc_output" | grep -oP 'Nodes \K\S+')
    echo "Allocated: $jobid on $host:$port"
else
    echo "Allocation failed"
    exit 1
fi

# ===== 异常释放 =====
cleanup() {
    echo "Releasing job $jobid ..."
    scancel "$jobid"
}
trap cleanup EXIT

# ===== 生成 launch.json =====
script_path=$(realpath "${BASH_SOURCE[0]}")
script_dir=$(dirname "$script_path")

cat > "$script_dir/launch.json" <<EOF
{
    "version": "0.2.0",
    "configurations": [
        {
            "name": "HPC Debug Dynamic",
            "type": "debugpy",
            "request": "attach",
            "connect": {
                "host": "$host",
                "port": $port
            },
            "justMyCode": false
        }
    ]
}
EOF

# ===== 启动远程 debugpy =====
ssh -o LogLevel=ERROR \
    -o UserKnownHostsFile=/dev/null \
    -o StrictHostKeyChecking=no \
    "$host" <<EOF

cd "$PROJECT_DIR" || exit 1

conda deactivate 2>/dev/null

echo "Starting debugpy. You can start debugging now."
uv run python -m debugpy --listen 0.0.0.0:$port --wait-for-client "$FILE"

EOF

echo "Debug session ended."




# #!/bin/bash

# # 10000-65535之间的随机整数，做随机端口
# randstr=$((10000 + RANDOM % 55536))
# port=$randstr

# # 该脚本，仅需要修改如下，申请资源部分，其他不需要修改。
# # 分配资源命令，按照需求自行修改,除该行不可修改部分，其他可以增删，例如：-p A800 --gres=gpu:a800:1  

# # command='salloc       
# #  --job-name ls_debug  
# #  -p L40
# #  --gres=gpu:l40:1          
# #  --no-shell           
# # '

# # command='salloc       
# #  --job-name ls_debug  
# #  -p intel         
# #  -c 2
# #  --no-shell           
# # '

# # 根据第三个参数选择不同的salloc命令
# if [[ "$2" == "intel" ]]; then
#   command='salloc       
#   --job-name ls_debug  
#   -p intel         
#   -c 2
#   --no-shell'
# elif [[ "$2" == "L40" ]]; then
#   command='salloc       
#   --job-name ls_debug  
#   -p L40     
#   --gres=gpu:l40:1 
#   --cpus-per-task=7
#   --no-shell'
# elif [[ "$2" == "A800" ]]; then
#   command='salloc       
#   --job-name ls_debug  
#   -p A800     
#   --gres=gpu:a800:1 
#   --cpus-per-task=7
#   --no-shell'
# else
#   echo "未知的资源类型参数: $2。请使用 'intel' 或 'l40'或 'a800'。"
#   exit 1
# fi

# # 动态捕获 salloc 输出
# salloc_output=""
# while read -r line; do
#     # 将每一行追加到 salloc_output 中
#     salloc_output+="$line"$'\n'
#     echo "$line"
# done < <(eval $command 2>&1)

# if echo "$salloc_output" | grep -q "Nodes .* are ready for job"; then
#   # 提取 jobid
#   jobid=$(echo "$salloc_output" | grep -oP 'allocation \K\d+' | head -n1)
#   # 提取主机名
#   host=$(echo "$salloc_output" | grep -oP 'Nodes \K\S+')
#   port=$randstr
#   # 打印获得的资源，主机名：端口号
#   echo '申请到资源：'$jobid:$host:$port
#   squeue | grep $randstr -B 1
# else
#   # 如果资源申请失败，提示用户并退出
#   echo "未申请到资源，稍后重试"
#   exit 1
# fi

# # 定义异常处理函数
# function exception {
#   # 执行清理逻辑
#   echo "正在释放资源..."
#   rm -rf "$script_dir"/launch.json
#   scancel "$jobid"
#   echo "作业 $jobid 已释放。"
# }

# # 捕获脚本退出的 EXIT 信号
# trap exception EXIT

# # 获取当前debug.sh执行脚本所在的绝对路径
# script_path=$(realpath "${BASH_SOURCE[0]}")
# script_dir=$(dirname "$script_path")
# # 这里script_dir已经在.vscode目录下，所以需要cd ..

# # launch.json模版，替换host_xx，port_xx
# launch=$(cat <<EOF
# {
#     "version": "0.2.0",
#     "configurations": [
#         {
#             "name": "HPC Python Debug current file by dynamic",
#             "type": "debugpy",
#             "request": "attach",
#              "connect": {
#                   "host":"host_xx",
#                   "port":port_xx
#              },
#             "justMyCode": false
#         }
#     ]
# }
# EOF
# )
# # 替换申请到的资源
# launch=${launch//host_xx/$host}
# launch=${launch//port_xx/$port}

# # 生成临时调试文件。
# echo $launch > "$script_dir"/launch.json

# # 在申请到的资源上,打开conda，激活环境，开启监听
# ssh -o LogLevel=ERROR -o UserKnownHostsFile=/dev/null -o StrictHostKeyChecking=no $host \
#  " 
#  source ~/lisheng/ls_env.sh &&
#  conda deactivate &&
#  module load cuda/12.6 &&
#  source /share/home/u03205/lisheng/circuit/.venv/bin/activate &&
#  cd $script_dir &&
#  cd .. &&
#  echo 开始调试吧 &&
#  uv run python -m debugpy --listen 0.0.0.0:$port --wait-for-client $(realpath $1)"  


# echo '调试结束！' 