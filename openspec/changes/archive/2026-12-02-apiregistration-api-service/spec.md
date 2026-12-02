---
updated_at: "2026-12-02T09:06:53Z"
---

# APIService 模板规格

## Purpose

为 library Chart 新增 `apiregistration.k8s.io/v1` 的 `APIService` 资源渲染能力。

## ADDED Requirements

### Requirement: APIService 资源渲染

系统 MUST 渲染单个 `apiregistration.k8s.io/v1` `APIService` 对象，固定 `apiVersion` 为 `apiregistration.k8s.io/v1`、`kind` 为 `APIService`，并按 `apiVersion`、`kind`、`metadata`、`spec` 的官方字段顺序输出。

#### Scenario: 渲染完整 APIService

- **WHEN** 输入包含有效的 `metadata` 与 `spec`
- **THEN** 输出按 `apiVersion`、`kind`、`metadata`、`spec` 顺序排列的 APIService YAML，且不包含 `status`

#### Scenario: spec 缺失

- **WHEN** 输入未提供 `spec`，或 `spec` 为空
- **THEN** 渲染中断并报错

#### Scenario: metadata 无法渲染

- **WHEN** `metadata` 缺失、为空或其内容无法按 ObjectMeta 规则渲染
- **THEN** 渲染中断并报错

### Requirement: APIServiceSpec 字段处理

系统 MUST 按 `caBundle`、`group`、`groupPriorityMinimum`、`insecureSkipTLSVerify`、`service`、`version`、`versionPriority` 的官方字段顺序处理 APIServiceSpec。

`group`、`groupPriorityMinimum`、`version`、`versionPriority` 为必填字段；`caBundle`、`insecureSkipTLSVerify`、`service` 为可选字段，缺失时不渲染；`caBundle`、`insecureSkipTLSVerify` 为空时同样不渲染。`versionPriority` MUST 为大于 0 的整数。

必填字段缺失或为空、字段类型非法、字段取值非法时，渲染 MUST 中断并报错。

#### Scenario: 渲染完整 spec

- **WHEN** 输入包含全部必填字段与全部可选字段，且取值有效
- **THEN** 输出按官方字段顺序排列的 APIServiceSpec YAML

#### Scenario: 可选字段缺失

- **WHEN** 输入未提供 `caBundle`、`insecureSkipTLSVerify`、`service`
- **THEN** 不渲染对应字段，其余字段正常输出

#### Scenario: 必填字段缺失或为空

- **WHEN** `group`、`groupPriorityMinimum`、`version`、`versionPriority` 中任一字段缺失或为空
- **THEN** 渲染中断并报错

#### Scenario: versionPriority 非正

- **WHEN** `versionPriority` 为 0、负数或非整数
- **THEN** 渲染中断并报错

#### Scenario: 字段类型非法

- **WHEN** 任一字段的值无法转换为该字段的官方类型
- **THEN** 渲染中断并报错

### Requirement: service 输入归一化

系统 MUST 接受 `service` 的原生 map 或字符串简写。原生 map MUST 直接作为 ServiceReference 输入；字符串 MUST 全量匹配 `<name>[ namespace][ port]`，分隔符为逗号和空格，并按捕获组位置依次提取 `name`、`namespace`、`port`。

字符串归一化结果与原生 map MUST 得到一致的渲染结果。未提供的 `namespace`、`port` MUST NOT 渲染，其默认值由底层保障。`service` 缺失或为空字符串时不渲染；`service` 为空 map 或格式非法时，渲染 MUST 中断并报错；`service` 为 map 或 string 之外的类型时同样 MUST 中断并报错。

#### Scenario: 原生 map 输入

- **WHEN** `service` 为包含有效 ServiceReference 字段的 map
- **THEN** 按 ServiceReference 规则渲染，不执行字符串解析

#### Scenario: 仅提供 name

- **WHEN** `service` 为仅包含 `name` 的字符串
- **THEN** 只渲染 `name`，不渲染 `namespace` 与 `port`

#### Scenario: 提供 name 与 namespace

- **WHEN** `service` 为 `<name> <namespace>` 或 `<name>,<namespace>` 形式
- **THEN** 按位置将第 1 段渲染为 `name`、第 2 段渲染为 `namespace`，不渲染 `port`

#### Scenario: 提供 name、namespace 与 port

- **WHEN** `service` 为 `<name> <namespace> <port>` 或使用逗号分隔的三段形式
- **THEN** 按位置依次渲染 `name`、`namespace`、`port`

#### Scenario: 字符串格式非法

- **WHEN** `service` 字符串无法全量匹配 `<name>[ namespace][ port]`，或段数超过 3
- **THEN** 渲染中断并报错

#### Scenario: service 为空 map

- **WHEN** `service` 为空 map
- **THEN** 渲染中断并报错

#### Scenario: service 为空字符串

- **WHEN** `service` 为空字符串
- **THEN** 按未提供处理，不渲染 `service` 字段

#### Scenario: service 类型非法

- **WHEN** `service` 既不是 map 也不是 string
- **THEN** 渲染中断并报错

#### Scenario: map 与 string 等价

- **WHEN** 同一 ServiceReference 分别以原生 map 与等价字符串简写输入
- **THEN** 两种输入得到一致的渲染结果

### Requirement: ServiceReference 字段渲染

系统 MUST 按 `name`、`namespace`、`port` 的官方字段顺序渲染 ServiceReference。`name` 为必填字段，MUST 符合 RFC1035 标签格式；`namespace`、`port` 为可选字段，缺失或为空时不渲染。`namespace` 提供时 MUST 归一化为小写、去空白、去尾部连字符，并 MUST 符合 RFC1123 标签格式；`namespace` 缺失时 MUST NOT 回退为 `default`。`port` 提供时 MUST 为 1 至 65535 的整数。

`name` 缺失、为空或不符合 RFC1035，`namespace` 不符合 RFC1123，`name` 或 `namespace` 类型非法，或 `port` 非整数或超出 1 至 65535 时，渲染 MUST 中断并报错。

#### Scenario: 渲染 ServiceReference

- **WHEN** 输入包含有效 `name`，并按需包含 `namespace` 与 `port`
- **THEN** 输出按 `name`、`namespace`、`port` 顺序排列的 ServiceReference YAML

#### Scenario: name 缺失或为空

- **WHEN** `name` 缺失或为空
- **THEN** 渲染中断并报错

#### Scenario: name 不符合 RFC1035

- **WHEN** `name` 含点号、大写、下划线或以数字开头等不符合 RFC1035 标签格式
- **THEN** 渲染中断并报错

#### Scenario: namespace 归一化

- **WHEN** `namespace` 为 `My-NS` 等包含大写或空白的值
- **THEN** 归一化为 `my-ns` 后渲染

#### Scenario: namespace 不符合 RFC1123

- **WHEN** `namespace` 含下划线、以连字符开头或结尾、超过 63 字符等不符合 RFC1123 标签格式
- **THEN** 渲染中断并报错

#### Scenario: port 越界

- **WHEN** `port` 非整数，或小于 1，或大于 65535
- **THEN** 渲染中断并报错

#### Scenario: namespace 或 port 为空

- **WHEN** `namespace` 或 `port` 缺失或为空
- **THEN** 不渲染对应字段，且 `namespace` 不输出 `default`

## 非目标

- 不渲染 `status` 子资源。
- 不包含 `APIServiceList` 或其他 Apiregistration 资源。
