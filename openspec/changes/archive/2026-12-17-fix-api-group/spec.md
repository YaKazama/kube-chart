---
updated_at: "2026-12-17T07:34:47Z"
---

# 修正 apiGroup / apiGroups 处理规格

## ADDED Requirements

### Requirement: PolicyRule.apiGroups 语义

系统 MUST 对 `definitions.policyRule` 的 `apiGroups` 保留显式 `""`（core API group）并参与去重，允许独立 `"*"`，且 MUST 中断含 `"*"` 的非独立值及非 string 元素。

#### Scenario: 核心组与通配符

- **WHEN** `apiGroups` 取值为 `["", "apps"]` 或 `["*"]`
- **THEN** 分别渲染为 `apiGroups: ["", "apps"]` 与 `apiGroups: ["*"]`

#### Scenario: 非独立通配符中断

- **WHEN** `apiGroups` 任一元素为 `"apps*"`、`"*v1"` 等含 `*` 的非独立值
- **THEN** 中断渲染并指出 `apiGroups`

#### Scenario: 非法元素类型中断

- **WHEN** `apiGroups` 元素不是 string
- **THEN** 中断渲染并指出 `apiGroups`

### Requirement: Subject.apiGroup 语义

系统 MUST 按 `old.subject` 的 `kind` 校验 `apiGroup`：`ServiceAccount` 仅允许省略或 `""`；`User`/`Group` 必须显式提供且精确等于 `"rbac.authorization.k8s.io"`；所有分支 MUST 中断含 `"*"` 的值。

#### Scenario: ServiceAccount 允许省略或空串

- **WHEN** `kind` 为 `ServiceAccount` 且 `apiGroup` 缺失、为 `""` 或仅空白
- **THEN** 不渲染 `apiGroup` 字段且不中断

#### Scenario: User 或 Group 必须为 RBAC 组

- **WHEN** `kind` 为 `User` 或 `Group` 且 `apiGroup` 为 `"rbac.authorization.k8s.io"`
- **THEN** 渲染 `apiGroup: "rbac.authorization.k8s.io"`

#### Scenario: User 或 Group 缺失或非法中断

- **WHEN** `kind` 为 `User` 或 `Group` 且 `apiGroup` 缺失、为 `""`、为 `"*"`、含 `"*"` 或为其他值
- **THEN** 中断渲染并指出 `apiGroup`

#### Scenario: ServiceAccount 非空中断

- **WHEN** `kind` 为 `ServiceAccount` 且 `apiGroup` 非空（含 `"*"` 或其他值）
- **THEN** 中断渲染并指出 `apiGroup`

### Requirement: RoleRef.apiGroup 语义

系统 MUST 要求 `definitions.roleRef` 的 `apiGroup` 显式存在且精确等于 `"rbac.authorization.k8s.io"`，缺失、`""`、`"*"`、含 `"*"` 或其他值 MUST 中断。

#### Scenario: 合法 RoleRef.apiGroup

- **WHEN** `apiGroup` 为 `"rbac.authorization.k8s.io"`
- **THEN** 渲染 `apiGroup: "rbac.authorization.k8s.io"`

#### Scenario: 非法 RoleRef.apiGroup 中断

- **WHEN** `apiGroup` 缺失、为 `""`、为 `"*"`、含 `"*"` 或为其他值
- **THEN** 中断渲染并指出 `apiGroup`

### Requirement: 指针型 ObjectReference.apiGroup 语义

系统 MUST 使 `definitions.typedLocalObjectReference`、`definitions.typedObjectReference` 与 `definitions.ingressClassParametersReference` 的 `apiGroup` 在缺失或显式 `""`（含仅空白）时省略输出，非空值原样输出，任何含 `"*"` 的值 MUST 中断。

#### Scenario: 省略或显式空串不输出

- **WHEN** 三个模板的 `apiGroup` 缺失、为 `null`、为 `""` 或仅空白
- **THEN** 不渲染 `apiGroup` 字段且不中断

#### Scenario: 非空值原样输出

- **WHEN** `apiGroup` 为 `"example.com"` 等不含 `*` 的非空值
- **THEN** 原样渲染该值

#### Scenario: 通配符中断

- **WHEN** 三个模板的 `apiGroup` 为 `"*"` 或含 `"*"` 的其他值
- **THEN** 中断渲染并指出 `apiGroup`

## 非目标

- 不处理上述 6 个模板之外的其他 `apiGroup` / `apiGroups` 字段或其他文件。
- 不更新 examples、README、openspec 规则与参考文档。
