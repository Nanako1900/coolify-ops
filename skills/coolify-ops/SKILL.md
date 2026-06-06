---
name: coolify-ops
description: Use when 用户要操作或查询 Coolify 实例/集群——部署、重新部署、重启、启停应用，查看部署或运行日志，改环境变量，管理应用/服务/数据库/服务器/项目，或提到 Coolify API、coolify token、coolify 实例。Also use when 回答 Coolify 配置/使用问题（本地有官方文档镜像）。
---

# coolify-ops — 用 API 操作 Coolify 集群

## 核心原则

**端点以本地镜像的 `openapi.json` 为准，永远不要凭记忆猜 Coolify API**。
该 API 设计反直觉：`deploy`/`restart`/`start`/`stop` 全部是 **GET** 请求——凭记忆写 POST 会得到 405/404。

文档镜像根：`/Users/nanako/Dropbox/SProject/coolify-ops/docs/`
ground truth 完整路径：`/Users/nanako/Dropbox/SProject/coolify-ops/docs/docs/api-reference/api/openapi.json`（镜像内有两层 `docs/`，是正常的 URL 路径映射）。
镜像缺失时重建：`npx docsdl https://coolify.io/docs -o <镜像根>`（已有则为增量更新）。

## 连接配置

```bash
export COOLIFY_BASE_URL="https://<你的实例>"   # API 根 = $COOLIFY_BASE_URL/api/v1
export COOLIFY_API_TOKEN="..."                 # 实例 UI: Keys & Tokens → API tokens 创建
AUTH=(-H "Authorization: Bearer $COOLIFY_API_TOKEN")
```

任何写操作前，先用只读请求校准连通性与 token：`curl -sS "${AUTH[@]}" $COOLIFY_BASE_URL/api/v1/version`
（401→token 错；404→base path 错；403→token 权限不足）

## 快速参考（已对照 openapi.json 验证）

表中端点均相对于 API 根 `$COOLIFY_BASE_URL/api/v1`。
看"最近一次部署日志"是两步：先列部署历史取最新条目的 deployment uuid，再下钻详情。

| 任务 | 调用 |
|---|---|
| 健康/版本 | `GET /health` · `GET /version` |
| 列出所有应用 | `GET /applications`（按 `name` 找到目标，取 **`uuid`**） |
| 全部资源总览 | `GET /resources` |
| **部署/重新部署** | `GET /deploy?uuid={uuid}`（可加 `&force=true` 无缓存重建；uuid 可逗号分隔批量；也支持 `tag=`、`pr=`） |
| 部署历史 | `GET /deployments/applications/{uuid}` |
| 部署详情+构建日志 | `GET /deployments/{uuid}`（此处 uuid 指 **deployment** 的 uuid，来自 deploy 响应或上一行历史列表） |
| 应用运行时日志 | `GET /applications/{uuid}/logs` |
| 重启 / 启动 / 停止 | `GET /applications/{uuid}/restart` · `/start` · `/stop`（注意：GET） |
| 列出环境变量 | `GET /applications/{uuid}/envs` |
| 改/建环境变量 | `PATCH`（已存在）/ `POST`（新建）`/applications/{uuid}/envs`，body `{"key":"K","value":"V"}`（必填仅这两个） |
| 批量改 env | `PATCH /applications/{uuid}/envs/bulk` |

services / databases 与 applications 同构（`/services/{uuid}/restart`、`/databases/{uuid}/envs` 等）；
databases 另有 `/databases/{uuid}/backups`。表里没有的端点 → 查 `<镜像根>/docs/api-reference/api/<资源>/<操作>.md`（镜像根见「核心原则」）或 openapi.json。

## 关键惯例

- **资源定位用 `uuid` 不用 name**：先 `GET /applications` 按 name 筛出 uuid，再操作
- **改 env 后触发 `GET /deploy?uuid=` 重新部署**确保新值注入（仅 restart 不保证生效）
- **写操作（deploy/stop/restart/PATCH/DELETE）先向用户确认再执行**；DELETE 必须逐个确认
- token 只经环境变量引用，不回显、不落盘、不进 git

## 典型流程：改 env 并生效

```bash
B=$COOLIFY_BASE_URL/api/v1
UUID=$(curl -sS "${AUTH[@]}" $B/applications | jq -r '.[] | select(.name=="api-server") | .uuid')
curl -sS "${AUTH[@]}" -X PATCH -H 'Content-Type: application/json' \
  -d '{"key":"LOG_LEVEL","value":"debug"}' $B/applications/$UUID/envs
curl -sS "${AUTH[@]}" "$B/deploy?uuid=$UUID"        # 重新部署使其生效
curl -sS "${AUTH[@]}" $B/deployments/applications/$UUID   # 跟踪部署状态
```

## Coolify 配置/使用问答

先读镜像 `docs/_index.md` 定位页面再回答（每页 frontmatter `source` 是原始 URL，可引用）；不要逐页 WebFetch 在线站。

## 常见错误

| 错误做法 | 正确做法 |
|---|---|
| 凭记忆写 `POST /deploy` 或 `POST .../restart` | 它们是 GET；不确定就查 openapi.json |
| 用应用 name 拼 URL | 先列表查 uuid |
| 改完 env 只 restart | 触发 `/deploy` 重新部署 |
| 未校准就直发写操作 | 先 `GET /version` 验证连通与 token |
