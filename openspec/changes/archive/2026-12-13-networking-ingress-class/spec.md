---
updated_at: "2026-12-13T09:24:48Z"
---

# networking.ingressClass 规格

## Purpose

为 Chart 增加渲染 Kubernetes `networking.k8s.io/v1` `IngressClass` 顶层资源、其 `IngressClassSpec` 字段片段与 `IngressClassParametersReference` 字段片段的能力，并支持 `parameters` 的抽象字符串归一化。

## ADDED Requirements

### Requirement: 渲染 networking.k8s.io/v1 IngressClass

系统 MUST 通过 `networking.ingressClass` 渲染单个 `networking.k8s.io/v1` `IngressClass`。输出 MUST 依次包含 `apiVersion`、`kind`、`metadata`、`spec`；`apiVersion` MUST 为 `networking.k8s.io/v1`，`kind` MUST 为 `IngressClass`。`metadata` 与 `spec` MUST 非空，MUST NOT 输出 `status`，且 `metadata` MUST NOT 包含 `namespace`。

`metadata` 与 `spec` 子模板 MUST 接收当前上下文 `.`。

`metadata.name` MUST 存在且非空，MUST 沿用既有默认名称模式（RFC1035、最多 63 字符）；`metadata` 的其他字段 MUST 沿用既有 metadata 渲染行为。

#### Scenario: 最小有效输入

- **WHEN** 传入合法 `name` 与必填 `controller`
- **THEN** 输出依次包含 `apiVersion`、`kind`、非空 `metadata`、非空 `spec`，且不包含 `status` 与 `namespace`

#### Scenario: 输入包含 namespace

- **WHEN** 输入包含 `namespace`
- **THEN** 输出的 `metadata` MUST NOT 包含 `namespace`

#### Scenario: metadata 缺少名称

- **WHEN** `name` 缺失、为空或不符合既有默认名称规则
- **THEN** 渲染 MUST 以明确错误中止，不输出资源

#### Scenario: spec 为空

- **WHEN** `controller` 缺失或为空白，导致 `spec` 为空
- **THEN** 渲染 MUST 以明确错误中止，不输出资源

### Requirement: 渲染 IngressClassSpec

系统 MUST 通过 `networking.ingressClassSpec` 从当前上下文 `.` 读取顶层 `controller` 与 `parameters` 并渲染 `IngressClassSpec` 字段片段。输出 MUST 只包含 `controller` 与 `parameters`，顺序 MUST 为 `controller`、`parameters`；MUST NOT 输出 `spec` 父键、`status` 或其他字段。

`controller` MUST 必填；缺失、为空或仅由空白组成时 MUST 中断并报错。`controller` MUST 按字符串输出，MUST NOT 校验 `<domain>/<path>` 形式或 250 字符上限。

`parameters` MUST 可选；缺失或为 `null` 时 MUST NOT 输出 `parameters` 字段。显式空字符串、仅由空白组成或空对象 MUST 中断并报错。

`parameters` MUST 接受对象或字符串，其他类型 MUST 中断并报错。对象形态与字符串形态归一化后的对象 MUST 按同一 `IngressClassParametersReference` 规则渲染。

#### Scenario: 省略 parameters

- **WHEN** 只提供合法 `controller`
- **THEN** 输出只包含 `controller`，不包含 `parameters`

#### Scenario: parameters 对象形态

- **WHEN** `parameters` 为包含 `name` 与 `kind` 的对象
- **THEN** 输出 `parameters` 对象按 `IngressClassParametersReference` 规则渲染，且与等价字符串形态输出一致

#### Scenario: parameters 字符串形态

- **WHEN** `parameters` 为合法抽象字符串
- **THEN** 输出 `parameters` 对象按归一化结果渲染

#### Scenario: parameters 空值

- **WHEN** `parameters` 为空字符串、仅空白字符串或空对象
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: parameters 类型非法

- **WHEN** `parameters` 为数字、布尔或数组
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: controller 缺失

- **WHEN** `controller` 缺失、为空或仅由空白组成
- **THEN** 渲染 MUST 以明确错误中止

### Requirement: parameters 抽象字符串归一化

`parameters` 字符串 MUST 采用 `<name> <kind> [apiGroup] [scope] [namespace]` 的位置格式。分隔符 MUST 为逗号或空白字符，二者等价且可混用。

归一化 MUST 按位置消歧：第 3 段大小写不敏感等于 `cluster` 或 `namespace` 时 MUST 作为 `scope`，第 4 段 MUST 作为 `namespace`，此时 MUST NOT 存在第 5 段；否则第 3 段 MUST 作为 `apiGroup`，第 4 段 MUST 作为 `scope`，第 5 段 MUST 作为 `namespace`。

段数 MUST 为 2 至 5；少于 2 段或多于 5 段 MUST 中断并报错。

未出现的可选段 MUST 视为空字符串并在归一化对象中省略对应键。归一化结果 MUST 按 `IngressClassParametersReference` 的字段规则继续校验。

#### Scenario: 仅 name 与 kind

- **WHEN** `parameters` 为 `myparams MyKind`
- **THEN** 归一化结果 MUST 只包含 `name: myparams` 与 `kind: MyKind`

#### Scenario: 第 3 段为 scope

- **WHEN** `parameters` 为 `myparams MyKind Cluster`
- **THEN** 归一化结果 MUST 包含 `name`、`kind` 与 `scope: Cluster`，且不包含 `apiGroup` 与 `namespace`

#### Scenario: 第 3 段为 scope 并带 namespace

- **WHEN** `parameters` 为 `myparams MyKind namespace default`
- **THEN** 归一化结果 MUST 包含 `scope: Namespace` 与 `namespace: default`，且不包含 `apiGroup`

#### Scenario: 第 3 段为 apiGroup

- **WHEN** `parameters` 为 `myparams MyKind example.com Cluster`
- **THEN** 归一化结果 MUST 包含 `apiGroup: example.com` 与 `scope: Cluster`，且不包含 `namespace`

#### Scenario: 完整五段

- **WHEN** `parameters` 为 `myparams MyKind example.com Namespace default`
- **THEN** 归一化结果 MUST 依次包含 `name`、`kind`、`apiGroup`、`scope: Namespace` 与 `namespace: default`

#### Scenario: 混合分隔符

- **WHEN** `parameters` 使用逗号、空格或两者混用分隔各段
- **THEN** 归一化结果 MUST 与使用单一空格分隔的等价输入一致

#### Scenario: 段数非法

- **WHEN** `parameters` 只有 1 段或超过 5 段
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: 第 3 段为 scope 且存在第 5 段

- **WHEN** `parameters` 为 `myparams MyKind Cluster default extra`
- **THEN** 渲染 MUST 以明确错误中止

### Requirement: 渲染 IngressClassParametersReference

系统 MUST 通过 `definitions.ingressClassParametersReference` 渲染 `IngressClassParametersReference` 字段片段，输入 MUST 为对象。输出字段顺序 MUST 为 `apiGroup`、`kind`、`name`、`namespace`、`scope`。

`name` 与 `kind` MUST 必填；缺失、为空或仅由空白组成时 MUST 中断并报错。

`apiGroup` MUST 可选；缺失或为 `null` 时 MUST NOT 输出，MUST NOT 校验 API 组格式或注册状态。

`scope` MUST 可选；取值 MUST 大小写不敏感地接受 `cluster` 或 `namespace`，输出 MUST 规范化为 `Cluster` 或 `Namespace`；缺失或为 `null` 时 MUST NOT 输出 `scope`；其他取值 MUST 中断并报错。

`namespace` MUST 遵循互斥规则：`scope` 为 `Namespace` 时 `namespace` MUST 必填；`scope` 为 `Cluster` 或未提供 `scope` 时 `namespace` MUST NOT 设置。违反时 MUST 中断并报错。

`apiGroup`、`namespace`、`scope` 显式为空字符串或仅由空白组成时 MUST 中断并报错；缺失或为 `null` MUST 视为未设置。

上述五个字段的取值不是字符串标量时 MUST 中断并报错。输入中五个字段以外的键 MUST 静默忽略且 MUST NOT 输出。

#### Scenario: 完整字段

- **WHEN** 输入包含 `apiGroup`、`kind`、`name`、`namespace` 与 `scope: Namespace`
- **THEN** 输出 MUST 按 `apiGroup`、`kind`、`name`、`namespace`、`scope` 顺序包含全部五个字段

#### Scenario: 可选字段省略

- **WHEN** 输入只有 `kind` 与 `name`
- **THEN** 输出 MUST 只包含 `kind` 与 `name`，且不包含 `apiGroup`、`namespace`、`scope`

#### Scenario: scope 缺省时提供 namespace

- **WHEN** 输入包含 `namespace` 且未提供 `scope`
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: scope 为 Cluster 时提供 namespace

- **WHEN** `scope` 为 `Cluster` 或 `cluster`，且输入包含 `namespace`
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: scope 为 Namespace 缺少 namespace

- **WHEN** `scope` 为 `Namespace` 或 `namespace`，且输入缺少 `namespace`
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: scope 大小写规范化

- **WHEN** `scope` 为 `cluster` 或 `namespace`
- **THEN** 输出 MUST 分别为 `Cluster` 或 `Namespace`

#### Scenario: scope 取值非法

- **WHEN** `scope` 为 `Cluster` 或 `Namespace` 以外的取值
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: 必填字段缺失

- **WHEN** `kind` 或 `name` 缺失、为空或仅由空白组成
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: 显式空字符串

- **WHEN** `apiGroup`、`namespace` 或 `scope` 显式为空字符串或仅由空白组成
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: 非字符串标量

- **WHEN** 任一字段为整数、布尔、对象或数组
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: 未知键忽略

- **WHEN** 输入包含五个字段以外的键
- **THEN** 输出 MUST NOT 包含该键

## MODIFIED Requirements

### Requirement: definitions.objectMeta 对 IngressClass 的 namespace 处理

系统 MUST 在 `definitions.objectMeta` 的有效资源身份为 `IngressClass` 时省略 `namespace` 字段，名称 MUST 沿用既有默认名称校验行为。其他资源身份的 namespace 与名称行为 MUST 保持不变。

#### Scenario: IngressClass 身份

- **WHEN** 有效资源身份为 `IngressClass`，且输入包含 `namespace`
- **THEN** `definitions.objectMeta` 输出 MUST NOT 包含 `namespace`

#### Scenario: 其他资源身份

- **WHEN** 有效资源身份为其他资源且输入包含合法 `namespace`
- **THEN** `definitions.objectMeta` MUST 按既有行为输出 `namespace`

## 非目标

- 不新增或修改其他 Networking 资源模板。
- 不输出 `status`。
- 不校验 `controller` 的 `<domain>/<path>` 形式或 250 字符上限。
- 不修改用户文档。
