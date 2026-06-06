# coolify-ops

> Operate your Coolify cluster from Claude Code in natural language — a TDD-verified skill backed by a local mirror of the official docs.
>
> 用自然语言让 Claude Code 操作你的 Coolify 集群：经 TDD 验证的技能 + 本地官方文档镜像。

```
你：「把 api-server 的 LOG_LEVEL 改成 debug 并生效」
Claude：列应用取 uuid → PATCH envs → 触发 /deploy 重新部署 → 跟踪部署状态
```

## Why / 为什么

- Coolify v4 API 有反直觉设计：**`deploy` / `restart` / `start` / `stop` 全部是 GET 请求**——AI 凭记忆会写成 POST，得到 404/405。基线测试中无技能的代理自报 7 个不确定点、2 处方法猜错（见 [TESTING.md](TESTING.md)）。
- 本技能把**逐项对照 `openapi.json` 验证过**的端点速查表喂给 Claude：不猜端点、用 uuid 定位资源、改 env 后知道要 redeploy 而非仅 restart。
- 配置/使用问答直接读本地官方文档镜像（[docsdl](https://github.com/Nanako1900/docsdl) 生成，可增量更新），不逐页抓在线站。

## Quick start / 快速开始

```bash
git clone https://github.com/Nanako1900/coolify-ops
cd coolify-ops && ./install.sh
```

`install.sh` 做三件事（幂等，可重复运行）：

1. `npx docsdl` 拉取 / 增量更新 coolify.io/docs 镜像到 `./docs`（首次 571 页约 1–2 分钟，之后只下变化页）
2. 安装技能到 `~/.claude/skills/coolify-ops/`
3. 自动把技能内的镜像路径改写为你的 clone 位置（跨机器可移植的关键）

操作集群前设置环境变量：

```bash
export COOLIFY_BASE_URL="https://<your-instance>"
export COOLIFY_API_TOKEN="..."   # Coolify UI: Keys & Tokens → API tokens
```

## What you can say / 对 Claude 说

- 「列出我 coolify 上的所有应用」「重新部署 api-server」
- 「看看 xxx 最近一次部署日志」
- 「把 LOG_LEVEL 改成 debug 并生效」
- 任何 Coolify 配置 / 使用问题 → 基于本地官方文档回答并附来源 URL

## Safety / 安全设计

- 写操作（deploy / stop / restart / PATCH / DELETE）执行前先向用户确认，DELETE 逐个确认
- 任何写操作前先 `GET /version` 只读校准连通性与 token（401/403/404 分类排错）
- token 只经环境变量引用：不回显、不落盘、不进 git

## How it was built / 构建方式

技能按 RED-GREEN-REFACTOR（[skill TDD](https://github.com/obra/superpowers)）验证，而非直接编写：

| 阶段 | 结果 |
|---|---|
| RED 基线（无技能） | 代理凭记忆列出 7 个不确定点；deploy/restart 误猜为 POST |
| GREEN（装技能复测） | 同场景 8 项硬性检查全部通过 |
| REFACTOR | 修复验证代理发现的 4 个文档精确性问题（路径、占位符歧义等） |

完整证据（场景、检查清单、发布前 3 路独立验证）见 [TESTING.md](TESTING.md)。

## Repo layout / 结构

```
coolify-ops/
├── install.sh                     # 一键安装：镜像 + 技能 + 路径改写
├── skills/coolify-ops/SKILL.md    # 技能本体
└── docs/                          # 文档镜像（本地生成，不入库）
```

## Updating / 维护

```bash
./install.sh   # 文档增量更新 + 技能重装，随时可跑
```

## License

MIT © Nanako1900。Coolify 文档内容版权归 [coollabsio](https://github.com/coollabsio/coolify)；本仓库不分发文档副本，镜像由使用者本地生成。
