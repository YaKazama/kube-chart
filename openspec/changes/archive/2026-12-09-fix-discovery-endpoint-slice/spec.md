---
updated_at: "2026-12-09T14:20:29Z"
---

# discovery.endpointSlice 数组渲染规格

## MODIFIED Requirements

### Requirement: endpoints

`discovery.endpointSlice` MUST 始终输出 `endpoints` 字段。`endpoints` MUST 接受 array 输入；缺失或为空时 MUST 按空数组处理，不得因空输入中断。

`endpoints` MUST 保留逐元素处理：每个元素 MUST 为 map，并作为 `definitions.endpoint` 的上下文；`definitions.endpoint` 返回的 YAML map 作为端点元素，返回空内容的元素 MUST 丢弃，重复的完整对象 MUST 去重。去重、去空后的元素数量 MUST 不超过 1000；超过时 MUST 中断渲染。`endpoints` 不是 array 或元素不是 map 时 MUST 中断渲染。

为空时 MUST 通过 `base.field` + `base.slice` 输出 `endpoints:` 后换行缩进的 `[]`。

#### Scenario: 缺失或空数组

- **WHEN** `endpoints` 缺失或为空 array
- **THEN** 输出包含 `endpoints:` 后换行缩进的 `[]`，且不中断

#### Scenario: 逐元素处理与去重去空

- **WHEN** `endpoints` 包含 map 元素、重复 map 或子模板返回空内容
- **THEN** map 元素经 `definitions.endpoint` 渲染，重复对象去重，空结果不输出

#### Scenario: 数量上限

- **WHEN** 去重、去空后的 `endpoints` 数量为 1001
- **THEN** 渲染中断

#### Scenario: 非法输入

- **WHEN** `endpoints` 不是 array 或存在非 map 元素
- **THEN** 渲染中断

### Requirement: ports

`discovery.endpointSlice` MUST 接受 `ports` 的 array 输入；缺失或为空时 MUST 按空数组处理，不得因空输入中断。

`ports` MUST 保留 map/string 元素处理、去重、去空和 100 个元素上限；去重、去空后为空时 MUST 不输出 `ports` 字段。`ports` 不是 array、string 端口格式非法或元素不是 map/string 时 MUST 中断渲染。

#### Scenario: 缺失或空数组

- **WHEN** `ports` 缺失或为空 array
- **THEN** 输出不包含 `ports` 字段，且不中断

#### Scenario: map/string 与去重去空

- **WHEN** `ports` 包含 map、string、重复对象或空结果
- **THEN** 有效对象按既有规则归一化、去重、去空后输出

#### Scenario: 数量上限

- **WHEN** 去重、去空后的 `ports` 数量为 101
- **THEN** 渲染中断

#### Scenario: 非法输入

- **WHEN** `ports` 不是 array、string 端口不匹配 `<port>[/protocol][#name][@appProtocol]`，或元素不是 map/string
- **THEN** 渲染中断

## 非目标

- 不修改 `base.*`、`definitions.*` 或 `old.*` 公共模板。
