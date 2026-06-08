# Claude Code Portable

离线便携版 [Claude Code](https://github.com/anthropics/claude-code) —— 无需 Node.js、npm 或网络连接，拷贝即用。

## 为什么需要这个？

官方安装 Claude Code 需要 Node.js >= 18 并通过 `npm install -g @anthropic-ai/claude-code` 安装，在某些环境中（内网机器、无 root 权限、不想装 Node）不太方便。

本项目将 Claude Code 的独立二进制文件打包，配合一键安装脚本，实现 **拷贝→安装→使用** 三步走。

## 当前版本

| 项目 | 值 |
|------|-----|
| Claude Code | **2.1.165** |
| 平台 | **Linux x86_64 (glibc)** |
| 二进制格式 | Bun 编译的自包含 ELF 可执行文件 |
| 压缩包大小 | ~72MB |
| 解压后大小 | ~234MB |

## 快速开始

### 1. 下载

从 [Releases](../../releases) 页面下载最新的压缩包，或直接克隆本仓库：

```bash
git clone https://github.com/YeahTech/claude-code-portable.git
cd claude-code-portable
```

### 2. 安装

```bash
chmod +x install.sh
./install.sh
```

### 3. 使用

```bash
# 如果 ~/.local/bin 不在 PATH 中，先执行：
export PATH="${HOME}/.local/bin:${PATH}"

# 启动 Claude Code
claude
```

## 安装脚本做了什么？

1. **环境检查** — 验证架构（x86_64）和必需的系统库
2. **安装二进制** — 将 `claude` 复制到 `~/.local/share/claude/versions/2.1.165`
3. **创建符号链接** — `~/.local/bin/claude` → 上述二进制路径
4. **配置 PATH** — 自动将 `~/.local/bin` 添加到 `~/.bashrc` / `~/.zshrc`
5. **验证安装** — 运行 `claude --version` 确认成功

## 手动安装

如果你不想用安装脚本，也可以手动操作：

```bash
mkdir -p ~/.local/share/claude/versions
mkdir -p ~/.local/bin

# 解压（如果还没解压的话）
tar -xzf claude-code-2.1.165-linux-x64-portable.tar.gz

# 复制二进制
cp package/claude ~/.local/share/claude/versions/2.1.165
chmod +x ~/.local/share/claude/versions/2.1.165

# 创建符号链接
ln -sf ~/.local/share/claude/versions/2.1.165 ~/.local/bin/claude

# 确保 PATH 包含 ~/.local/bin
export PATH="${HOME}/.local/bin:${PATH}"
```

## 系统要求

- **操作系统**: Linux（glibc，非 musl/Alpine）
- **架构**: x86_64
- **glibc**: 2.35+（Ubuntu 22.04+ / Debian 12+ / RHEL 9+ / Fedora 36+）
- **无需**: Node.js、npm、Bun、root 权限

## 与官方安装的区别

| | 官方 npm 安装 | 本便携版 |
|---|---|---|
| 需要 Node.js | ✅ >= 18 | ❌ |
| 需要网络 | ✅ npm 下载 | ❌ 离线 |
| 需要 root | 视情况 | ❌ |
| 自动更新 | ✅ npm update | ❌ 手动替换 |
| 多平台 | ✅ 全平台 | 仅 Linux x86_64 |

## 更新

本仓库不提供自动更新。如需更新到新版本：

1. 从有网络的机器上用 `npm install -g @anthropic-ai/claude-code` 安装最新版
2. 找到二进制文件 `~/.local/share/claude/versions/<version>`
3. 重新打包并替换本仓库中的文件

## 卸载

```bash
rm -f ~/.local/bin/claude
rm -rf ~/.local/share/claude
# 并从 ~/.bashrc / ~/.zshrc 中移除 PATH 相关行
```

## 许可

Claude Code 由 Anthropic 发布，其使用受 Anthropic 的服务条款约束。本项目仅为分发便利，不修改任何原始二进制文件。

- Claude Code 官方仓库: https://github.com/anthropics/claude-code
- Anthropic 服务条款: https://www.anthropic.com/policies/terms
