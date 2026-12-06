# 各宿主接入说明

本页补充 README 中的四段配置示例，重点写清「改完之后怎么生效」和常见坑。所有示例都假设：

- AgentLimb 已安装到 `C:\AgentLimb\v<version>\...`（Windows）或 `~/AgentLimb/v<version>/...`；
- MCP host 已由 `node bin/agentlimb.mjs install` 安装到 `~\.agentlimb\host\mcp-server.mjs`；
- `node` 使用**绝对路径**（`where node` / `which node` 的结果）。

## 工具命名不同不影响技能

不同宿主暴露的 MCP 工具前缀不同：

| 宿主 | 常见前缀 |
|---|---|
| ZCode | `mcp__agentlimb__ping` 等 |
| Codex | `agentlimb__ping` 或 `mcp__agentlimb__ping`（取决于版本） |
| DSH | `mcp__agentlimb__*`（由 dsh-mcp-client 生成） |
| Antigravity | `mcp__agentlimb__*` 或 `agentlimb__*` |

`SKILL.md` 已写明按语义匹配 `ping / tabs_context / navigate / read_page / find / form_input / computer / javascript_eval / wait`，不要因为前缀不同判定未安装。

## ZCode

- 配置文件：`~/.zcode/cli/config.json`（用户级，所有会话生效）。
- 条目位置：`mcp.servers.agentlimb`。
- 生效方式：MCP 配置在会话启动时加载，**改完必须新开会话**；不需要重启整个应用。
- 验证：新会话里能列出 `mcp__agentlimb__*` 工具；调用 `ping` 返回 pong。

## Codex

- 配置文件：`~/.codex/config.toml`。
- 条目：`[mcp_servers.agentlimb]` 与 `[mcp_servers.agentlimb.env]`。
- 生效方式：完全退出并重开 Codex 桌面端（运行中实例会把旧配置留在内存）；CLI 可用 `codex mcp list` 检查。
- 注意：`command` 必须是 `.exe` 绝对路径；Windows 下 `node` 若是 nvm 管理的版本，路径会带版本号，升级 Node 后要同步更新。

## DSH（DeepSeek Harness）

- 接入插件：`@deepseek-ai/dsh-mcp-client`（stdio 或 streamable-http）。
- 配置位置：用户级 patch，例如 `~/.dsh/profiles/web/cordis.patch.yml`，用 `insert` 增加一个 plugin 条目。
- 生效方式：按 DSH 的热加载规则生效；若显示 `restart-required`，重启宿主；**新开会话**等待 `mcp__agentlimb__*` 工具出现（初始发现是异步的）。
- 注意：DSH 是单写者模型，改 patch 前避免与另一实例共用同一个 home；凭据/路径不要写进会提交的 bundle。

## Antigravity

- 配置文件：`~/.gemini/config/mcp_config.json`。
- 条目：`mcpServers.agentlimb`，支持 `timeoutSeconds`。
- 生效方式：重载 MCP 或重启 Antigravity；新开会话验证工具列表。
- 注意：Antigravity 的 Trust/Enable 门与浏览器侧配对是两件事，缺一不可。

## 常见问题

**ping 失败，提示 not authorized**

侧栏的 Copy connection prompt 授权窗口是 30 分钟且一次有效。重新点一次，再重试同一个工具调用；不要为此改 MCP 配置或重装。

**工具列表里没有 agentlimb**

1. 配置是否改在正确的文件；
2. `command`/`args` 是否为绝对路径；
3. 是否新开过会话/重启过宿主；
4. 宿主的 Trust/Enable 是否打开。

**扩展加载失败**

Windows 下安装目录必须是纯英文路径；含中文/空格的路径会导致扩展加载失败。把 release 解压到 `C:\AgentLimb` 这类路径再加载。

**扩展 ID 每次不同**

未打包（Load unpacked）扩展的 ID 由安装目录路径派生，换目录就会变，这是正常现象。不要在任何脚本/文档里写死扩展 ID；配对与信任按客户端身份管理，不依赖扩展 ID。

**想固定版本而不是 latest**

`install-agentlimb.ps1` 默认查 latest。需要可复现时，把 release tag 固定下来，并记录 `SHA256SUMS.txt` 中的哈希；或直接使用上游 release 页面手动安装。
