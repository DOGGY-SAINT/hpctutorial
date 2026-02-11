## Tongji HPC Tutorial（同济 HPC 教程）

这是一个用于演示在同济 HPC 集群上使用 `uv` 管理 Python 环境，并通过 VSCode 任务一键进行调试 / 前台运行 / 后台提交作业的简单示例工程。

### 1. 环境准备（本地 or 登录节点）

**前置：**

- **uv**

#### 1.1 初始化项目环境

在项目根目录执行（你已经完成可以跳过，只作记录）：

```bash
uv init -p 3.10
uv add debugpy
uv sync
```

#### 1.2 在 `pyproject.toml` 中添加 PyTorch 依赖

在 `pyproject.toml` 中手动添加（已配置可忽略，仅作文档说明。hpc的cuda驱动是12.4版本）：

```toml
dependencies = [
    "torch==2.5.1",
]

[tool.uv.sources]
torch = [
  { index = "pytorch-cu121", marker = "sys_platform == 'linux' or sys_platform == 'win32'" },
]

[[tool.uv.index]]
name = "pytorch-cu121"
url = "https://download.pytorch.org/whl/cu121"
explicit = true
```

为了避免下载超时，建议设置：

```bash
export UV_HTTP_TIMEOUT=3600
```

然后同步依赖：

```bash
uv sync
```

> 小技巧：也可以先用官方源装一次，再让 `uv` 同步，会快一些：
>
> ```bash
> uv pip install torch torchvision --index-url https://download.pytorch.org/whl/cu121
> uv sync
> ```

### 2. 项目结构简介

- `test.py`：示例 Python 脚本（可自行替换为你的训练脚本、推理脚本等）
- `.vscode/tasks.json`：VSCode 任务配置
  - `运行debug.sh`
  - `srun运行`
  - `sbatch后台运行`
- `.vscode/debug.sh`：调试脚本（使用 `salloc + ssh + debugpy`）
- `.vscode/srun.sh`：使用 `srun` 在前台跑脚本
- `.vscode/sbatch_wrapper.sh`：使用 `sbatch` 后台提交作业，并将日志写入 `log/`

### 3. 直接在当前节点运行（测试用）

在登录节点上，如果只想简单测试脚本逻辑(登录节点运行进程会被定时杀)，可直接运行：

```bash
uv run python test.py
```

### 4. VSCode + HPC 调试 & 作业提交

以下内容假设你已经在 VSCode 中打开本项目，并且能通过 SSH 连接到 HPC 登录节点。

#### 4.1 交互式调试：`运行debug.sh`

对应 `.vscode/tasks.json` 里的任务 **“运行debug.sh”**：

1. 在 VSCode 中打开你想调试的 Python 文件（如 `main.py`）。  
2. 打开命令面板 / 任务面板，运行任务 **“运行debug.sh”**。  
3. 任务会让你选择资源类型：
   - `A800`
   - `L40`
   - `intel`
4. 脚本会：
   - 使用 `salloc` 向对应分区申请资源；
   - 在 `.vscode/launch.json` 中自动写入一个 **“HPC Debug Dynamic”** 的 debug 配置；
   - 在计算节点上通过 `uv run python -m debugpy --listen 0.0.0.0:PORT --wait-for-client` 启动目标脚本。
5. 看到终端里出现 “Starting debugpy. You can start debugging now.” 后，在 VSCode 调试面板选择 **“HPC Debug Dynamic”** 配置并启动调试，即可在本地 VSCode 打断点、单步执行远程脚本。

退出调试后，脚本会自动释放 `salloc` 得到的作业。

#### 4.2 使用 `srun` 前台运行：`srun运行`

对应任务 **“srun运行”**，适合运行时间不太长、希望直接在终端看到输出的情况：

1. 在 VSCode 中选中你要运行的 Python 文件。  
2. 运行任务 **“srun运行”**，选择资源类型（`A800` / `L40` / `intel`）。  
3. 脚本会执行类似：

```bash
srun --job-name=ls_run \
     -p <分区> \
     [GPU/CPU 参数] \
     --chdir="<项目根目录>" \
     uv run python "<当前文件>"
```

输出会直接显示在 VSCode 的任务终端里。

#### 4.3 使用 `sbatch` 后台提交：`sbatch后台运行`

对应任务 **“sbatch后台运行”**，适合训练、长作业等需要在后台跑：

1. 在 VSCode 中打开你要提交的 Python 文件。  
2. 运行任务 **“sbatch后台运行”**，选择资源类型。  
3. `.vscode/sbatch_wrapper.sh` 会根据资源类型生成合适的 `sbatch` 命令，并执行：

4. 提交成功后，终端会打印对应的 `JobID`。  
5. 日志默认写入 `log/<脚本名>-<JobID>.out`。

### 5. 日志查看与排错

- **查看日志**：  

```bash
ls log/
cat log/your_job-123456.out
```

- **常见问题：**
  - 如果 `torch` 安装失败，多半是网络或 CUDA 对应的 whl 源不可达，建议先用 `uv pip install ... --index-url ...` 再 `uv sync`。
  - 如果 `debug.sh` 一直卡在申请资源阶段，说明对应分区排队或资源不足，可以换一个分区（如从 `A800` 换到 `L40` 或 `intel`）重试。

### 6. 自己扩展

你可以在此基础上：

- 替换为自己的训练脚本 / 推理脚本；
- 修改 `.vscode/srun.sh` 和 `.vscode/sbatch_wrapper.sh` 中的分区名称、GPU/CPU 配置；
- 在 `pyproject.toml` 中添加更多项目依赖，然后执行：

```bash
uv sync
```

即可快速得到一个适配同济 HPC 的 Python 项目模板。
