---
updated_at: "2026-12-19T17:02:04Z"
---

# Gateway API ReferenceGrantSpec 规格

## Purpose

为 Kubernetes Gateway API v1.7 `gateway.networking.k8s.io/v1` 的 `ReferenceGrantSpec` 提供 Helm library Chart 渲染能力，覆盖 `from` 与 `to` 字段的输入形态、归一化、校验与输出。

## ADDED Requirements

### Requirement: ReferenceGrantSpec 渲染与字段顺序

系统 MUST 提供命名模板 `gateway-api.policySecurity.referenceGrantSpec`，以 `include` 传入的 `.` 作为唯一上下文，从当前上下文读取 `from` 与 `to`，返回 `ReferenceGrantSpec` 的 YAML 字段片段；字段顺序 MUST 为 `from`、`to`，MUST NOT 输出文档分隔符或其他字段。

#### Scenario: 标准渲染

- **WHEN** 上下文提供合法的 `from` 与 `to`
- **THEN** 输出只包含 `from` 与 `to` 字段，且 `from` 位于 `to` 之前

#### Scenario: 未定义字段忽略

- **WHEN** 上下文提供 `from` 与 `to` 之外的字段
- **THEN** 输出不包含这些字段

### Requirement: from 与 to 输入形态与必填

系统 MUST 要求 `from` 与 `to` 必填，缺失或为 `null` 时中断渲染。`from` 与 `to` MUST 只接受原生 array；数组元素可为 object 或 string 且可混写。非 array 顶层输入（包括单个 object 或单个 string）或数组元素不是 object 或 string 时 MUST 中断渲染。

#### Scenario: 非数组顶层输入中断

- **WHEN** `from` 或 `to` 为单个 object 或单个 string
- **THEN** 渲染中断并报告对应字段

#### Scenario: object 与 string 混写

- **WHEN** `from` 或 `to` 为包含 object 与 string 元素的数组
- **THEN** 各元素分别按 object 与字符串简写归一化后按输入顺序输出

#### Scenario: 必填缺失或 null

- **WHEN** `from` 或 `to` 缺失或为 `null`
- **THEN** 渲染中断并报告对应字段

#### Scenario: 非法顶层类型或元素类型

- **WHEN** `from` 或 `to` 不是 array（如 number、boolean），或数组元素不是 object 或 string
- **THEN** 渲染中断并报告对应字段或元素索引

### Requirement: 字符串简写归一化

系统 MUST 将 `from` 与 `to` 的 string 项归一化为对象 map；分隔符为 `/` 且 MUST NOT 含空白，捕获值 MUST NOT 包含分隔符。

- `from` 简写 MUST 为 `<group>/<kind>/<namespace>`，`group` 可为空首段（如 `/HTTPRoute/ns`），`kind` 与 `namespace` 必填。
- `to` 简写 MUST 为 `<group>/<kind>[/<name>]`，`group` 可为空首段（如 `/Service`），`kind` 必填，`name` 可选。

字符串不匹配对应简写格式时 MUST 中断渲染并报告对应字段路径。

#### Scenario: from 典型简写

- **WHEN** `from` 包含 `gateway.networking.k8s.io/HTTPRoute/default`
- **THEN** 归一化为 `group: gateway.networking.k8s.io`、`kind: HTTPRoute`、`namespace: default`

#### Scenario: 空 group 简写

- **WHEN** `from` 为 `/HTTPRoute/default`，或 `to` 为 `/Service` 或 `/Service/name`
- **THEN** 归一化结果包含 `group: ""` 及对应的 `kind`、`namespace` 或可选 `name`

#### Scenario: to 带 name 简写

- **WHEN** `to` 包含 `gateway.networking.k8s.io/Service/api`
- **THEN** 归一化为 `group: gateway.networking.k8s.io`、`kind: Service`、`name: api`

#### Scenario: 简写不匹配

- **WHEN** `from` 或 `to` 字符串缺少分隔段、含空白或包含多余分隔符
- **THEN** 渲染中断并报告 `[gateway-api.policySecurity.referenceGrantSpec]` 与对应字段索引

### Requirement: 归一化去空、去重与数量边界

系统 MUST 对 `from` 与 `to` 的归一化结果执行去空与去重并保留首次出现顺序：空白字符串、空 object 与 `null` 元素视为空项且不输出；归一化后等价的声明 MUST 去重。去空去重后的元素数量 MUST 为 1～16 个；为空或超过 16 个时 MUST 中断渲染。

#### Scenario: 空项移除

- **WHEN** `from` 或 `to` 包含空白字符串、空 object 或 `null` 元素
- **THEN** 输出不包含这些元素

#### Scenario: 去重保留首次出现

- **WHEN** `from` 或 `to` 包含多个归一化后等价的 string 或 object 声明
- **THEN** 输出仅保留首次出现的声明

#### Scenario: 数量边界

- **WHEN** 去空去重后的元素数量为 1 或 16
- **THEN** 正常输出
- **WHEN** 去空去重后的元素为空或超过 16 个，或输入为显式空数组
- **THEN** 渲染中断并报告 `from` 或 `to` 字段的数量边界

### Requirement: from 子模板字段校验与渲染

系统 MUST 通过 `gateway-api.definitions.referenceGrantFrom` 渲染单个归一化 `ReferenceGrantFrom` 对象，字段顺序 MUST 为 `group`、`kind`、`namespace`；三个字段均必填，缺失或 `null` 时 MUST 中断渲染。`group` MUST 允许显式空字符串并输出 `group: ""`，非空值 MUST 通过 Gateway API `Group` 约束（DNS 子域名，最长 253 字符）并归一化为小写；`kind` MUST 通过 Gateway API `Kind` 约束（1～63 字符，字母开头，仅字母、数字与内部连字符）并保留原拼写；`namespace` MUST 通过 Gateway API `Namespace` 约束（单 DNS 标签，1～63 字符）并归一化为小写。字段值非法或上下文不是对象 map 时 MUST 中断渲染。

#### Scenario: 全部字段必填并按顺序渲染

- **WHEN** 上下文提供非空 `group`、`kind` 与 `namespace`
- **THEN** 输出依次包含 `group`、`kind` 与 `namespace` 字段

#### Scenario: group 显式空字符串

- **WHEN** 上下文提供 `group: ""`
- **THEN** 输出包含 `group: ""`

#### Scenario: 大小写归一化

- **WHEN** 上下文提供混合大小写的 `group` 与 `namespace`，以及混合大小写的 `kind`
- **THEN** `group` 与 `namespace` 转为小写输出，`kind` 保留原拼写

#### Scenario: 必填缺失或字段非法

- **WHEN** `group`、`kind` 或 `namespace` 缺失或为 `null`，或字段值不满足对应 Gateway API 约束
- **THEN** 渲染中断并报告 `[gateway-api.definitions.referenceGrantFrom]` 或取值校验的字段路径

#### Scenario: 非 object 输入

- **WHEN** 直接以字符串简写调用 `gateway-api.definitions.referenceGrantFrom`
- **THEN** 渲染中断

### Requirement: to 子模板字段校验与渲染

系统 MUST 通过 `gateway-api.definitions.referenceGrantTo` 渲染单个归一化 `ReferenceGrantTo` 对象，字段顺序 MUST 为 `group`、`kind`、`name`；`group` 与 `kind` 必填且 MUST 满足与 `from` 相同的约束与归一化规则；`name` 可选，缺失或 `null` 时 MUST 省略，提供时 MUST 为 1～253 字符的 `ObjectName` 并保留原拼写。字段值非法或上下文不是对象 map 时 MUST 中断渲染。

#### Scenario: 最小渲染

- **WHEN** 上下文提供合法的 `group` 与 `kind` 且未提供 `name`
- **THEN** 输出依次包含 `group` 与 `kind`，不包含 `name`

#### Scenario: 提供 name

- **WHEN** 上下文提供合法的 `group`、`kind` 与 `name`
- **THEN** 输出依次包含 `group`、`kind` 与 `name`

#### Scenario: group 显式空字符串

- **WHEN** 上下文提供 `group: ""`
- **THEN** 输出包含 `group: ""`

#### Scenario: 必填缺失或字段非法

- **WHEN** `group` 或 `kind` 缺失或为 `null`，或 `name` 提供为空字符串、超过 253 字符，或字段不满足对应 Gateway API 约束
- **THEN** 渲染中断并报告 `[gateway-api.definitions.referenceGrantTo]` 或取值校验的字段路径

#### Scenario: 非 object 输入

- **WHEN** 直接以字符串简写调用 `gateway-api.definitions.referenceGrantTo`
- **THEN** 渲染中断

## 非目标

- 不修改 `gateway-api.policySecurity.referenceGrant` 与既有 Gateway API 模板的行为。
