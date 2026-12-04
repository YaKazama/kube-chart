---
updated_at: "2026-12-04T16:37:31Z"
---

# definitions.podFailurePolicyOnPodConditionsPattern 规格

## Purpose

新增共享结构能力 `definitions.podFailurePolicyOnPodConditionsPattern`，把单个 `PodFailurePolicyOnPodConditionsPattern` 原生 map 渲染为 `batch/v1` 的字段片段：`status` 可选且大小写敏感地限定为 `True`、`False`、`Unknown`，`type` 必填并按 `[前缀/]名称` 语法校验。

## ADDED Requirements

### Requirement: `definitions.podFailurePolicyOnPodConditionsPattern` 字段渲染

系统 MUST 按官方字段顺序渲染实际生效的字段：`status`、`type`。

- 上下文 MUST 为原生 map；本能力 MUST NOT 解析字符串简写。
- `status` 未提供时 MUST NOT 出现在输出中；`type` 为必填字段，输出 MUST 恒含 `type`。
- 输出 MUST NOT 包含 `onPodConditions`、`rules` 等父级键，也 MUST NOT 包含 `apiVersion` 或 `kind`。
- 除 `status`、`type` 及其同级别名以外的输入键 MUST 被静默忽略，且 MUST NOT 导致中断。

#### Scenario: 完整输出顺序

- **WHEN** `status` 与 `type` 均有效
- **THEN** 输出顺序为 `status`、`type`

#### Scenario: 省略 status

- **WHEN** 上下文不含 `status`
- **THEN** 渲染成功，输出从 `type` 开始

#### Scenario: 无关键被忽略

- **WHEN** 上下文额外包含 `foo`
- **THEN** 渲染不中断，输出不含 `foo`

#### Scenario: 不输出父级键

- **WHEN** 任一有效输入渲染成功
- **THEN** 输出不含 `onPodConditions`、`rules`、`apiVersion` 或 `kind`

### Requirement: `status` 可选枚举渲染

系统 MUST 在 `status` 生效时以带引号的字符串标量渲染。

- `status` 键缺失时 MUST NOT 输出该字段，且 MUST NOT 失败。
- `status` 键存在但值为 `null`、空字符串或只含空白时 MUST 中断渲染并指出 `status`。
- 取值 MUST 严格区分大小写，仅接受 `True`、`False`、`Unknown`；输入 MUST NOT 被大小写不敏感归一化。
- 大小写不符或取值不在集合内时 MUST 中断渲染，且失败消息 MUST 给出这三个合法值。
- 本能力 MUST NOT 为 `status` 填充默认值。

#### Scenario: 官方拼写渲染

- **WHEN** `status` 为 `True`、`False` 或 `Unknown`
- **THEN** 渲染成功，输出为带相同拼写的带引号字符串

#### Scenario: 大小写不符

- **WHEN** `status` 为字符串 `"true"`、`"TRUE"`、`"false"` 或 `"unknown"`
- **THEN** 渲染中断，失败消息给出 `True`、`False`、`Unknown`

#### Scenario: status 键存在但为 null

- **WHEN** `status` 键存在且值为 `null`
- **THEN** 渲染中断并指出 `status`

#### Scenario: status 键存在但为空或空白

- **WHEN** `status` 键存在且值为 `""` 或 `"   "`
- **THEN** 渲染中断并指出 `status`

#### Scenario: status 不在枚举内

- **WHEN** `status` 为字符串 `"Maybe"`
- **THEN** 渲染中断，失败消息给出 `True`、`False`、`Unknown`

### Requirement: `type` 必填与语法校验

系统 MUST 把 `type` 作为必填字段渲染，且 MUST 在渲染前完成语法校验。

- `type` 缺失、为 `null`、为空字符串或只含空白时 MUST 中断渲染并指出 `type`。
- 取值 MUST 按 YAML 标量语义解码，并 MUST 去除首尾空白后再校验。
- 语法 MUST 为可选前缀加名称的 `[前缀/]名称` 形式，且 MUST NOT 允许超过一个 `/`。
- 名称段 MUST 为 1 至 63 个字符，首尾 MUST 为字母或数字，中间 MUST 只包含字母、数字、`-`、`_`、`.`。
- 前缀段存在时 MUST 为合法 DNS 子域名：每段 MUST 为 1 至 63 个字符且只包含小写字母、数字、`-`，段间以 `.` 分隔，总长 MUST NOT 超过 253 个字符。
- 语法不满足时 MUST 中断渲染并指出 `type`。
- 本能力 MUST NOT 校验 `type` 是否为已知 Pod condition 类型，也 MUST NOT 做大小写转换。
- 输出 MUST 为带引号的字符串标量，并 MUST 保持去除首尾空白后的原始拼写。

#### Scenario: 合法名称

- **WHEN** `type` 为 `Ready` 或 `DisruptionTarget`
- **THEN** 渲染成功，输出带引号的相同拼写

#### Scenario: 合法前缀与名称

- **WHEN** `type` 为 `example.com/Ready`
- **THEN** 渲染成功，输出为带引号的 `example.com/Ready`

#### Scenario: type 缺失

- **WHEN** 上下文不含 `type` 或其值为 `null`
- **THEN** 渲染中断并指出 `type`

#### Scenario: type 为空或空白

- **WHEN** `type` 为 `""` 或 `"   "`
- **THEN** 渲染中断并指出 `type`

#### Scenario: 名称段非法

- **WHEN** `type` 为 `-bad`、`bad-`、`bad name`、`a/b/c` 或名称段超过 63 个字符
- **THEN** 渲染中断并指出 `type`

#### Scenario: 前缀段非法

- **WHEN** `type` 为 `Example.COM/Ready`、`-bad/Ready` 或前缀总长超过 253 个字符
- **THEN** 渲染中断并指出 `type`

#### Scenario: 未知但语法合法的类型

- **WHEN** `type` 为语法合法的 `CustomCondition`
- **THEN** 渲染成功，不因不是已知条件类型而中断

### Requirement: 输出范围与失败消息归属

系统 MUST 只输出 `status`、`type` 两个官方字段。

- 本能力主动产生的失败消息 MUST 使用 `[definitions.podFailurePolicyOnPodConditionsPattern]` 前缀并携带字段路径，覆盖 `status` 键存在但为空或只含空白、`type` 去除空白后为空两种情况。
- `type` 缺失或为 `null` 时，失败消息 MUST 保留必填取值能力的自身前缀。
- 委托公共模板产生的失败 MUST 保留其自身前缀，且 MUST NOT 被包装或改写。
- `type` 的语法校验 MUST 委托既有标签键校验能力，其失败消息 MUST 携带本模板名与字段路径 `type`。
- `status` 的枚举终检 MUST 委托既有字段渲染能力的允许值列表，其失败消息 MUST 给出合法值范围。

#### Scenario: 本层失败使用自身前缀

- **WHEN** `status` 键存在但为空，或 `type` 为只含空白的字符串
- **THEN** 失败消息以 `[definitions.podFailurePolicyOnPodConditionsPattern]` 开头

#### Scenario: 必填取值失败保留公共前缀

- **WHEN** `type` 缺失或为 `null`
- **THEN** 失败消息保留必填取值能力的前缀并指出 `type`

#### Scenario: 语法校验失败携带本模板归属

- **WHEN** `type` 语法非法
- **THEN** 失败消息以 `[definitions.podFailurePolicyOnPodConditionsPattern] type:` 开头

#### Scenario: 终检失败给出合法范围

- **WHEN** `status` 为字符串 `"true"`
- **THEN** 失败消息包含 `True`、`False`、`Unknown`

## 非目标

- 不注入 `status` 的 `True` 缺省值，该缺省由 Kubernetes API server 负责。
- 不校验 `type` 是否为已知 Pod condition 类型，也不校验 Pod 实际状态。
- 不实现或改动 `definitions.podFailurePolicyRule` 与 `definitions.podFailurePolicy`。
- 不改变既有标签键校验能力与字段渲染能力的行为。
