import torch
import torch.nn as nn
import torch.optim as optim

# ===== 基本信息 =====
device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
print(f"Using device: {device}")

if device.type == "cuda":
    print(f"CUDA device: {torch.cuda.get_device_name(0)}")

# ===== 构造一个最简单的 toy dataset =====
# y = Wx + b + noise
torch.manual_seed(42)

N = 1024
in_dim = 10
out_dim = 1

X = torch.randn(N, in_dim)
true_W = torch.randn(in_dim, out_dim)
true_b = torch.randn(out_dim)

y = X @ true_W + true_b + 0.1 * torch.randn(N, out_dim)

X = X.to(device)
y = y.to(device)

# ===== 一个最小模型 =====
model = nn.Sequential(
    nn.Linear(in_dim, 32),
    nn.ReLU(),
    nn.Linear(32, out_dim),
).to(device)

# ===== loss & optimizer =====
criterion = nn.MSELoss()
optimizer = optim.Adam(model.parameters(), lr=1e-2)

# ===== 训练循环 =====
num_epochs = 20

for epoch in range(num_epochs):
    optimizer.zero_grad()

    pred = model(X)
    loss = criterion(pred, y)

    loss.backward()
    optimizer.step()

    if epoch % 5 == 0 or epoch == num_epochs - 1:
        print(f"Epoch [{epoch+1:02d}/{num_epochs}] | Loss: {loss.item():.6f}")

print("Training finished ✅")
