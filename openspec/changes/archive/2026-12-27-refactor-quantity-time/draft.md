---
change-id: refactor-quantity-time
updated_at: "2026-12-27T15:32:48Z"
---

# 统一 base.quantity 与 base.time 并校正官方正则

## 目标

- 统一 Quantity 与 Time/Duration 的校验归一能力：`definitions.quantity` 向 `base.quantity` 合并，`base.time` 保留在 `base.*`；二者与 `base.name`、`base.namespace`、`base.labels` 同级，作为公共模板。
- 按 Kubernetes 官方文档调整 Quantity 与 Time/Duration 的正则和格式边界，并完成全部验收。

## 需求

- 模板名使用小驼峰：`base.quantity`（含分类与比较子能力）与 `base.time`。
- 将 `definitions.quantity` 的通用 Quantity 校验合并入 `base.quantity`，现有 HPA 调用点改用 `base.quantity`；不再保留 `definitions.quantity`。
- `base.time` 保持单入口，兼容整数秒输入，并在实际渲染时完成整数秒向 Go duration 的转换。
- 依据 Kubernetes 官方文档校正 Quantity、Time、Duration 的合法格式与正则常量，覆盖合法与非法边界。

## 约束

- 正则与格式边界以本地 Kubernetes 官方参考（`openspec/references/` 路由）为准。
- `openspec` 通用规则保持不变；Quantity 与 Time 本身归属 Kubernetes API，按公共模板处理，不适用“两个及以上 API 组共用才提升 base”的一般下沉约束。
- 遵循 OPSX 变更流程与现有 Helm 分层、命名、契约规则。

## 非目标

- 不扩展本次统一与正则校正之外的资源字段或模板输出语义。
- 不拆分 Time 与 Duration 为独立模板，不移除整数秒兼容。

## 验收

- `templates/base/` 中的 `base.quantity` 与 `base.time` 作为公共模板，`definitions.quantity` 及其调用点完成合并与切换。
- 整数秒输入在实际渲染时输出 Go duration；Go duration 与 RFC3339 输入的行为符合规格。
- 按官方文档正则的实际渲染验证（合法、非法与边界样例）全部通过。
- 相关规格、设计、任务与文档同步更新，任务全部完成。

## 开放问题

- 无
