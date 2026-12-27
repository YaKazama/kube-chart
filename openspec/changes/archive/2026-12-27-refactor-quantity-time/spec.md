---
updated_at: "2026-12-27T15:35:33Z"
---

# 统一 Quantity 与 Time/Duration 校验规格

## ADDED Requirements

### Requirement: base.quantity 通用 Quantity 分派

系统 MUST 在 `base.quantity` 的分类分派中提供 `generic` 类别，并 MUST 移除 `definitions.quantity`；`definitions.metricTarget` 与 `definitions.hpaScalingRules` 的 Quantity 字段 MUST 经 `base.quantity` 的 `generic` 类别校验并保留原文本。

#### Scenario: generic 类别校验并保留文本

- **WHEN** 以 `list [value, "generic"]` 调用 `base.quantity`，value 为合法 Quantity 的 YAML 标量文本
- **THEN** 返回去除首尾空白后的原文本，不做 canonical form、单位换算或前导零折叠

#### Scenario: generic 类别拒绝非法输入

- **WHEN** value 不是 string，或 YAML 标量解码为 `invalid`/bool，或 trim 后为空，或不匹配 Quantity 语法
- **THEN** 以 `[base.quantity.generic]` 前缀中断渲染

#### Scenario: generic 类别拒绝非法分派参数

- **WHEN** 入参不是长度 2 的 list，或 category 不是字符串或不在 `cpu`、`memory`、`storage`、`extended`、`generic` 范围内
- **THEN** 以 `[base.quantity]` 前缀中断渲染

#### Scenario: 既有类别与比较能力保持不变

- **WHEN** 以 `cpu`、`memory`、`storage`、`extended` 类别调用 `base.quantity`，或调用 `base.quantity.ge`
- **THEN** 合法格式、归一化与失败边界保持既有规则

#### Scenario: definitions.quantity 已移除

- **WHEN** 渲染 MetricTarget 或 HPAScalingRules 的 Quantity 字段
- **THEN** 渲染结果与原有文本保留一致，且不再存在 `definitions.quantity` 能力

### Requirement: 通用 Quantity 语法

系统 MUST 按 Kubernetes 官方 Quantity 语法校验 `generic` 类别：`<quantity> ::= <signedNumber><suffix>`，`<number>` 支持 `<digits>`、`<digits>.<digits>`、`<digits>.`、`.<digits>`，`<suffix>` 支持 binarySI、decimalSI 或 decimalExponent；`<decimalExponent>` 为 `e` 或 `E` 后接有符号数。

#### Scenario: 接受官方语法允许的数值与后缀

- **WHEN** generic 输入为 `1`、`1.`、`.5`、`1.2345`、`+1`、`-1`、`01Gi`、`500m`、`1k`、`1E`、`1Ki`、`1e3`、`1E-3`、`1e3.5`
- **THEN** 校验通过并保留 trim 后原文本，超过 3 位小数不做舍入

#### Scenario: 拒绝不符合语法的文本

- **WHEN** generic 输入为 `.`、`1.2.3`、`1e`、`1e+`、`1e3Ki`、`1GiB`、`1gi`、`abc`、空字符串或仅空白字符串
- **THEN** 中断渲染

### Requirement: base.time 的整数秒、Duration 与 Time 校验

系统 MUST 保持 `base.time` 单入口：整数秒输入 MUST 在实际渲染时转换为 Go duration 字符串输出；Go duration 字符串 MUST 按 Go `time.ParseDuration` 语法校验并原样返回；RFC3339 时间戳 MUST 按 `metav1.Time` 语法校验并原样返回。

#### Scenario: 整数秒在渲染时转换

- **WHEN** 输入为 int、int64、整数 float64 或纯整数字符串（如 `300`、`90`、`1.0`、`0`、`-5`）
- **THEN** 返回 Go duration 字符串（如 `5m0s`、`1m30s`、`1s`、`0s`、`-5s`）

#### Scenario: 非整数数字中断

- **WHEN** 输入为非整数 float64（如 `1.5`）或带小数的数字字符串（如 `"1.5"`）
- **THEN** 中断渲染并保留 `[base.time]` 前缀

#### Scenario: Go duration 原样返回

- **WHEN** 输入为合法 Go duration 字符串，如 `1h30m`、`500ms`、`.5s`、`1.s`、`-1.5h`、`1µs`、`1μs`
- **THEN** 原样返回

#### Scenario: RFC3339 原样返回

- **WHEN** 输入为 RFC3339 时间戳，如 `2026-12-07T18:57:08Z`、`2026-12-07T18:57:08.123Z`、`2026-12-07T18:57:08+08:00`
- **THEN** 原样返回

#### Scenario: 非法时间输入中断

- **WHEN** 输入为 `invalid`、`1d`、`1h 30m`、`2026-13-01T00:00:00Z`、空字符串或其他类型
- **THEN** 以 `[base.time]` 前缀中断渲染

## 非目标

- 不拆分 `base.time` 为 Time 与 Duration 独立模板。
- 不改变 `base.quantity` 的 `cpu`、`memory`、`storage`、`extended` 类别与 `base.quantity.ge` 的合法格式、归一化和失败边界。
- 不改变 RFC3339 的日历合法性边界、canonical form 与单位换算语义。
- 不修订 openspec 通用分层规则，不扩展本次统一与正则校正之外的资源字段或模板输出语义。
