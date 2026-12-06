# Apprentice Leads Master（学徒带师父）

把「本机 agent 当学徒、云端页面里的老师当裁定方」的协作流程标准化：本机 agent 用 **AgentLimb** 操作浏览器页面，向页面里的老师提问、等待完整回复、按老师裁定落地，并把过程与证据留在本机。

> 本仓库只包含 **skill 本体**（`SKILL.md` + `references/prompt-template.md`）和安装脚本。AgentLimb 是独立开源项目（MIT，[hooosberg/AgentLimb](https://github.com/hooosberg/AgentLimb)），**不随本仓库分发**，由安装脚本按上游 **latest release** 下载并校验 SHA256。

## 适用 / 不适用

- ✅ 让网页里的老师（任意预设好模型的聊天页面）带本机 agent 排障、出方案、按方案实施、按需求开发。
- ✅ 需要「老师裁定 → 学徒执行 → 证据回传」闭环的浏览器协作。
- ❌ 普通浏览器自动化（直接抓页面、填表、截图）不需要本 skill，直接用 AgentLimb 工具即可。

## 架构

```
本机 Agent (ZCode / Codex / DSH / Antigravity)
   │  MCP (stdio)
   ▼
AgentLimb MCP host  ~/.agentlimb/host/mcp-server.mjs
   │  local bridge (127.0.0.1:8765–8780)
   ▼
浏览器扩展 AgentLimb（Chrome / Edge，侧栏）
   │
   ▼
云端老师页面（你预先配置好模型的会话）
```

## 前置条件

| 项 | 要求 |
|---|---|
| Node.js | ≥ 18（`node --version`） |
| 浏览器 | Chrome / Edge ≥ 116，安装 AgentLimb 扩展 |
| 安装路径 | **纯英文路径**（Windows 下非 ASCII 路径会导致扩展加载失败，推荐 `C:\AgentLimb`） |
| 网络 | 能访问 GitHub Releases（获取 AgentLimb latest） |

## 快速开始（两步安装）

### 第 1 步：安装 AgentLimb

**方式 A：商店（推荐日常使用，自动更新）**

1. 打开 AgentLimb 的 Chrome Web Store 页面安装扩展；
2. 打开侧栏（Side panel）；
3. 继续到第 2 步安装 MCP host（商店只装扩展，不装 host）。

**方式 B：脚本（从上游 latest release 安装，含 MCP host）**

Windows PowerShell：

```powershell
# 只检查最新版本，不下载
powershell -ExecutionPolicy Bypass -File .\scripts\install-agentlimb.ps1 -Check

# 安装到 C:\AgentLimb\v<latest>，并写入 ~/.agentlimb
powershell -ExecutionPolicy Bypass -File .\scripts\install-agentlimb.ps1 `
  -InstallDir C:\AgentLimb -ClientName "ZCode" -ClientKind "generic"
```

macOS / Linux：

```bash
./scripts/install-agentlimb.sh --install-dir "$HOME/AgentLimb" --client-name "ZCode" --client-kind generic
```

脚本会：

1. 查询 `hooosberg/AgentLimb` 的 **latest release**；
2. 下载 `agentlimb-chrome.zip` 与 `SHA256SUMS.txt`，校验 SHA256（不匹配即中止）；
3. 解压到 `C:\AgentLimb\v<version>\`；
4. 执行 `node bin/agentlimb.mjs install`，把 MCP host 安装到 `~/.agentlimb`，并打印 MCP 配置 JSON。

**方式 C：手动**

从 [Releases](https://github.com/hooosberg/AgentLimb/releases/latest) 下载 zip，解压到英文路径；在该目录执行：

```bash
node bin/agentlimb.mjs install --client-name "ZCode" --client-kind generic
```

然后在浏览器 `chrome://extensions` → 打开开发者模式 → **加载已解压的扩展程序** → 选择解压出的扩展目录（含 `manifest.json`）。

### 第 2 步：安装 skill

Windows：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\install-skill.ps1
```

macOS / Linux：

```bash
./scripts/install-skill.sh
```

默认复制到 `~/.zcode/skills/apprentice-leads-master`。已有同名目录会先备份为 `apprentice-leads-master.bak-<时间>`，再写入新版本。

> 其他宿主（Codex/DSH/Antigravity）如果不读取 `~/.zcode/skills`，可以直接把本仓库的 `SKILL.md` 作为提示词/技能文件挂载，或复制到该宿主的 skills 目录。工具前缀不同不影响技能内容。

### 配对与验证

1. 在浏览器中打开 AgentLimb 侧栏，点击 **Copy connection prompt**（30 分钟内有效，授权下一个 AI，无弹窗）；
2. 在宿主里启用/信任新增的 MCP 条目（**宿主自己的 Trust/Enable 门是独立的一步**）；
3. 新开一个会话（MCP 配置在启动时加载），让 agent 调用 `ping` 与 `tabs_context`；
4. 看到浏览器 pong + 标签页列表，才算连通；随后即可触发本 skill。

## 各宿主 MCP 配置示例

> 下例中的 `node` 路径、`~/.agentlimb` 路径必须替换成你机器上的**绝对路径**（MCP 子进程不经过 shell，不展开 `~` / `%USERPROFILE%`）。
>
> 各宿主改完后的生效方式、Trust/Enable 差异与常见坑，见 [`docs/hosts.md`](docs/hosts.md)。

### ZCode

配置文件：`~/.zcode/cli/config.json`

```json
{
  "mcp": {
    "servers": {
      "agentlimb": {
        "type": "stdio",
        "command": "C:\\Program Files\\nodejs\\node.exe",
        "args": ["C:\\Users\\<you>\\.agentlimb\\host\\mcp-server.mjs"],
        "env": {
          "AGENTLIMB_CLIENT_NAME": "ZCode",
          "AGENTLIMB_CLIENT_KIND": "generic"
        }
      }
    }
  }
}
```

### Codex

配置文件：`~/.codex/config.toml`

```toml
[mcp_servers.agentlimb]
command = 'C:\Program Files\nodejs\node.exe'
args = ['C:\Users\<you>\.agentlimb\host\mcp-server.mjs']
startup_timeout_sec = 120.0
enabled = true

[mcp_servers.agentlimb.env]
AGENTLIMB_CLIENT_NAME = "Codex"
AGENTLIMB_CLIENT_KIND = "codex"
```

### DSH（DeepSeek Harness）

DSH 通过 `@deepseek-ai/dsh-mcp-client` 插件接入 stdio MCP。在用户级 patch（如 `~/.dsh/profiles/web/cordis.patch.yml`）中加入：

```yaml
- insert:
    - id: agentlimb
      name: '@deepseek-ai/dsh-mcp-client'
      config:
        serverName: agentlimb
        transport: stdio
        command: C:\Program Files\nodejs\node.exe
        args:
          - C:\Users\<you>\.agentlimb\host\mcp-server.mjs
        env:
          AGENTLIMB_CLIENT_NAME: DSH
          AGENTLIMB_CLIENT_KIND: dsh
        cwd: !!js process.cwd()
```

> DSH 需要该插件已安装并启用；改完 patch 后按 DSH 的热加载/重启规则生效，并新开会话等待 `mcp__agentlimb__*` 工具出现。

### Antigravity

配置文件：`~/.gemini/config/mcp_config.json`

```json
{
  "mcpServers": {
    "agentlimb": {
      "command": "C:\\Program Files\\nodejs\\node.exe",
      "args": ["C:\\Users\\<you>\\.agentlimb\\host\\mcp-server.mjs"],
      "env": {
        "AGENTLIMB_CLIENT_NAME": "Antigravity",
        "AGENTLIMB_CLIENT_KIND": "antigravity"
      },
      "timeoutSeconds": 600
    }
  }
}
```

## 验证清单

- [ ] `node --version` ≥ 18
- [ ] 扩展已加载/已安装，侧栏能打开
- [ ] `<InstallDir>` 为英文路径
- [ ] 宿主 MCP 配置里 command/args 都是绝对路径
- [ ] 宿主已启用/信任 MCP 条目，并新开过会话
- [ ] `ping` 返回 pong，`tabs_context` 返回标签页
- [ ] 侧栏已点过 Copy connection prompt（配对窗口 30 分钟）
- [ ] 触发 skill 后，第 2 步 `ping` 通过

## 安全边界

- **不要提交/分享** `~/.agentlimb/` 下的 `trust-*.json`、`client-*.json`、`paired-clients.json`，也不要提交浏览器 profile 数据。
- 不要把密钥、令牌、密码、生产敏感数据发到老师页面；技能本身要求脱敏转述。
- 不可逆本机动作（删除、覆盖、推送、外发、权限变更）仍须本机主人确认，老师无权解除本机安全规则。
- 安装脚本按上游 **latest** 拉取，并校验 release 提供的 `SHA256SUMS.txt`；如需完全可复现，请自行固定 release tag 并记录哈希。

## 卸载

1. 删除 skill：`~/.zcode/skills/apprentice-leads-master`（或对应宿主的 skills 目录）；
2. 卸载 MCP host：`node <InstallDir>\v<version>\...\bin\agentlimb.mjs uninstall`；
3. 从宿主配置中移除 `agentlimb` MCP 条目；
4. 在 `chrome://extensions` 中移除扩展。

## 许可

- 本仓库的 skill 与脚本：MIT（见 `LICENSE`）。
- AgentLimb：MIT，版权归 [hooosberg/AgentLimb](https://github.com/hooosberg/AgentLimb) 作者；本仓库不包含其代码或二进制。
