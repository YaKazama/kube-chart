---
updated_at: "2026-12-07T13:19:05Z"
---

# definitions.taint 规格

## Purpose

为 Kubernetes 共享结构层提供单个 Taint 的字段片段渲染能力，并扩展既有时间校验能力以接受 RFC3339 时间戳。

## ADDED Requirements

### Requirement: 单个 Taint 字段片段渲染

系统 MUST 将单个 Taint 原生 map 渲染为仅包含 `effect`、`key`、`timeAdded`、`value` 的 YAML 字段片段，按 `effect`、`key`、`timeAdded`、`value` 顺序输出，且不输出 `taints` 父键、`apiVersion`、`kind` 或其他未声明字段。`effect`、`key`、`value` MUST 为字符串，去除首尾空白后以双引号标量输出；非字符串输入 MUST 中断渲染。

#### Scenario: 完整输入

- **WHEN** 输入包含合法的 `effect`、`key`、`timeAdded` 与 `value`
- **THEN** 输出按 `effect`、`key`、`timeAdded`、`value` 顺序排列的四个字段

#### Scenario: 最小输入

- **WHEN** 仅提供 `effect` 与 `key`
- **THEN** 只输出 `effect` 与 `key`

#### Scenario: 可选字段为空

- **WHEN** `value` 或 `timeAdded` 缺失、为 null、为空字符串或仅含空白
- **THEN** 对应字段省略，其他字段正常输出

#### Scenario: 未声明字段

- **WHEN** 输入包含 `effect`、`key`、`timeAdded`、`value` 以外的字段
- **THEN** 这些字段静默忽略，不进入输出

### Requirement: 必填字段与 effect 枚举

系统 MUST 要求每个 Taint 的 `effect` 与 `key` 在去除首尾空白后非空；`effect` MUST 按大小写不敏感方式归一化为官方拼写；`key` 不执行额外格式校验。`effect` 非法或任一必填字段缺失、为空、仅含空白或不是字符串时 MUST 中断渲染。

#### Scenario: 必填字段缺失或为空

- **WHEN** 输入为空 map，或 `effect`、`key` 缺失、为 null、为空字符串或仅含空白
- **THEN** 渲染中断并指出缺失或为空的字段

#### Scenario: effect 大小写归一化

- **WHEN** `effect` 为 `noschedule`、`PREFERNoSchedule` 等大小写变体
- **THEN** 输出对应的官方拼写 `NoSchedule`、`PreferNoSchedule`

#### Scenario: 非法 effect

- **WHEN** `effect` 去除首尾空白后不是 `NoExecute`、`NoSchedule`、`PreferNoSchedule` 之一（大小写不敏感）
- **THEN** 渲染中断并报告允许的官方值

#### Scenario: taints 数组缺省

- **WHEN** `core.nodeSpec` 未提供 `taints`
- **THEN** 不调用本能力，`core.nodeSpec` 正常渲染

### Requirement: timeAdded 时间处理

系统 MUST 在 `timeAdded` 提供时委托既有时间校验能力处理并输出其返回值；RFC3339 时间戳 MUST 去除首尾空白后原样输出。`timeAdded` 缺失、为 null、为空字符串或仅含空白时 MUST 省略；校验失败 MUST 中断渲染。

#### Scenario: RFC3339 时间戳

- **WHEN** `timeAdded` 为 `2026-12-07T18:57:08Z` 或带小数秒、`±hh:mm` 偏移的 RFC3339 时间戳
- **THEN** 以双引号标量原样输出去除首尾空白后的时间戳

#### Scenario: 既有时间形态

- **WHEN** `timeAdded` 为整数秒或 Go duration 字面量
- **THEN** 按既有时间校验能力的结果输出

#### Scenario: 非法 timeAdded

- **WHEN** `timeAdded` 不匹配任何可接受的时间形态
- **THEN** 渲染中断并报告时间格式错误

### Requirement: base.time 的 RFC3339 支持

系统 MUST 扩展 `base.time` 的时间匹配规则，使其在既有整数秒与 Go duration 之外接受 RFC3339 时间戳与 `μs` 微秒符号并原样返回；整数秒与整数文本 MUST 按秒数转换为 Go duration；非整数数字 MUST 中断渲染；既有 `µs`、Go duration 与 RFC3339 的透传结果及其他失败边界 MUST 保持不变。

#### Scenario: RFC3339 通过

- **WHEN** 输入 `2026-12-07T18:57:08Z` 或 `2026-12-07T18:57:08.123+08:00`
- **THEN** 原样返回输入字符串

#### Scenario: Go duration 与整数秒

- **WHEN** 输入 `1h30m` 或整数秒 `300`
- **THEN** 分别返回 `1h30m` 与 `5m0s`

#### Scenario: 非整数数字

- **WHEN** 输入数字 `1.5`
- **THEN** 渲染中断并报告必须为整数秒

#### Scenario: Go duration 微秒符号

- **WHEN** 输入 `1µs` 或 `1μs`
- **THEN** 原样返回输入字符串

#### Scenario: 非法时间

- **WHEN** 输入 `nope`
- **THEN** 渲染中断并报告不匹配时间格式及当前匹配规则

## 非目标

- 不新增 `definitions.taint` 与 `base.time` 变更之外的定义模板或基础能力。
- 不校验 Taint `key` 与 `value` 的 Kubernetes qualified-name 或标签值语法。
- 不改变整数秒的判定规则，仍由既有整数正则识别。
- 不修改 `core.nodeSpec` 的 `taints` 数组可选性、空结果丢弃与去重逻辑。
- 不执行完整日历合法性校验（如 2 月 30 日），仅校验日期时间各段的数值范围。
