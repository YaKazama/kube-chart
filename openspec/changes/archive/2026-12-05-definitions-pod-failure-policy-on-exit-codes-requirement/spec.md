---
updated_at: "2026-12-04T15:56:30Z"
---

# definitions.podFailurePolicyOnExitCodesRequirement 规格

## Purpose

新增共享结构能力 `definitions.podFailurePolicyOnExitCodesRequirement`，把单个 `PodFailurePolicyOnExitCodesRequirement` 原生 map 渲染为 `batch/v1` 的字段片段：`containerName` 可选并按容器名规则校验，`operator` 必填并归一化为官方枚举，`values` 必填、元素为正整数且严格递增。

## ADDED Requirements

### Requirement: `definitions.podFailurePolicyOnExitCodesRequirement` 字段渲染

系统 MUST 按官方字段顺序渲染实际生效的字段：`containerName`、`operator`、`values`。

- 上下文 MUST 为原生 map；本能力 MUST NOT 解析字符串简写。
- 未提供的可选字段 MUST NOT 出现在输出中。
- 输出 MUST NOT 包含 `onExitCodes`、`rules` 等父级键，也 MUST NOT 包含 `status`、`apiVersion` 或 `kind`。
- 除 `containerName`、`operator`、`values` 及其同级别名以外的输入键 MUST 被静默忽略，且 MUST NOT 导致中断。

#### Scenario: 完整输出顺序

- **WHEN** `containerName`、`operator`、`values` 均有效
- **THEN** 输出顺序为 `containerName`、`operator`、`values`

#### Scenario: 省略 containerName

- **WHEN** 上下文不含 `containerName`
- **THEN** 渲染成功，输出从 `operator` 开始

#### Scenario: 无关键被忽略

- **WHEN** 上下文额外包含 `foo`
- **THEN** 渲染不中断，输出不含 `foo`

#### Scenario: 不输出父级键

- **WHEN** 任一有效输入渲染成功
- **THEN** 输出不含 `onExitCodes`、`rules`、`status`、`apiVersion` 或 `kind`

### Requirement: `containerName` 渲染

系统 MUST 在 `containerName` 非空时以带引号标量渲染。

- `containerName` 缺失、为 `null`、为空字符串或只含空白时 MUST NOT 输出该字段，且 MUST NOT 失败。
- `containerName` 非空时 MUST 满足 RFC 1123 label 语法，且长度 MUST NOT 超过 63 字符；不满足时 MUST 中断渲染。
- 不校验 `containerName` 是否真实存在于所属 Pod 模板。

#### Scenario: 合法容器名

- **WHEN** `containerName` 为 `worker-1`
- **THEN** 渲染成功，输出 `containerName` 为带引号的 `worker-1`

#### Scenario: 容器名含大写

- **WHEN** `containerName` 为 `Worker`
- **THEN** 渲染中断

#### Scenario: 容器名超过 63 字符

- **WHEN** `containerName` 为 64 个合法字符
- **THEN** 渲染中断

#### Scenario: 容器名为空白

- **WHEN** `containerName` 为 `"   "`
- **THEN** 渲染成功，输出不含 `containerName`

### Requirement: `operator` 枚举渲染

系统 MUST 把 `operator` 作为必填字段渲染。

- `operator` 缺失、为 `null`、为空字符串或只含空白时 MUST 中断渲染。
- 取值 MUST 按大小写不敏感方式归一化为官方拼写 `In`、`NotIn`。
- 归一化未命中时 MUST 中断渲染，并 MUST 给出这两个合法值。
- 输出 MUST 为带引号的字符串标量。

#### Scenario: 官方拼写直接渲染

- **WHEN** `operator` 为 `NotIn`
- **THEN** 渲染成功，输出 `operator` 为带引号的 `NotIn`

#### Scenario: 大小写不敏感归一化

- **WHEN** `operator` 为 `in` 或 `NOTIN`
- **THEN** 渲染成功，输出分别为 `In` 与 `NotIn`

#### Scenario: operator 缺失

- **WHEN** 上下文不含 `operator` 或其值为 `null`
- **THEN** 渲染中断并指出 `operator`

#### Scenario: operator 不在枚举内

- **WHEN** `operator` 为 `Equals`
- **THEN** 渲染中断，失败消息给出 `In`、`NotIn`

### Requirement: `values` 元素类型与归一化

系统 MUST 把 `values` 作为必填的正整数数组渲染，并 MUST 输出为 integer 列表。

- `values` 缺失、为 `null` 或为空数组时 MUST 中断渲染。
- `values` 不是数组类型时 MUST 中断渲染。
- 每个元素 MUST 为 `int`、`int64`、无小数 `float64` 或纯十进制整数字符串；其他类型、小数、负数、带符号写法与空字符串 MUST 中断渲染。
- 元素 MUST 归一化为十进制整数输出，显式前导零 MUST 被去除。
- 元素个数 MUST 为 1 至 255；超过 255 时 MUST 中断渲染。

#### Scenario: 整数与整数字符串混用

- **WHEN** `values` 为 `[1, "137", 255]`
- **THEN** 渲染成功，输出三项整数

#### Scenario: 前导零归一化

- **WHEN** `values` 为 `["0137"]`
- **THEN** 渲染成功，输出 `137`

#### Scenario: values 为空数组

- **WHEN** `values` 为 `[]`
- **THEN** 渲染中断并指出 `values`

#### Scenario: values 含小数

- **WHEN** `values` 含 `1.5` 或 `"1.5"`
- **THEN** 渲染中断

#### Scenario: values 含负数或带符号写法

- **WHEN** `values` 含 `-1`、`"-1"` 或 `"+3"`
- **THEN** 渲染中断

#### Scenario: 超过 255 个元素

- **WHEN** `values` 提供 256 个元素
- **THEN** 渲染中断

#### Scenario: values 不是数组类型

- **WHEN** `values` 为字符串或 map
- **THEN** 渲染中断

#### Scenario: values 为空字符串

- **WHEN** `values` 为空字符串
- **THEN** 渲染中断

### Requirement: `values` 零值约束依赖 operator

系统 MUST 在 `operator` 归一化为 `In` 时拒绝 `values` 中的 `0`，并在 `operator` 为 `NotIn` 时允许 `0`。

- `In` 下 `values` 含 `0` 时 MUST 中断渲染。
- `NotIn` 下 `values` 含 `0` 时 MUST 渲染成功并输出 `0`。
- 该判定 MUST 使用归一化后的 `operator`，不使用原始输入文本。

#### Scenario: In 含 0

- **WHEN** `operator` 为 `In` 且 `values` 含 `0`
- **THEN** 渲染中断

#### Scenario: In 大小写混写仍拒绝 0

- **WHEN** `operator` 为 `in` 且 `values` 含 `0`
- **THEN** 渲染中断

#### Scenario: NotIn 含 0

- **WHEN** `operator` 为 `NotIn` 且 `values` 为 `[0, 137]`
- **THEN** 渲染成功，输出的 `values` 含 `0`

### Requirement: `values` 严格递增

系统 MUST 要求 `values` 归一化后严格递增。

- 相邻元素 MUST 满足后者大于前者；出现相等或下降时 MUST 中断渲染。
- 该约束 MUST 同时覆盖「有序」与「不重复」。
- 判定 MUST 在元素归一化之后执行，因此 `[1, "1"]` MUST 被视为重复并中断。

#### Scenario: 严格递增

- **WHEN** `values` 为 `[1, 137, 255]`
- **THEN** 渲染成功，顺序与输入一致

#### Scenario: 相邻元素相等

- **WHEN** `values` 为 `[1, 1, 2]`
- **THEN** 渲染中断

#### Scenario: 归一化后重复

- **WHEN** `values` 为 `[1, "1"]`
- **THEN** 渲染中断

#### Scenario: 降序

- **WHEN** `values` 为 `[137, 1]`
- **THEN** 渲染中断

### Requirement: 输出范围与失败消息归属

系统 MUST 只输出 `containerName`、`operator`、`values` 三个官方字段。

- 本能力主动产生的失败消息 MUST 使用 `[definitions.podFailurePolicyOnExitCodesRequirement]` 前缀并携带字段路径。
- 委托公共模板产生的失败 MUST 保留其自身前缀。
- 字段取值、整数类型、数量区间与顺序校验 MUST 委托公共模板，其失败消息前缀由公共模板决定。

#### Scenario: 委托失败保留前缀

- **WHEN** `values` 元素由公共整数能力中断
- **THEN** 失败消息保留该公共模板的前缀

#### Scenario: 本层失败使用自身前缀

- **WHEN** `values` 不是数组类型
- **THEN** 失败消息以 `[definitions.podFailurePolicyOnExitCodesRequirement]` 开头

#### Scenario: 取值与数量校验保留公共前缀

- **WHEN** `operator` 缺失或 `values` 数量越界
- **THEN** 失败消息分别保留 `base.get` 与 `base.int.range` 的前缀

## 非目标

- 不校验 `containerName` 是否真实存在于所属 Pod 模板。
- 不校验退出码在容器运行时的业务含义。
- 不实现 `definitions.podFailurePolicyRule` 与 `definitions.podFailurePolicy` 的改动。
- 不改变 `values` 元素归一化以外的公共整数能力行为。
