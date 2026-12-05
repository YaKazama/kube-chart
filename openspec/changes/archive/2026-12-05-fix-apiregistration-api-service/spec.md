---
updated_at: "2026-12-05T05:36:56Z"
---

# APIService 点号名称与标签校验规格

## Purpose

修正 `apiservice` 名称模式对 APIService 名称的约束，并为 `base.name` 引入 `label` 模式承载标签值判定，使默认 `name` 标签在名称不满足标签值规则时省略而不中断渲染。

## ADDED Requirements

### Requirement: APIService 名称至少包含一个点号

系统 MUST 按 `APIService` 身份以 `apiservice` 模式校验 `metadata.name`，并 MUST 要求该名称至少包含一个点号。

`apiservice` 模式 MUST 接受可选的核心组形态 `v1.`，以及 `<version>.<group>` 形态的 DNS-1123 Subdomain 值；每个点分段 MUST 为 1 至 63 个字符且首尾为字母或数字，点分段之间由 `.` 分隔，字符集 MUST 为小写字母、数字与 `-`，总长 MUST 不超过 253 个字符。

名称不含点号，或不符合上述字符、分段与长度约束时，渲染 MUST 中断并报错。

#### Scenario: 点号名称渲染成功

- **WHEN** `metadata.name` 为 `v1beta1.metrics.k8s.io`
- **THEN** 系统 MUST 渲染成功，且 `metadata.name` 输出为 `v1beta1.metrics.k8s.io`

#### Scenario: 核心组形态名称渲染成功

- **WHEN** `metadata.name` 为 `v1.`
- **THEN** 系统 MUST 渲染成功，且 `metadata.name` 输出为 `v1.`

#### Scenario: 名称缺少点号

- **WHEN** `metadata.name` 为 `v1beta1`
- **THEN** 渲染 MUST 中断并报错

#### Scenario: 名称字符或分段非法

- **WHEN** `metadata.name` 含下划线等字符集外字符，或某个点分段的长度、首尾字符不符合要求
- **THEN** 渲染 MUST 中断并报错

### Requirement: 默认 name 标签派生与降级

系统 MUST 在最终标签集合为空时派生 `name` 标签；最终标签集合非空（例如已合入 Helm 标准标签或用户自定义标签）时 MUST NOT 派生该标签。启用 `justNameLabel` 时 MUST 跳过自定义标签与 Helm 标准标签合并，只输出该派生结果。派生与 `justNameLabel` 分支 MUST 共用同一名称解析结果，且该名称 MUST 只解析一次。

派生的标签值 MUST 由该名称校验能力的 `label` 模式取得：返回非空时 MUST 输出为 `labels.name`，返回空串时 MUST 省略该标签且 MUST NOT 中断渲染、截断或改写。

`labels.name` 一旦输出，MUST 与 `metadata.name` 完全一致。

#### Scenario: 合法名称生成 name 标签

- **WHEN** 未提供任何标签或提供空 `labels`，且标准化名称为 `v1beta1.metrics.k8s.io`
- **THEN** 输出 MUST 包含 `labels.name: v1beta1.metrics.k8s.io`

#### Scenario: justNameLabel 生成 name 标签

- **WHEN** `justNameLabel=true` 且 `label` 模式返回非空值
- **THEN** 输出 MUST 只包含 `name` 标签，其值与 `metadata.name` 一致

#### Scenario: label 模式返回空串时省略 name 标签

- **WHEN** `label` 模式对派生名称返回空串
- **THEN** 渲染 MUST 成功，`metadata.name` 完整输出，且输出 MUST NOT 包含 `labels` 键或空的 `labels` 映射

#### Scenario: 超长 APIService 名称省略 name 标签

- **WHEN** 标准化名称为 66 个字符的合法 APIService 名称
- **THEN** 渲染 MUST 成功，`metadata.name` 完整输出，且输出 MUST NOT 包含 `labels.name`

#### Scenario: 63 字符边界

- **WHEN** 标准化名称为 63 个字符的合法 APIService 名称
- **THEN** 渲染 MUST 成功且输出 `labels.name`

#### Scenario: helmLabels 不派生 name 标签

- **WHEN** 仅启用 `helmLabels=true` 且未提供 `labels`
- **THEN** 输出 MUST 只包含 Helm 标准标签，MUST NOT 包含派生的 `name` 标签

#### Scenario: 用户标签优先

- **WHEN** 输入提供非空且合法的 `labels`
- **THEN** 输出 MUST 以用户标签为准，且 MUST NOT 追加派生的 `name` 标签

### Requirement: 资源身份与名称模式的既有映射不变

系统 MUST 保持既有规则：`metadata.name` 按有效资源身份以 `rbac`（`ClusterRole`、`Role`、`ClusterRoleBinding`、`RoleBinding`）、`apiservice`（`APIService`）或 `name`（其余资源）模式校验。默认 `name` 标签的派生 MUST NOT 依赖该身份映射。

#### Scenario: RBAC 名称按 rbac 模式渲染

- **WHEN** 有效资源身份为 `ClusterRole`、`Role`、`ClusterRoleBinding` 或 `RoleBinding`，名称为 `role:admin`、`1role` 或 `role.admin`
- **THEN** 渲染 MUST 成功，且 `metadata.name` 完整输出该名称

#### Scenario: RBAC 名称受 rbac 模式约束

- **WHEN** 有效资源身份为上述 RBAC 之一，名称为 `_admin`
- **THEN** 渲染 MUST 中断并报错

#### Scenario: 非 RBAC 资源使用默认模式

- **WHEN** 有效资源身份为 `Deployment` 且名称为 `my-app`
- **THEN** 渲染 MUST 成功，`metadata.name` 输出 `my-app`，且输出 `labels.name: my-app`

### Requirement: 名称的 label 模式

系统 MUST 为该名称校验能力新增 `label` 模式，其规则为：接受空串；非空值 MUST 不超过 63 个字符，MUST 以字母或数字开头和结尾，中间字符 MUST 属于字母、数字、`-`、`_`、`.`。

`label` 模式 MUST 先按既有规则标准化名称（转小写、去除空白、去除尾部连字符），再以标准化结果判定。

名称不满足上述规则时，`label` 模式 MUST 返回空串且 MUST NOT 中断渲染；满足时 MUST 返回标准化名称。除 `label` 外，其余模式的非法取值 MUST 继续中断渲染，失败消息 MUST 与改造前一致。

#### Scenario: 合法名称返回标准化值

- **WHEN** 使用 `label` 模式校验 `my-app`、`v1beta1.metrics.k8s.io` 或 `My-App`
- **THEN** 返回 MUST 分别为 `my-app`、`v1beta1.metrics.k8s.io` 与 `my-app`

#### Scenario: 非法名称返回空串

- **WHEN** 使用 `label` 模式校验 `v1.`、`role:admin` 或总长 64 个字符的值
- **THEN** 返回 MUST 为空串，且渲染 MUST NOT 中断

#### Scenario: 长度边界

- **WHEN** 使用 `label` 模式校验总长 63 个字符与总长 64 个字符的值
- **THEN** 前者 MUST 返回该值，后者 MUST 返回空串

#### Scenario: 既有模式不变

- **WHEN** 使用 `1035`、`1123`、`1123sub` 或 `rbac` 模式校验其原有合法与非法取值
- **THEN** 校验结果与失败消息 MUST 与改造前一致

#### Scenario: label 不属于既有 RFC 校验模式

- **WHEN** 以 `label` 作为既有 RFC 校验能力的模式
- **THEN** 该能力 MUST 中断渲染，且失败消息中的合法取值集合 MUST 为 `1035`、`1123`、`1123sub`、`rbac`

## 非目标

- 不修正 `RFC1035_RBAC`，`rbac` 模式的名称校验语义保持不变。
- 不改变 `Deployment` 等资源 `metadata.name` 的既有 RFC1035 校验。
- 不新增 `APIService` 之外的资源类型名称模式。
- 不调整 `base.name` 的公开入参形式与既有 mode 命名。
- 不新增 `name`、`rbac`、`apiservice`、`label` 之外的名称模式。
- 不为 `base.labels` 引入名称模式控制键，也不在其内复制名称取值、标准化或模式校验。
- 不为名称与标签值不一致的情况提供截断、转义或字符改写。
- 不修改 `base.namespace`、`base.helmLabels` 或标签键相关常量。
