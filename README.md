# OpenClaw + Minara 一键安装

一键安装 [OpenClaw](https://github.com/openclaw/openclaw) 与 [Minara](https://github.com/Minara-AI/openclaw-skill) 技能，并将 **Minara 配置为可选 LLM**。OpenClaw 官方向导里没有 Minara API 选项，本脚本会自动把 Minara 作为自定义 LLM Provider 写入配置。

## 支持系统

| 系统 | 支持情况 | 说明 |
|------|----------|------|
| **macOS** | ✅ 支持 | 直接在本机终端运行 `./install.sh` 即可。 |
| **Linux（含 VPS）** | ✅ 支持 | 在任意 Linux 发行版（如 Ubuntu、Debian、CentOS）上运行。VPS 无图形界面时，配置向导可用 SSH 登录后交互运行；WhatsApp 扫码可通过端口转发访问 Control UI（如 `http://VPS_IP:18789`）完成。 |
| **Windows** | ⚠️ 需 WSL2 | 脚本为 Bash，**不支持**在原生 CMD / PowerShell 下直接运行。请先安装 [WSL2](https://docs.microsoft.com/zh-cn/windows/wsl/install)，在 WSL 内按 Linux 方式执行；或使用 Git Bash 尝试（未全面测试）。 |

**共同要求**：Node.js ≥ 22、npm、可选 git（克隆 Minara 技能时用到）。VPS 建议使用 Node 官方源或 nvm 安装 Node 22+。

### VPS 无图形界面时

- 用 SSH 登录后直接运行 `./install.sh`，按提示完成交互即可。
- WhatsApp 扫码：在本地浏览器访问 `http://你的VPS_IP:18789`（需开放 18789 端口或做 SSH 端口转发），在 Control UI 中完成扫码；或使用 `ssh -L 18789:127.0.0.1:18789 user@vps` 后在本机访问 `http://127.0.0.1:18789`。

### Windows 使用 WSL2

1. 安装 [WSL2](https://docs.microsoft.com/zh-cn/windows/wsl/install) 并安装 Ubuntu 等发行版。  
2. 在 WSL 终端中安装 Node.js ≥ 22，然后进入脚本所在目录执行：  
   `chmod +x install.sh && ./install.sh`  
3. 若需在 Windows 浏览器中打开 Control UI，可在 WSL 中运行 Gateway 后，在 Windows 访问 `http://localhost:18789`（WSL2 会映射本地端口）。

## 前置要求

- **Node.js ≥ 22**
- 已安装 `git`（用于克隆 Minara 技能仓库，若使用 clawhub 则可选）

## 安装步骤

按顺序执行以下步骤即可完成安装与基础配置。

### 第一步：准备环境

1. 安装 **Node.js 22 或更高**：  
   - 官网：https://nodejs.org/  
   - 或使用 nvm：`nvm install 22 && nvm use 22`
2. 确认版本：
   ```bash
   node -v   # 应 >= v22.x.x
   npm -v
   ```
3. （可选）安装 **git**，用于从 GitHub 拉取 Minara 技能。

### 第二步：获取并运行安装脚本

**方式 A：直接下载后运行**

```bash
# 进入你希望放置项目的目录
cd ~/Desktop   # 或任意目录

# 若已有本仓库，直接进入并执行
cd clawminara
chmod +x install.sh
./install.sh
```

**方式 B：用 curl 一键执行（需脚本已托管到可访问的 URL）**

```bash
curl -fsSL https://你的脚本地址/install.sh | bash
```

### 第三步：按提示完成配置向导

- 脚本会依次：安装 OpenClaw、安装 Minara CLI、运行 OpenClaw 配置向导（若尚未配置）。
- 在向导中按需选择：
  - **模型/认证**：可先选「Custom Provider」或其它模型完成向导，脚本会稍后自动写入 Minara 配置。
  - **渠道**：WhatsApp 已由脚本默认启用；若询问是否扫描 WhatsApp 二维码，选 **Y** 即可在终端或 Control UI 中扫码。

### 第四步：配置 Minara（注册/登录 + API Key）

1. **登录 Minara**：
   ```bash
   minara login
   ```
2. 在 [Minara 控制台](https://minara.ai) 获取 **API Key**（格式如 `sk-minara-xxxx`）。
3. **写入 API Key**（二选一）：
   - **推荐**：编辑 `~/.openclaw/.env`，取消注释并填入：
     ```bash
     MINARA_API_KEY=sk-minara-xxxx
     ```
   - 或在 `~/.openclaw/openclaw.json` 的 `skills.entries.minara` 与 `models.providers.minara` 中填写 `apiKey`。

### 第五步：启动 Gateway 并扫码（若尚未完成）

```bash
# 启动 Gateway（前台运行，便于看日志）
openclaw gateway --port 18789 --verbose

# 或若已通过向导安装 daemon，可后台启动
openclaw gateway start
```

- 若安装时未完成 WhatsApp 扫码，可新开一个终端执行：
  ```bash
  openclaw channels login --channel whatsapp
  ```
- 二维码会出现在终端或浏览器：http://127.0.0.1:18789

### 第六步：验证

- 在浏览器打开 **Control UI**：http://127.0.0.1:18789  
- 或对助手发送消息（如通过已连接的 WhatsApp / WebChat），在会话中输入：
  ```text
  /model minara/chat
  ```
  确认模型为 Minara 后即可正常对话。

---

## 一键安装（简要命令）

```bash
curl -fsSL https://raw.githubusercontent.com/YOUR_USER/clawminara/main/install.sh | bash
# 或
chmod +x install.sh && ./install.sh
```

安装过程中会：

1. 检查 Node 版本  
2. 安装 OpenClaw 全局 CLI（`npm install -g openclaw@latest`）  
3. 安装 Minara CLI（`npm install -g minara`）  
4. 若尚未配置，运行 `openclaw onboard --install-daemon`  
5. 安装 Minara 技能（优先 `clawhub install minara`，否则从 GitHub 克隆到 workspace）  
6. **合并 Minara 配置**：在 `~/.openclaw/openclaw.json` 中增加  
   - `models.providers.minara`（Minara API 作为 OpenAI 兼容端点）  
   - `agents.defaults.model.primary` 设为 `minara/chat`  
   - `skills.entries.minara.enabled: true`  
7. **默认启用 WhatsApp 渠道**：在配置中写入 `channels.whatsapp.enabled: true`、`dmPolicy: "pairing"`；安装结束后询问「是否现在扫描 WhatsApp 二维码」，选是则执行 `openclaw channels login --channel whatsapp`（二维码会出现在终端或 Control UI）  
8. 在 `~/.openclaw/.env` 中增加 `MINARA_API_KEY` 占位说明  

## 安装完成后：注册/登录 Minara 并填写 API

1. **登录 Minara**  
   ```bash
   minara login
   ```  
   按提示完成注册/登录。

2. **获取并填写 Minara API Key**  
   - 在 [Minara 控制台](https://minara.ai) 获取 API Key（格式如 `sk-minara-xxxx`）。  
   - 任选一种方式填写：  
     - **方式 A（推荐）**：编辑 `~/.openclaw/.env`，取消注释并填入：  
       ```bash
       MINARA_API_KEY=sk-minara-xxxx
       ```  
     - **方式 B**：在 `~/.openclaw/openclaw.json` 的 `skills.entries.minara` 下增加 `apiKey`，并在 `models.providers.minara` 中设置 `apiKey`（可写 `"${MINARA_API_KEY}"` 或直接写 key）。

3. **启动或重启 Gateway**  
   ```bash
   openclaw gateway --port 18789 --verbose
   # 或若已配置 daemon
   openclaw gateway start
   ```

4. **WhatsApp 已默认启用**。若安装时未扫码或需重新链接，执行：  
   ```bash
   openclaw channels login --channel whatsapp
   ```  
   二维码会出现在终端或 Control UI（http://127.0.0.1:18789）。

5. **在聊天中选用 Minara**  
   若默认模型已是 Minara，可直接对话；否则在会话中执行：  
   ```text
   /model minara/chat
   ```

## 配置说明（Minara 作为 LLM）

- **Minara API 地址**：脚本默认使用 `https://api-developer.minara.ai/v1`（OpenAI 兼容）。  
- 可通过环境变量覆盖后再运行脚本：  
  ```bash
  export MINARA_LLM_BASE_URL="https://api-developer.minara.ai/v1"
  ./install.sh
  ```  
- 模型 ID 使用 `minara/chat`；若 Minara 文档中有其它模型 ID，可在 `openclaw.json` 的 `models.providers.minara.models` 中增加或修改。

## 仓库与文档

- OpenClaw: https://github.com/openclaw/openclaw  
- Minara 技能: https://github.com/Minara-AI/openclaw-skill（或 Minara-AI/skills）  
- OpenClaw 文档: https://docs.openclaw.ai  
- Minara 文档: https://minara.ai/docs  

## 手动合并配置

若自动合并失败（例如原配置为 JSON5 且含注释），可手动将 `minara-config-snippet.json` 的内容合并进 `~/.openclaw/openclaw.json`（注意保留原有 `agents`、`channels` 等字段），并确保在 `.env` 或配置中设置好 `MINARA_API_KEY`。

## 如何测试脚本是否正常

**1. 语法检查**

```bash
bash -n install.sh
```
无输出即表示语法正确。

**2. 干跑测试（推荐）**

不安装任何全局包、不写入真实目录，只验证 Node 版本和配置合并逻辑：

```bash
./install.sh --dry-run
# 或
./install.sh -n
```

预期：输出「Node.js 版本」、「使用临时配置」、「已合并 Minara 配置」、「合并后的配置内容」和「干跑测试通过」。合并后的 JSON 中应包含 `models.providers.minara`、`channels.whatsapp`、`skills.entries.minara` 等。

**3. 用临时目录做一次“真跑”**

避免污染 `~/.openclaw`，可指定临时配置再执行（会真正执行 npm install -g 和 onboard）：

```bash
export OPENCLAW_CONFIG=/tmp/test-openclaw/openclaw.json
export OPENCLAW_ENV=/tmp/test-openclaw/.env
export OPENCLAW_WORKSPACE=/tmp/test-openclaw/workspace
mkdir -p /tmp/test-openclaw
echo '{}' > "$OPENCLAW_CONFIG"
./install.sh
```

完成后检查 `/tmp/test-openclaw/openclaw.json` 是否包含 Minara 与 WhatsApp 配置。
