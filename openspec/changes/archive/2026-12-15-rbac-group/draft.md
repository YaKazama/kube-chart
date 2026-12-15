---
change-id: rbac-group
updated_at: "2026-12-14T13:11:38Z"
---

# RBAC 模板组

## 目标

- 参考 Kubernetes API v1.36 RBAC 定义创建模板并处理，提供 cluster 级与命名空间级 RBAC 资源的渲染能力。

## 需求

- 覆盖以下顶层模板：`rbac.clusterRole`、`rbac.clusterRoleBinding`、`rbac.role`、`rbac.roleBinding`。
- 覆盖以下定义模板：`definitions.aggregationRule`、`definitions.labelSelector`、`definitions.objectMeta`、`definitions.policyRule`、`definitions.roleRef`、`old.subject`。
- `old.subject` 指 `rbac.authorization.k8s.io/v1` 的 `Subject`（见官方文档 `#subject-v1-rbac-authorization-k8s-io`）。
- 不处理 `status` 字段。
- 按官方文档顺序渲染字段。
- `apiVersion` / `kind` 为固定值。
- 「必要的显式字符串不能省略，需要显式渲染」以官方文档说明为准；`PolicyRule.apiGroups` 的 `""` 表示核心 API 组、`"*"` 表示所有 API 组，`""` 为有效显式值，不能省略。
- 顶层模板为 4 个，禁止过度复用及抽象模板。
- 顶层模板之外的其他模板遵循父模板清洗及去重去空、子模板渲染；去重去空由 Helm 函数处理。
- 采用直白写法。
- 校验、必填 / 可选、中断报错等行为以官方文档说明为准。
- `PolicyRule.apiGroups` 保留显式空字符串 `""` 并去重；其他数组字段用 Helm 函数去空去重。
- `old.subject` 按官方说明校验：`kind` 必填且大小写不敏感归一化为 `User` / `Group` / `ServiceAccount`，`name` 必填；`ServiceAccount` 要求 `namespace` 非空且不接受非空 `apiGroup`；`User` / `Group` 不接受非空 `namespace`；不自动补默认 `apiGroup`。
- `roleRef` 必填（缺失或空中断），`subjects` 可选（缺失或空数组不输出）。

## 期望输入格式

- values 中 `rbac.clusterRole`、`rbac.clusterRoleBinding`、`rbac.role`、`rbac.roleBinding` 对应 4 个顶层模板的输入。
- 仅支持原生 Kubernetes 结构（map / array），不引入抽象字符串简写。

## 约束

- Kubernetes API `>= v1.36.0`；Chart 为 library Chart。
- metadata 在 cluster 层级资源中不能渲染 `namespace`。
- 参考已有模板实现，遵守 `openspec/` 约束。

## 非目标

- 不处理 `status` 字段。
- 本次不处理抽象字符串简写结构，后续再考虑。

## 验收

- 4 个顶层模板在 `helm template` 下按官方字段顺序输出对应 RBAC 资源，且 cluster 层级资源不输出 `namespace`。
- 顶层模板之外的模板只负责父模板清洗去重去空与子模板渲染。

## 开放问题

- 无。
