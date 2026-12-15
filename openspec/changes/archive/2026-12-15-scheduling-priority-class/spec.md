---
updated_at: "2026-12-15T05:36:42Z"
---

# scheduling.priorityClass 规格

## Purpose

为 library Chart 增加渲染 Kubernetes `scheduling.k8s.io/v1` `PriorityClass` 顶层资源的能力；补充有符号整数归一化能力 `base.signedInt`；扩展 `definitions.objectMeta` 对 `PriorityClass` 的集群级 `namespace` 处理；并修正 values / Schema 规则中的 integer 字符串约定。

## ADDED Requirements

### Requirement: 渲染 scheduling.k8s.io/v1 PriorityClass

系统 MUST 通过 `scheduling.priorityClass` 渲染单个 `scheduling.k8s.io/v1` `PriorityClass`，模板上下文 MUST 可写 map 并透传当前上下文。输出 MUST 最先包含固定 `apiVersion: "scheduling.k8s.io/v1"` 与 `kind: "PriorityClass"`，其后按官方字段表顺序依次包含实际生效的 `description`、`globalDefault`、`metadata`、`preemptionPolicy`、`value`。系统 MUST NOT 输出 `status`、文档分隔符或其他资源；未定义输入键 MUST 静默忽略。

`metadata` MUST 以当前上下文委托 `definitions.objectMeta` 渲染；结果 MUST 可解析、非空且包含 `name`，否则 MUST 中断渲染；名称 MUST 沿用默认 `name` 模式，MUST NOT 新增 DNS subdomain 模式或 `system-` 前缀校验。`PriorityClass` 为 cluster-scoped，输入的 `namespace` MUST NOT 输出。

#### Scenario: 最小有效输入

- **WHEN** 上下文只提供合法 `name` 与 `value: 1000`
- **THEN** 输出依次包含 `apiVersion: "scheduling.k8s.io/v1"`、`kind: "PriorityClass"`、`metadata` 与 `value`，且不包含 `description`、`globalDefault`、`preemptionPolicy`、`status` 与 `---`

#### Scenario: 完整有效输入

- **WHEN** 上下文同时提供 `description`、`globalDefault`、`preemptionPolicy`、`value` 与 `metadata` 字段
- **THEN** 输出字段顺序为 `apiVersion`、`kind`、`description`、`globalDefault`、`metadata`、`preemptionPolicy`、`value`

#### Scenario: 输入包含 namespace

- **WHEN** 上下文包含 `namespace`
- **THEN** 输出的 `metadata` 不包含 `namespace`

#### Scenario: metadata 缺少名称

- **WHEN** `name` 与 `fullname` 均缺失、为空或名称不符合默认名称模式
- **THEN** 渲染以明确错误中断，不输出资源

#### Scenario: 未知键忽略

- **WHEN** 上下文包含未定义字段
- **THEN** 输出不包含该字段且渲染不中断

### Requirement: PriorityClass 可选字段渲染

系统 MUST 按 `description`、`globalDefault`、`preemptionPolicy` 的顺序处理可选字段。

`description` MUST 按 string 标量解码并去除首尾空白；缺失、`null`、空字符串或仅空白字符串时 MUST NOT 输出；非 string 标量 MUST 中断；非空时 MUST 以字符串标量输出。

`globalDefault` MUST 按 YAML 标量语义解码并交由布尔类型校验；缺失、`null` 或空字符串时 MUST NOT 输出；显式 `false` MUST 输出；无法归一化为布尔值时 MUST 中断。

`preemptionPolicy` MUST 大小写不敏感地归一化为 `Never` 或 `PreemptLowerPriority` 后按官方枚举校验输出；缺失、`null` 或空字符串时 MUST NOT 输出，MUST NOT 补写 API 默认值；其他取值 MUST 中断并给出合法范围。

#### Scenario: description 输出与省略

- **WHEN** `description` 为 `"  important workload  "`
- **THEN** 输出 `description` 为 `important workload`；当 `description` 缺失、为 `null`、为空字符串或仅空白时不输出

#### Scenario: globalDefault 显式 false

- **WHEN** `globalDefault` 为 `false` 或 `"false"`
- **THEN** 输出 `globalDefault: false`

#### Scenario: globalDefault 非法

- **WHEN** `globalDefault` 取值无法归一化为布尔值
- **THEN** 渲染中断

#### Scenario: preemptionPolicy 大小写归一化

- **WHEN** `preemptionPolicy` 为 `never` 或 `preemptlowerpriority`
- **THEN** 分别输出 `Never` 与 `PreemptLowerPriority`

#### Scenario: preemptionPolicy 非法

- **WHEN** `preemptionPolicy` 为既非 `Never` 也非 `PreemptLowerPriority` 的取值
- **THEN** 渲染中断并给出允许值

#### Scenario: 可选字段空值省略

- **WHEN** `description`、`globalDefault`、`preemptionPolicy` 均缺失或为 `null`
- **THEN** 输出不包含这三个字段

### Requirement: PriorityClass value 校验与渲染

系统 MUST 将 `value` 作为必填字段渲染。`value` 缺失、为 `null`、为空字符串或仅空白字符串时 MUST 中断渲染。`value` MUST 接受原生整数、无小数整数浮点与带正负号的纯数字字符串，并按 `base.signedInt` 归一化为整数；归一化后 MUST 位于 `[-2147483648, 1000000000]` 闭区间，越界、小数、非数字字符串与其他类型 MUST 中断；越界错误信息 MUST 给出允许范围。输出 MUST 为 integer。

#### Scenario: 合法边界

- **WHEN** `value` 依次取 `-2147483648`、`-1`、`0`、`1000`、`1000000000`
- **THEN** 每次渲染成功并输出对应 integer

#### Scenario: 带符号字符串

- **WHEN** `value` 为 `"-5"`、`"+3"`、`"0012"` 或 `"-007"`
- **THEN** 分别输出 `-5`、`3`、`12` 与 `-7`

#### Scenario: value 越界

- **WHEN** `value` 为 `-2147483649`、`1000000001`、`"-2147483649"` 或 `"1000000001"`
- **THEN** 渲染中断，错误信息包含允许范围

#### Scenario: value 非法形态

- **WHEN** `value` 为 `1.5`、`"1.5"`、`"abc"`、布尔值、数组或 map
- **THEN** 渲染中断

#### Scenario: value 缺失或显式空值

- **WHEN** `value` 缺失、为 `null`、为空字符串或仅空白字符串
- **THEN** 渲染中断

### Requirement: base.signedInt 有符号整数归一化

系统 MUST 提供命名模板 `base.signedInt`。它 MUST 接受 `int`、`int64`、无小数 `float64`，以及去除首尾空白后形如 `[+-]?[0-9]+` 的十进制整数字符串。字符串 MUST 折叠前导零并去除 `+`；负号仅在非零值时保留，`-0` 与 `+0` MUST 归一化为 `0`。取值范围 MUST 限定为 int64 闭区间 `[-9223372036854775808, 9223372036854775807]`。小数 `float64`、越界值、空字符串、仅空白字符串、非数字字符串、仅符号字符串与其他类型 MUST 以 `[base.signedInt]` 前缀中断渲染。返回值 MUST 为十进制整数文本。

#### Scenario: 带符号字符串归一化

- **WHEN** `base.signedInt` 依次接收 `"0012"`、`"+3"`、`"-007"`、`"-0"`、`"+0"`、`"  -42  "`
- **THEN** 分别返回 `"12"`、`"3"`、`"-7"`、`"0"`、`"0"` 与 `"-42"`

#### Scenario: 原生数值归一化

- **WHEN** `base.signedInt` 接收原生整数 `-5`、`5` 或无小数 `float64` `5.0`
- **THEN** 分别返回 `"-5"`、`"5"` 与 `"5"`

#### Scenario: int64 边界

- **WHEN** `base.signedInt` 接收 `-9223372036854775808`、`9223372036854775807`、`"-9223372036854775808"` 或 `"9223372036854775807"`
- **THEN** 渲染成功并返回对应十进制文本

#### Scenario: 越界与非法输入

- **WHEN** `base.signedInt` 接收 `9223372036854775808`、`-9223372036854775809`、`1.5`、`"1.5"`、`"abc"`、`""`、`"   "`、`"-"`、`"+"`、布尔值、数组或 map
- **THEN** 以 `[base.signedInt]` 前缀中断渲染

### Requirement: integer 字符串规则对齐

`openspec/rules/values-schema.md` MUST 将 integer 字段的字符串规则描述为无符号纯数字字符串，与 `base.int` 现状一致：字段接受整数与去除首尾空白后仅由十进制数字组成、可含前导零的字符串，字符串 MUST NOT 带正负号；带符号字符串 MUST 仅由使用 `base.signedInt` 的有符号字段接受。规则 MUST NOT 表述为所有 integer 字段默认接受正负号字符串。

#### Scenario: 规则与实现一致

- **WHEN** 阅读 `openspec/rules/values-schema.md` 的 integer 字段规则
- **THEN** 其描述与 `base.int` 仅接受无符号纯数字字符串的行为一致，并区分 `base.signedInt` 的带符号字符串能力

## MODIFIED Requirements

### Requirement: definitions.objectMeta 对 PriorityClass 的 namespace 处理

系统 MUST 在 `definitions.objectMeta` 的集群级资源 `namespace` 排除列表中新增 `PriorityClass`，并同步更新模板整体契约注释中的排除范围说明。有效资源身份为 `PriorityClass` 时，系统 MUST NOT 输出 `namespace`，名称 MUST 沿用既有默认名称校验行为。其他资源身份的 `namespace` 与名称行为 MUST 保持不变。

#### Scenario: PriorityClass 身份

- **WHEN** 有效资源身份为 `PriorityClass`，且输入包含 `namespace`
- **THEN** `definitions.objectMeta` 输出 MUST NOT 包含 `namespace`

#### Scenario: 其他资源身份

- **WHEN** 有效资源身份为其他资源且输入包含合法 `namespace`
- **THEN** `definitions.objectMeta` MUST 按既有行为输出 `namespace`

## 非目标

- 不处理 values / `values.schema.yaml` 的 Schema 内容。
- 不补齐 API 默认值，不输出 `status`。
- 不新增 `PriorityClass` 的 DNS subdomain 名称模式或 `system-` 前缀校验。
- 不修改 `base.int`、`base.int.positive` 与既有 integer 字段的行为。
- 不修改 `PriorityClass` 以外的资源模板。
