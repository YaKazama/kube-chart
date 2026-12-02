---
updated_at: "2026-12-02T17:11:11Z"
---

# 以 YAML 标量解码替换 SYS.YAML_QUOTED 规格

## Purpose

为所有从 `base.get` YAML 文本取值的字段提供统一的标量解码能力，替换 `SYS.YAML_QUOTED` 单层正则剥离，并修正整数值浮点的科学计数法序列化。

## ADDED Requirements

### Requirement: YAML 标量解码

系统 MUST 把单个 YAML 标量文本解码为 string、bool、int、float64 或空值，并保留原生类型边界；map、list 与无法解析为单个标量的文本 MUST 中断渲染。

#### Scenario: 字符串与转义解码

- **WHEN** 输入为 `"a\nb"`、`'it''s'` 或 `|-` 块标量
- **THEN** 分别得到包含实际换行的文本、`it's` 与多行文本，不残留外层引号或标量指示符

#### Scenario: 原生标量识别

- **WHEN** 输入为 `1000000`、`1e+06`、`3.5`、`true`、`"true"` 或 `null`
- **THEN** 分别识别为整数 1000000、整数 1000000、浮点 3.5、布尔 true、字符串 `true` 与空值

#### Scenario: 非标量中断

- **WHEN** 输入为 map、list 或无法解析为单个标量的文本
- **THEN** 中断渲染，失败消息使用解码能力自身前缀

### Requirement: 类型化标量归一化

系统 MUST 在标量解码基础上提供 bool、int 与 IntOrString 归一化，供字段校验前使用。

- bool 归一化 MUST 接受原生 bool 或字符串 `true`/`false`；调用方可以要求大小写不敏感；空值 MUST 输出空字符串。
- int 归一化 MUST 接受原生整数或无小数 float64；带引号整数字符串是否接受 MUST 由字段策略指定；空值 MUST 输出空字符串。
- IntOrString 归一化 MUST 接受原生整数或无小数 float64，以及百分比字符串；空值 MUST 输出空字符串。

#### Scenario: bool 归一化

- **WHEN** 输入为 `true`、`"false"` 或大小写不敏感调用方的 `"True"`
- **THEN** 分别输出 `true`、`false`、`true`

#### Scenario: int 带引号策略

- **WHEN** 输入为 `"3"` 且字段策略为接受
- **THEN** 输出十进制整数文本 `3`
- **WHEN** 输入为 `"3"` 且字段策略为拒绝
- **THEN** 中断渲染

#### Scenario: IntOrString 归一化

- **WHEN** 输入为 `3`、`3.0` 或 `"30%"`
- **THEN** 分别输出 `3`、`3`、`30%`
- **WHEN** 输入为 `"abc"`
- **THEN** 中断渲染，失败消息由消费该字段的滚动更新模板产生

## MODIFIED Requirements

### Requirement: 字段 YAML 标量处理

所有从 `base.get` 取值并按标量使用的字段 MUST 按 YAML 标量语义解码后使用，MUST NOT 使用正则剥离外层引号；`base.env` MUST NOT 再提供 `SYS.YAML_QUOTED`。

#### Scenario: 整数字段带引号策略

- **WHEN** `apps.deploymentSpec` 的 `progressDeadlineSeconds`、`revisionHistoryLimit`，`core.podSpec` 的 `activeDeadlineSeconds`、`terminationGracePeriodSeconds`，`definitions.preferredSchedulingTerm` 的 `weight`，或 `definitions.podAffinity`/`definitions.podAntiAffinity` preferred 归一化的 `weight` 取值为 `"3"`
- **THEN** 中断渲染
- **WHEN** `apps.deploymentSpec` 的 `minReadySeconds` 取值为 `"0"` 或 `"3"`
- **THEN** 分别渲染为 `minReadySeconds: 0` 与 `minReadySeconds: 3`
- **WHEN** 其他既有整数字段取值为 `"3"`
- **THEN** 保持改造前的接受行为

#### Scenario: replicas 接受带引号整数

- **WHEN** `apps.deploymentSpec` 的 `replicas` 取值为原生 `0`、`"0"` 或 `"3"`
- **THEN** 分别渲染为 `replicas: 0`、`replicas: 0` 与 `replicas: 3`

#### Scenario: 布尔字段

- **WHEN** 布尔字段取值为原生 `true`/`false` 或字符串 `"true"`/`"false"`
- **THEN** 正常渲染；仅显式支持大小写不敏感的字段接受 `"True"`/`"False"`

#### Scenario: 字符串字段

- **WHEN** 字符串字段取值为 `"a\nb"`、`'it''s'` 或块标量
- **THEN** 输出解码后的字面值，并按字段既有规则去除首尾空白，不残留引号或指示符
- **WHEN** 字符串字段取值为原生 bool、数值或集合
- **THEN** 中断渲染

#### Scenario: nodePublishSecretRef 取值与类型

- **WHEN** `definitions.csiVolumeSource` 的 `nodePublishSecretRef` 通过直接键、同名 Alias 或 `.Values` 提供 string 或 map
- **THEN** string 按 YAML 标量语义解码为 name，map 原样透传
- **WHEN** `nodePublishSecretRef` 为 list、数字、布尔或其他类型
- **THEN** 以 `[definitions.csiVolumeSource]` 前缀中断渲染

#### Scenario: 字符串简写

- **WHEN** service reference 等正则捕获包含 `""` 或 `''` 占位
- **THEN** 按简写语法折叠为空，不按 YAML 标量解码
- **WHEN** valueFrom 等直接来自 `base.get` 的简写字符串包含引号或占位
- **THEN** 先按 YAML 标量语义解码，再按简写语法拆分

### Requirement: 数值序列化

系统 MUST 把整数值 float64 序列化为十进制整数文本；该规则 MUST 适用于 `base.get` 的标量输出，以及 map/slice 渲染链路中的嵌套数值。

#### Scenario: 取值侧

- **WHEN** 输入为 `1000000` 或 `2147483647`
- **THEN** 取值文本分别为 `1000000` 与 `2147483647`，不得出现 `1e+06` 或 `2.147483647e+09`

#### Scenario: 渲染侧

- **WHEN** 父级解析子模板输出后包含整数值 float64
- **THEN** 最终 YAML 以十进制整数渲染，不得出现科学计数法

## 非目标

- 不改变 `base.get` 的取值优先级、别名、合并语义与空值归并。
- 不改变 Kubernetes API 字段语义、默认值或枚举。
- 不新增用户可见字段。
