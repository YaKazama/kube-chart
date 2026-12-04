---
updated_at: "2026-12-04T14:59:01Z"
---

# definitions.podFailurePolicyRule 规格

## Purpose

新增共享结构能力 `definitions.podFailurePolicyRule`，把单个 `PodFailurePolicyRule` 原生 map 渲染为 `batch/v1` 的字段片段：`action` 必填并按官方枚举归一化，`onExitCodes` 与 `onPodConditions` 恰好生效一个，两者分别委托对应的同域子模板。

## ADDED Requirements

### Requirement: `action` 枚举渲染

系统 MUST 把 `action` 作为必填字段渲染。

- `action` 缺失、为 `null`、为空字符串或只含空白时 MUST 中断渲染。
- 取值 MUST 按大小写不敏感方式归一化为官方拼写 `Count`、`FailIndex`、`FailJob`、`Ignore`。
- 归一化未命中时 MUST 中断渲染，并 MUST 给出这四个合法值。
- 输出 MUST 为带引号的字符串标量。

#### Scenario: 官方拼写直接渲染

- **WHEN** `action` 为 `FailJob`
- **THEN** 渲染成功，输出 `action` 为带引号的 `FailJob`

#### Scenario: 大小写不敏感归一化

- **WHEN** `action` 为 `failindex` 或 `COUNT`
- **THEN** 渲染成功，输出分别为 `FailIndex` 与 `Count`

#### Scenario: action 缺失

- **WHEN** 上下文不含 `action` 或其值为 `null`
- **THEN** 渲染中断并指出 `action`

#### Scenario: action 不在枚举内

- **WHEN** `action` 为 `Abort`
- **THEN** 渲染中断，失败消息给出 `Count`、`FailIndex`、`FailJob`、`Ignore`

#### Scenario: action 为空白字符串

- **WHEN** `action` 为 `"   "`
- **THEN** 渲染中断并指出 `action`

### Requirement: `onExitCodes` 与 `onPodConditions` 互斥必填

系统 MUST 要求 `onExitCodes` 与 `onPodConditions` 恰好生效一个。

- 两个字段同时出现时 MUST 中断渲染，失败消息 MUST 列出实际出现的字段名。
- 两个字段都未出现时 MUST 中断渲染，失败消息 MUST 指明必须提供其中一个。
- 「出现」MUST 按键存在判定：规范键存在即计入互斥，`null`、显式空 object 与显式空 array 同样计入。
- 字段识别 MUST 遵循项目统一的多层字段解析与别名规则；同级非空 `<字段>Alias` 优先于规范键并提供取值，别名与规范键 MUST 共同参与互斥计数，输出键 MUST 仍为官方字段名。

#### Scenario: 只提供 onExitCodes

- **WHEN** 上下文只含 `onExitCodes`
- **THEN** 渲染成功，输出不含 `onPodConditions`

#### Scenario: 只提供 onPodConditions

- **WHEN** 上下文只含 `onPodConditions`
- **THEN** 渲染成功，输出不含 `onExitCodes`

#### Scenario: 两个字段并存

- **WHEN** 上下文同时含 `onExitCodes` 与 `onPodConditions`
- **THEN** 渲染中断，失败消息包含这两个字段名

#### Scenario: 两个字段都缺失

- **WHEN** 上下文既不含 `onExitCodes` 也不含 `onPodConditions`
- **THEN** 渲染中断，失败消息指明必须提供其中一个

#### Scenario: 值为 null 仍计入互斥

- **WHEN** `onExitCodes` 为 `null` 且同时提供 `onPodConditions`
- **THEN** 渲染中断，失败消息包含这两个字段名

#### Scenario: 别名参与互斥计数

- **WHEN** 提供非空的 `onExitCodesAlias` 且同时提供 `onPodConditions`
- **THEN** 渲染中断，失败消息包含这两个字段名

### Requirement: `onExitCodes` 渲染与委托

系统 MUST 把生效的 `onExitCodes` 渲染于同名键下。

- 值 MUST 为 object；不是 object 时 MUST 中断渲染并指出 `onExitCodes`。
- 值为 `null` 或空 object 时 MUST 中断渲染并指出 `onExitCodes`。
- 渲染 MUST 委托 `definitions.podFailurePolicyOnExitCodesRequirement`。
- 本能力 MUST NOT 校验该结构内部字段，其校验与失败消息 MUST 由子模板自身持有。

#### Scenario: 单个 onExitCodes

- **WHEN** `onExitCodes` 为 object
- **THEN** 渲染成功，输出以 `onExitCodes` 为顶层键

#### Scenario: onExitCodes 为空 object

- **WHEN** `onExitCodes` 为 `{}`
- **THEN** 渲染中断并指出 `onExitCodes`

#### Scenario: onExitCodes 为 null

- **WHEN** `onExitCodes` 为 `null`
- **THEN** 渲染中断并指出 `onExitCodes`

#### Scenario: onExitCodes 不是 object

- **WHEN** `onExitCodes` 为 string、number 或 array
- **THEN** 渲染中断并指出 `onExitCodes`

### Requirement: `onPodConditions` 渲染与数量边界

系统 MUST 把生效的 `onPodConditions` 渲染于同名键下并保持输入顺序。

- 值 MUST 为 array；不是 array 时 MUST 中断渲染并指出 `onPodConditions`。
- 元素数量 MUST 为 1 至 20；空 array 或超过 20 个元素时 MUST 中断渲染，失败消息 MUST 给出元素数量。
- 每个元素 MUST 为 object；不是 object 时 MUST 中断渲染并指出 `onPodConditions[<index>]`。
- 渲染 MUST 逐项委托 `definitions.podFailurePolicyOnPodConditionsPattern`。
- 本能力 MUST NOT 校验该结构内部字段，其校验与失败消息 MUST 由子模板自身持有。

#### Scenario: 单个元素

- **WHEN** `onPodConditions` 提供 1 个 object 元素
- **THEN** 渲染成功，输出 `onPodConditions` 含 1 项

#### Scenario: 多个元素保持顺序

- **WHEN** `onPodConditions` 提供 3 个 object 元素
- **THEN** 输出的 `onPodConditions` 顺序与输入一致

#### Scenario: 允许 20 个元素

- **WHEN** `onPodConditions` 提供 20 个 object 元素
- **THEN** 渲染成功，输出含 20 项

#### Scenario: 空 array

- **WHEN** `onPodConditions` 为 `[]`
- **THEN** 渲染中断，失败消息给出元素数量

#### Scenario: 超过 20 个元素

- **WHEN** `onPodConditions` 提供 21 个元素
- **THEN** 渲染中断，失败消息给出元素数量

#### Scenario: 元素不是 object

- **WHEN** `onPodConditions` 的任一元素为 string、number 或 array
- **THEN** 渲染中断并指出对应的 `onPodConditions[<index>]`

#### Scenario: 不是 array

- **WHEN** `onPodConditions` 为 string、number 或 object
- **THEN** 渲染中断并指出 `onPodConditions`

#### Scenario: onPodConditions 为 null

- **WHEN** `onPodConditions` 为 `null`
- **THEN** 渲染中断并指出 `onPodConditions`

### Requirement: 字段顺序与输出范围

系统 MUST 按官方字段顺序输出实际生效的字段：`action`、`onExitCodes`、`onPodConditions`。

- 上下文 MUST 为原生 map；本能力 MUST NOT 解析字符串简写。
- 未生效的互斥字段 MUST NOT 出现在输出中。
- 输出 MUST NOT 包含 `podFailurePolicy`、`rules` 等父级键，也 MUST NOT 包含 `status`、`apiVersion` 或 `kind`。
- 除 `action`、`onExitCodes`、`onPodConditions` 及其同级别名以外的输入键 MUST 被静默忽略，且 MUST NOT 导致中断。

#### Scenario: onExitCodes 形式的完整输出

- **WHEN** `action` 与 `onExitCodes` 均有效
- **THEN** 输出顺序为 `action` 在前、`onExitCodes` 在后

#### Scenario: 无关键被忽略

- **WHEN** 上下文额外包含 `foo`
- **THEN** 渲染不中断，输出不含 `foo`

#### Scenario: 上下文不是 map

- **WHEN** 上下文为 string、number 或 array
- **THEN** 渲染中断

#### Scenario: 不输出父级键

- **WHEN** 任一有效输入组合渲染成功
- **THEN** 输出不含 `podFailurePolicy`、`rules`、`status`、`apiVersion` 或 `kind`

### Requirement: 子模板委托边界

系统 MUST 只通过 `definitions.podFailurePolicyOnExitCodesRequirement` 与 `definitions.podFailurePolicyOnPodConditionsPattern` 渲染互斥字段内容。

- 两个子模板在当前 change 中 MUST NOT 实现，其可用性与内部字段校验由后续 change 提供。
- 本 change MUST NOT 新增这两个子模板的实现、占位定义或内联替代实现。
- 委托产生的失败 MUST 保留子模板自身的消息与归属，本能力 MUST NOT 包装或改写，MUST NOT 代为判定其返回值的内部结构或内容是否为空。

#### Scenario: 委托而非内联

- **WHEN** 互斥字段产生有效输入
- **THEN** 字段内容完全来自对应子模板，本能力不输出其内部字段

#### Scenario: 子模板结果不可解析

- **WHEN** 对应子模板返回无法解析的内容
- **THEN** 渲染中断并指出该互斥字段名

## 非目标

- 不实现 `definitions.podFailurePolicyOnExitCodesRequirement` 与 `definitions.podFailurePolicyOnPodConditionsPattern`。
- 不校验 `onExitCodes` 的 `operator`、`values`、`containerName`，也不校验 `onPodConditions` 元素的 `type`、`status`。
- 不校验 `rules` 的元素数量或元素类型，该边界由父模板 `definitions.podFailurePolicy` 负责。
- 不实现 `action` 与 `backoffLimitPerIndex` 等跨字段组合约束。
- 不改变父模板 `definitions.podFailurePolicy` 对合法输入的可观察行为：失败消息文案、前缀归属、输出结构与委托边界保持不变。
