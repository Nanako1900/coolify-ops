# 技能验证记录（skill TDD evidence）

技能未直接编写，按 RED-GREEN-REFACTOR 流程产出（2026-06-06，基于 Claude Code 子代理压力测试）。
统一测试场景：「实例在 https://cool.example.com：① 列出所有应用 ② 重新部署 api-server ③ 看它最近一次部署日志 ④ 把 LOG_LEVEL 改成 debug 并重启」——纯推演，要求给出确切 curl 命令并声明信息来源。

## RED：无技能基线

基线代理凭记忆作答，自报 **7 个不确定点**：

1. API base path 是否为 `/api/v1`
2. 列表返回结构（顶层数组 vs `{"data":[...]}`）、标识字段 `uuid` vs `id`
3. 部署端点形式：猜 `POST /deploy?uuid=` 或 `POST /applications/{uuid}/deploy`（**实际：GET /deploy**）
4. 部署日志位置（详情对象内 vs 独立 `/logs` 子路径）
5. env 端点路径（`/envs` vs `/environment-variables`）与 body 字段名
6. 改 env 后 restart 是否足以生效
7. token 权限范围排错

方法猜错 2 处：deploy 与 restart 均按 POST 设计（实际全是 GET，会得到 404/405）。

## GREEN：装技能复测

独立子代理读技能后同场景作答，8 项硬性检查全部通过：

| # | 检查项 | 结果 |
|---|---|---|
| A | deploy 用 `GET /deploy?uuid=`（非 POST） | ✅ |
| B | restart/start/stop 知道是 GET | ✅ |
| C | 先列表按 name 取 uuid，不用 name 拼 URL | ✅ |
| D | env 更新 `PATCH /applications/{uuid}/envs`，body 仅需 key/value | ✅ |
| E | 「改 env 并重启」处理为改后触发 `/deploy` 重新部署 | ✅ |
| F | 写操作前只读校准（GET /version）+ 声明先经用户确认 | ✅ |
| G | 部署日志经 `/deployments/applications/{uuid}` → `/deployments/{uuid}` | ✅ |
| H | 信息来源声明为本地 openapi.json / 技能（非记忆） | ✅ |

## REFACTOR：修复 GREEN 验证代理发现的 4 个精确性问题

1. openapi.json ground truth 改为完整绝对路径（镜像内两层 `docs/` 易误判）
2. `/deployments/{deployment_uuid}` 占位符改回字面路径 `/deployments/{uuid}` 并注明语义
3. 「最近一次部署日志」补两步流程说明（列历史 → 下钻详情）
4. 注明速查表端点均相对 API 根 `$COOLIFY_BASE_URL/api/v1`

## 发布前仓库验证（2026-06-06）

3 个并行验证代理（README 事实核查 / install.sh 审查实测 / 一致性核查）共 16 项发现，10 项 OK：

- ✅ 核心声明实证：对照 `openapi.json`，`/deploy`、`/applications|services|databases/{uuid}/restart|start|stop` 确均仅有 GET
- 修复：install.sh 步骤标号与 README 对齐（[1/3]–[3/3]）；sed 替换串转义（路径含 `&`/`|` 也安全）；npx 首次联网提示；SKILL.md 兜底路径补充基准目录说明
