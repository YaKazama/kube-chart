---
updated_at: "2026-12-15T13:52:28Z"
---

# storagemigration.storageVersionMigration 规格

## Purpose

新增 `storagemigration.storageVersionMigration`、`storagemigration.storageVersionMigrationSpec` 与 `definitions.groupResource` 模板，用于渲染 Kubernetes `storagemigration.k8s.io/v1beta1` StorageVersionMigration 资源，并让 `definitions.objectMeta` 在 StorageVersionMigration 身份下不输出 `namespace`。

## ADDED Requirements

### Requirement: StorageVersionMigration 顶层资源渲染

系统 MUST 提供顶层模板 `storagemigration.storageVersionMigration`，按 `apiVersion`、`kind`、`metadata`、`spec` 顺序输出单个 `storagemigration.k8s.io/v1beta1` StorageVersionMigration YAML 资源。`apiVersion` MUST 固定为 `storagemigration.k8s.io/v1beta1`，`kind` MUST 固定为 `StorageVersionMigration`。

系统 MUST 以当前上下文委托 `definitions.objectMeta` 渲染 `metadata`，并校验其返回值为非空合法 map；MUST NOT 额外强制要求 `metadata.name` 存在。系统 MUST 在 StorageVersionMigration 资源身份下不输出 `metadata.namespace`。

系统 MUST NOT 读取、校验或输出 `status`；输入包含 `status` 时 MUST 静默忽略。`spec` 为可选字段：系统 MUST 以当前上下文委托 `storagemigration.storageVersionMigrationSpec` 渲染 `spec`；子模板返回空内容时 MUST 省略 `spec` 且 MUST NOT 失败；子模板返回无效 YAML 时 MUST 中断渲染。

#### Scenario: 最小有效输入

- **WHEN** 调用方提供满足 `definitions.objectMeta` 规则的 `name` 且未提供 `resource`
- **THEN** 输出固定 `apiVersion`、`kind` 与 `metadata`，且不输出 `spec` 和 `status`

#### Scenario: 不输出 namespace

- **WHEN** 输入同时包含 `name` 与 `namespace`
- **THEN** `metadata` 不包含 `namespace`，其余有效 metadata 字段按 `definitions.objectMeta` 规则输出

#### Scenario: 不额外强制 metadata.name

- **WHEN** `definitions.objectMeta` 可基于 `generateName` 与有效 `labels` 生成非空合法 metadata 且输入不含 `name`
- **THEN** 资源渲染成功且不因缺少 `metadata.name` 失败

#### Scenario: 忽略 status

- **WHEN** 输入包含任意 `status` 字段
- **THEN** 输出不包含 `status`，也不因 `status` 内容中断

#### Scenario: spec 为空时省略

- **WHEN** `storagemigration.storageVersionMigrationSpec` 返回空内容
- **THEN** 顶层输出不包含 `spec` 且不中断

#### Scenario: metadata 无效

- **WHEN** `definitions.objectMeta` 返回空内容或无效 YAML
- **THEN** 顶层渲染中断

### Requirement: StorageVersionMigration spec 的 resource 归一化

系统 MUST 在 `storagemigration.storageVersionMigrationSpec` 中仅渲染 `resource` 字段（GroupResource），不包含 `spec` 父键与 `status`；除 `resource` 及其同级别名外的入参字段 MUST 静默忽略。

`resource` 缺失、为 `null`、为空字符串或仅含空白时，系统 MUST 返回空内容且 MUST NOT 失败。

`resource` 为非空原生 map 时，系统 MUST 以该 map 委托 `definitions.groupResource` 渲染；空 map `{}` MUST 中断渲染。`resource` 为字符串时，系统 MUST 先按 YAML 标量语义解码并去除首尾空白；结果为空时 MUST 按空字符串处理返回空内容；非空时 MUST 按 `<resource> <group>` 简写解析：固定 2 段，资源在前、API group 在后；段间使用一个或多个空格或逗号分隔且可混用；首尾空白忽略；空段 MUST 仅接受 `""` 或 `''`，两段均为空值允许；非空段 MUST 为不含空格或逗号的裸 token，且 MUST NOT 包含单引号或双引号。段数不是 2、存在未加引号的空段、非空段包含引号或无法分割为 2 段时 MUST 中断渲染。解析结果 MUST 作为 GroupResource map 委托 `definitions.groupResource` 渲染；空段 MUST 以空字符串 `group` 或 `resource` 传给 `definitions.groupResource`。

`resource` 类型既非 map 也非 string 时 MUST 中断渲染。委托 `definitions.groupResource` 返回无效 YAML 或空内容时 MUST 中断渲染。渲染结果 MUST 在 `resource` 下包含 `group` 与 `resource` 字段。

#### Scenario: 原生 GroupResource map

- **WHEN** `resource` 为 `group: "apps"`、`resource: "deployments"` 的 map
- **THEN** 输出 `resource` 字段，其下包含 `group: "apps"` 与 `resource: "deployments"`

#### Scenario: 字符串简写与分隔符

- **WHEN** `resource` 为字符串 `deployments apps`、`deployments,apps`、`  deployments , apps  ` 或 `deployments   apps`
- **THEN** 均渲染为 `group: "apps"` 与 `resource: "deployments"`

#### Scenario: 显式空段

- **WHEN** `resource` 为字符串 `"" ""` 或 `'' ''`
- **THEN** 渲染 `group: ""` 与 `resource: ""` 且不中断

#### Scenario: 非空段带引号

- **WHEN** `resource` 字符串的任一段为非空且包含单引号或双引号（如 `"deployments" apps`、`'deployments' apps` 或 `"deployments apps"`）
- **THEN** 渲染中断

#### Scenario: 空值省略 spec

- **WHEN** `resource` 缺失、为 `null`、为空字符串或仅含空白
- **THEN** `storagemigration.storageVersionMigrationSpec` 返回空内容且不失败

#### Scenario: 空 map 中断

- **WHEN** `resource` 为空 map `{}`
- **THEN** 渲染中断

#### Scenario: 简写格式非法

- **WHEN** `resource` 字符串只有 1 段、超过 2 段、包含未加引号的空段（如 `pods,` 或 `,apps`）或无法分割为 2 段
- **THEN** 渲染中断

#### Scenario: 非法类型

- **WHEN** `resource` 为数字、布尔、列表或其他既非 map 也非 string 的类型
- **THEN** 渲染中断

### Requirement: GroupResource 字段解析与渲染

系统 MUST 在 `definitions.groupResource` 中仅渲染 `group` 与 `resource`（string）字段，顺序为 `group`、`resource`，不包含父级键、`status` 或其他字段。

`group` 与 `resource` 均 MUST 为必填：所有来源均未取得值、仅提供 `null`，或仅由非直接上下文来源提供空字符串时 MUST 中断渲染；非 string 类型 MUST 中断渲染；直接上下文提供非 `null` 的规范键或同级别名时，显式空字符串 MUST 允许并渲染为 `""`。

字段取值 MUST 遵循四层来源优先级：上下文自身 > `.Context` > `.Values` > `.Values.global`。同一来源内，非空同级 `<字段>Alias` MUST 先于规范键生效；空的或缺失的 `<字段>Alias` MUST 回退到同来源规范键；别名 MUST NOT 跨来源生效。`null` MUST 按未提供处理。显式空字符串 MUST 不阻止回退到低优先级来源的非空值；低优先级来源的空字符串 MUST 按未提供处理。

字段值 MUST 按 YAML 标量语义解码并去除首尾空白；解码并 trim 后非空时 MUST 保留并以双引号标量输出。读取到值时若解码并 trim 后为空，MUST 渲染为 `""`。所有来源均未取得值时，若传入 `definitions.groupResource` 的直接上下文 map 存在非 `null` 的 `group` 或 `groupAlias`（对 `resource` 字段为 `resource` 或 `resourceAlias`），该字段 MUST 渲染为 `""`；否则 MUST 按必填缺失中断。两个字段 MUST 始终以双引号标量渲染。

#### Scenario: 常规渲染

- **WHEN** 解析得到 `group` 为 `apps`、`resource` 为 `deployments`
- **THEN** 按顺序输出 `group: "apps"` 与 `resource: "deployments"`

#### Scenario: 直接上下文空值渲染

- **WHEN** 直接上下文提供 `group: ""` 或 `group: "   "`，`resource` 为 `pods`，其他来源无 `group`
- **THEN** 输出 `group: ""` 与 `resource: "pods"` 且不中断

#### Scenario: 空白字符串渲染为空串

- **WHEN** 当前上下文未提供 `group`，`.Values` 提供 `group: "   "`，且传入 `definitions.groupResource` 的直接上下文 map 无 `group` 或 `groupAlias`
- **THEN** 输出 `group: ""` 且不中断

#### Scenario: 显式空字符串不阻止低优先级回退

- **WHEN** 当前上下文提供 `group: ""`，而 `.Values` 提供 `group: "apps"`
- **THEN** 输出 `group: "apps"` 且不中断

#### Scenario: 低优先级空字符串按未提供处理

- **WHEN** 当前上下文未提供 `group` 或 `groupAlias`，仅 `.Values` 提供 `group: ""`
- **THEN** 渲染中断（必填缺失）

#### Scenario: 直接上下文空别名渲染为空串

- **WHEN** 直接上下文仅提供 `groupAlias: ""` 且其他来源无有效 `group`
- **THEN** 输出 `group: ""` 且不中断

#### Scenario: null 按未提供处理

- **WHEN** 当前上下文提供 `group: null` 且其他来源无有效 `group`
- **THEN** 渲染中断（必填缺失）

#### Scenario: 同源别名优先级

- **WHEN** 当前上下文提供非空 `groupAlias: "core"` 与 `group: "apps"`
- **THEN** 输出 `group: "core"`

#### Scenario: 空别名回退规范键

- **WHEN** 当前上下文提供 `groupAlias: ""` 与 `group: "apps"`
- **THEN** 输出 `group: "apps"`

#### Scenario: 空别名且规范键缺失时继续低优先级来源

- **WHEN** 当前上下文提供 `groupAlias: ""` 且未提供 `group`，而 `.Values` 提供 `group: "apps"`
- **THEN** 输出 `group: "apps"`

#### Scenario: 必填缺失

- **WHEN** `group` 或 `resource` 在所有来源中均缺失或仅为 `null`
- **THEN** 渲染中断

#### Scenario: 非字符串类型

- **WHEN** `group` 或 `resource` 为数字、布尔、map 或列表
- **THEN** 渲染中断

### Requirement: ObjectMeta 对 StorageVersionMigration 省略 namespace

系统 MUST 在 `definitions.objectMeta` 的有效资源身份为 `StorageVersionMigration` 时省略 `namespace`；其他资源身份的 `namespace` 行为 MUST 保持不变。

#### Scenario: StorageVersionMigration 身份省略 namespace

- **WHEN** 以有效资源身份 `StorageVersionMigration` 调用 `definitions.objectMeta` 且输入包含 `namespace`
- **THEN** 输出不包含 `namespace`

#### Scenario: 其他资源身份保持现状

- **WHEN** 以非 `StorageVersionMigration` 的命名空间级资源身份调用 `definitions.objectMeta` 且输入包含 `namespace`
- **THEN** 输出包含 `namespace`

## 非目标

- 不渲染 `status`。
- 不校验 `group` 或 `resource` 的 Kubernetes 名称格式，也不引入 API 未定义的枚举。
