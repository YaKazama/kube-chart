---
updated_at: "2026-12-10T17:08:39Z"
---

# networking.ingress 规格

## Purpose

为 Chart 增加渲染 Kubernetes `networking.k8s.io/v1` `Ingress` 顶层资源的能力，并支持 `defaultBackend`、`rules` 与 `tls` 的原生 map 形态和字符串简写形态。

## ADDED Requirements

### Requirement: 渲染 networking.k8s.io/v1 Ingress

系统 MUST 通过 `networking.ingress` 渲染单个 `networking.k8s.io/v1` `Ingress`。输出 MUST 依次包含 `apiVersion`、`kind`、`metadata`、`spec`；`apiVersion` MUST 为 `networking.k8s.io/v1`，`kind` MUST 为 `Ingress`。MUST NOT 输出 `status`。

`metadata` 与 `spec` 子模板 MUST 接收当前上下文 `.`。

`metadata` MUST 委托既有 ObjectMeta 渲染，且 `metadata.name` MUST 存在且非空；其他 metadata 字段 MUST 沿用既有行为。

`spec` MUST 委托 `IngressSpec` 渲染；`spec` 为空时 MUST 中断并报错。

#### Scenario: 最小有效输入

- **WHEN** 传入非空 `name` 与仅含 `defaultBackend` 的 `spec`
- **THEN** 输出依次包含 `apiVersion: "networking.k8s.io/v1"`、`kind: "Ingress"`、非空 `metadata` 与非空 `spec`，且不包含 `status`

#### Scenario: metadata 缺少名称

- **WHEN** `name` 与 `fullname` 均缺失或为空
- **THEN** 渲染 MUST 以明确错误中止，不输出资源

#### Scenario: spec 为空

- **WHEN** `defaultBackend` 与 `rules` 均缺失或为空
- **THEN** `spec` 委托渲染为空并 MUST 中断报错

### Requirement: 渲染 IngressSpec

系统 MUST 通过 `networking.ingressSpec` 从当前上下文 `.` 渲染 `IngressSpec` 字段片段，输出字段顺序 MUST 为 `defaultBackend`、`ingressClassName`、`rules`、`tls`；MUST NOT 输出 `spec` 父键、`status` 或其他字段。

`defaultBackend` 与 `rules` MUST 至少提供一个；两者均缺失或为空时 MUST 中断并报错。提供 `rules` 时 MUST 至少包含 1 条规则：数组形态至少有 1 个元素，对象形态至少有 1 个 host 键。

`defaultBackend` MUST 接受对象或字符串，其他类型 MUST 中断并报错。`rules` MUST 接受数组或对象，其他类型 MUST 中断并报错。`tls` MUST 接受数组，其他类型 MUST 中断并报错；`tls` 为空时 MUST NOT 输出该字段。

`defaultBackend` 与 `rules` 同时提供时 MUST 并列渲染。

`rules` 与 `tls` 数组在渲染前 MUST 完成去重与去空；MUST 使用 Helm 内置函数处理，MUST NOT 引入额外的去重判据。

#### Scenario: 仅 defaultBackend

- **WHEN** 只提供 `defaultBackend`
- **THEN** 输出只包含 `defaultBackend` 字段

#### Scenario: 仅 rules

- **WHEN** 只提供非空 `rules`
- **THEN** 输出只包含 `rules` 字段

#### Scenario: 同时提供

- **WHEN** 同时提供 `defaultBackend` 与 `rules`
- **THEN** 输出按 `defaultBackend`、`rules` 顺序包含两者

#### Scenario: 两者均缺失

- **WHEN** `defaultBackend` 与 `rules` 均缺失或为 `null`
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: rules 为空数组

- **WHEN** `rules` 为 `[]`
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: rules 类型非法

- **WHEN** `rules` 为字符串或数字
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: tls 为空

- **WHEN** `tls` 缺失、为 `null` 或为 `[]`
- **THEN** 输出 MUST NOT 包含 `tls` 字段

#### Scenario: tls 类型非法

- **WHEN** `tls` 为对象或字符串
- **THEN** 渲染 MUST 以明确错误中止

### Requirement: 渲染 ingressClassName

`ingressClassName` MUST 可选。未提供或为 `null` 时 MUST NOT 输出该字段。显式提供为空字符串或仅由空白组成时 MUST 中断并报错。提供非空字符串时 MUST 以带引号标量输出。非字符串类型 MUST 中断并报错。

#### Scenario: 未提供

- **WHEN** 输入不含 `ingressClassName`
- **THEN** 输出 MUST NOT 包含 `ingressClassName`，且 MUST NOT 报错

#### Scenario: 空字符串

- **WHEN** `ingressClassName` 为空字符串或仅由空白组成
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: 非字符串类型

- **WHEN** `ingressClassName` 为数字、布尔、对象或数组
- **THEN** 渲染 MUST 以明确错误中止

### Requirement: 渲染 IngressBackend

系统 MUST 通过 `definitions.ingressBackend` 渲染 `IngressBackend` 字段片段。输出字段顺序 MUST 为 `resource`、`service`；MUST NOT 输出其他字段。

输入 MUST 为对象。`resource` 与 `service` MUST 互斥必填：两者同时提供时 MUST 中断并报错；两者均缺失或为空时 MUST 中断并报错。

`resource` 非空时 MUST 委托 `TypedLocalObjectReference` 渲染；`service` 非空时 MUST 委托 `IngressServiceBackend` 渲染。子模板返回非法 YAML 或空输出时 MUST 中断并报错。

#### Scenario: resource 后端

- **WHEN** 输入为 `{resource: {kind: ConfigMap, name: cfg}}`
- **THEN** 输出只包含 `resource`，且其内容按 TypedLocalObjectReference 渲染

#### Scenario: service 后端

- **WHEN** 输入为 `{service: {name: web, port: {number: 80}}}`
- **THEN** 输出只包含 `service`，且其内容按 IngressServiceBackend 渲染

#### Scenario: 两者同时提供

- **WHEN** 输入同时包含非空 `resource` 与非空 `service`
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: 两者均缺失

- **WHEN** 输入既无 `resource` 也无 `service`，或显式传空对象
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: 输入非对象

- **WHEN** 输入为字符串、数字或数组
- **THEN** 渲染 MUST 以明确错误中止

### Requirement: 渲染 IngressServiceBackend

系统 MUST 通过 `definitions.ingressServiceBackend` 渲染 `IngressServiceBackend` 字段片段。输出字段顺序 MUST 为 `name`、`port`；MUST NOT 输出其他字段。

`name` MUST 必填，按 YAML 标量语义解码并去除首尾空白后 MUST 非空，且 MUST 复用 RFC1035 标签规则校验；不满足时 MUST 中断并报错。输出 MUST 为带引号标量。

`port` MUST 必填且 MUST 为非空对象；非对象或空对象 MUST 中断并报错。非空时 MUST 委托 `ServiceBackendPort` 渲染，输出 MUST 只包含 `name` 或 `number` 之一。

#### Scenario: 完整输入

- **WHEN** 输入为 `{name: web, port: {number: 80}}`
- **THEN** 输出按 `name`、`port` 顺序包含两者

#### Scenario: name 缺失

- **WHEN** `name` 缺失、为空或仅由空白组成
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: name 非 RFC1035

- **WHEN** `name` 为 `Web` 或 `web_svc`
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: port 缺失或为空

- **WHEN** `port` 缺失、为 `null` 或为 `{}`
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: port 类型非法

- **WHEN** `port` 为字符串、数字或数组
- **THEN** 渲染 MUST 以明确错误中止

### Requirement: 渲染 ServiceBackendPort

系统 MUST 通过 `definitions.serviceBackendPort` 渲染 `ServiceBackendPort` 字段片段，输出 MUST 只包含 `name` 或 `number` 之一。

`name` 与 `number` MUST 互斥必填：两者同时提供时 MUST 中断并报错；两者均缺失或为空时 MUST 中断并报错。

`name` 非空时 MUST 按 YAML 标量语义解码并去除首尾空白，长度 MUST 不超过 15 个字符，MUST 匹配 IANA_SVC_NAME 字符与连字符规则，且 MUST 至少包含一个字母；不满足时 MUST 中断并报错。

`number` 非空时 MUST 校验为 1 至 65535 的整数，并以 integer 输出；越界或非整数时 MUST 中断并报错。

#### Scenario: 命名端口

- **WHEN** 输入为 `{name: http}`
- **THEN** 输出为 `name: "http"`

#### Scenario: 数字端口

- **WHEN** 输入为 `{number: 80}`
- **THEN** 输出为 `number: 80`

#### Scenario: 同时提供

- **WHEN** 输入同时包含非空 `name` 与非空 `number`
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: 均缺失

- **WHEN** `name` 与 `number` 均缺失或为空字符串
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: 端口名非法

- **WHEN** `name` 为 `http_port`、`-http`、`123` 或超过 15 个字符
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: 端口号越界

- **WHEN** `number` 为 `0`、`65536` 或 `80.5`
- **THEN** 渲染 MUST 以明确错误中止

### Requirement: 渲染 TypedLocalObjectReference

系统 MUST 通过 `definitions.typedLocalObjectReference` 渲染 `TypedLocalObjectReference` 字段片段，输出字段顺序 MUST 为 `apiGroup`、`kind`、`name`。

`kind` 与 `name` MUST 必填，按 YAML 标量语义解码并去除首尾空白后 MUST 非空；不满足时 MUST 中断并报错。`apiGroup` MUST 可选，缺失、为 `null` 或为空白时 MUST NOT 输出，且 MUST NOT 校验格式。

三个字段 MUST 均为字符串标量；数字、布尔、对象或数组 MUST 中断并报错。非空字段 MUST 以带引号标量输出。输入中上述字段以外的键 MUST 静默忽略。

#### Scenario: 最小输入

- **WHEN** 输入为 `{kind: ConfigMap, name: cfg}`
- **THEN** 输出只包含 `kind` 与 `name`

#### Scenario: 完整输入

- **WHEN** 输入为 `{apiGroup: example.com, kind: MyResource, name: sample}`
- **THEN** 输出按 `apiGroup`、`kind`、`name` 顺序包含三者

#### Scenario: 必填缺失

- **WHEN** `kind` 或 `name` 缺失、为空或仅由空白组成
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: 非字符串标量

- **WHEN** `kind` 为整数标量
- **THEN** 渲染 MUST 以明确错误中止

### Requirement: 渲染 IngressRule 与 HTTPIngressRuleValue

系统 MUST 通过 `definitions.ingressRule` 渲染 `IngressRule` 字段片段，输出字段顺序 MUST 为 `host`、`http`；MUST NOT 输出其他字段。

`host` MUST 必填，按 YAML 标量语义解码并去除首尾空白后 MUST 非空，且 MUST 为合法域名：MUST 匹配 DNS-1123 子域名分段规则，MUST 允许 `*` 作为唯一的最左标签，MUST NOT 允许 `*` 出现在其他位置，MUST NOT 允许 IP 地址。不满足时 MUST 中断并报错。

单独渲染 `definitions.ingressRule` 时 `host` MUST 为带引号标量。在 `networking.ingress` 的最终输出中，`host` MUST 为合法 YAML 字符串标量，且含 `*` 时 MUST 以引号标量输出，MUST NOT 出现裸 `*` 起始的 plain scalar。

`http` MUST 必填且 MUST 为非空对象；非对象或空对象 MUST 中断并报错。非空时 MUST 通过 `definitions.httpIngressRuleValue` 委托渲染。

系统 MUST 通过 `definitions.httpIngressRuleValue` 渲染 `HTTPIngressRuleValue` 字段片段，输出 MUST 只包含 `paths`。

`paths` MUST 必填且 MUST 为非空数组；缺失、非数组或空数组 MUST 中断并报错。每个元素 MUST 为非空对象，依次委托 `definitions.httpIngressPath` 渲染；元素非对象或子模板输出非法时 MUST 中断并报错。渲染前 MUST 完成元素去重与去空。

#### Scenario: 完整规则

- **WHEN** `host` 为 `foo.com` 且 `http.paths` 含 1 个合法 path
- **THEN** 输出按 `host`、`http` 顺序包含两者，`host` 单独渲染为带引号标量

#### Scenario: 通配符主机

- **WHEN** `host` 为 `*.foo.com`
- **THEN** 输出的 `host` MUST 为引号标量，且 MUST NOT 为无引号 plain scalar

#### Scenario: 非法主机

- **WHEN** `host` 为 `*`、`a.*.com`、`1.2.3.4`、`foo_bar.com` 或空字符串
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: 主机缺失

- **WHEN** `host` 缺失或为 `null`
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: http 缺失或为空

- **WHEN** `http` 缺失、为 `null` 或为 `{}`
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: paths 为空

- **WHEN** `http.paths` 缺失或为 `[]`
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: paths 元素非对象

- **WHEN** `paths` 含字符串或数字元素
- **THEN** 渲染 MUST 以明确错误中止

### Requirement: 渲染 HTTPIngressPath

系统 MUST 通过 `definitions.httpIngressPath` 渲染 `HTTPIngressPath` 字段片段，输出字段顺序 MUST 为 `backend`、`path`、`pathType`；MUST NOT 输出其他字段。

`pathType` MUST 必填，MUST 大小写不敏感地匹配 `Exact`、`Prefix`、`ImplementationSpecific`；渲染时 MUST 归一化为官方枚举拼写，不匹配时 MUST 中断并报错。

`backend` MUST 必填且 MUST 为非空对象；非对象或空对象 MUST 中断并报错。非空时 MUST 委托 `definitions.ingressBackend` 渲染。

`path` MUST 可选；非空时按 YAML 标量语义解码并去除首尾空白后 MUST 以 `/` 开头，不满足时 MUST 中断并报错；缺失、为 `null` 或为空白时 MUST NOT 输出该字段。输出 MUST 为带引号标量。

#### Scenario: 完整输入

- **WHEN** 输入含合法 `backend`、`path: /api` 与 `pathType: Prefix`
- **THEN** 输出按 `backend`、`path`、`pathType` 顺序包含三者

#### Scenario: 省略 path

- **WHEN** 输入不含 `path`
- **THEN** 输出只包含 `backend` 与 `pathType`

#### Scenario: pathType 大小写

- **WHEN** `pathType` 为 `prefix`、`EXACT` 或 `implementationspecific`
- **THEN** 输出 MUST 分别为 `Prefix`、`Exact` 与 `ImplementationSpecific`

#### Scenario: pathType 非法

- **WHEN** `pathType` 为 `Regex` 或 `""`
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: path 不以斜杠开头

- **WHEN** `path` 为 `api` 或 ` /api` 归一化后仍非 `/` 开头
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: backend 缺失

- **WHEN** `backend` 缺失、为 `null` 或为 `{}`
- **THEN** 渲染 MUST 以明确错误中止

### Requirement: 渲染 IngressTLS

系统 MUST 通过 `definitions.ingressTLS` 渲染 `IngressTLS` 字段片段，输出字段顺序 MUST 为 `hosts`、`secretName`；MUST NOT 输出其他字段。

`hosts` 与 `secretName` MUST 必填。`secretName` MUST 按 YAML 标量语义解码并去除首尾空白后 MUST 非空，且 MUST 按 DNS-1123 子域名规则校验；不满足时 MUST 中断并报错，输出 MUST 为带引号标量。

`hosts` MUST 为非空数组，每个元素 MUST 为合法域名：MUST 匹配 DNS-1123 子域名分段规则，MUST 允许 `*` 作为唯一的最左标签，MUST NOT 允许 IP 地址。元素非法或数组为空时 MUST 中断并报错。渲染前 MUST 完成去重与去空，输出 MUST 为字符串数组。

#### Scenario: 完整输入

- **WHEN** 输入为 `{secretName: my-secret, hosts: [foo.com, bar.com]}`
- **THEN** 输出按 `hosts`、`secretName` 顺序包含两者

#### Scenario: 通配符主机

- **WHEN** `hosts` 含 `*.foo.com`
- **THEN** 输出 MUST 保留该值且为合法引号标量

#### Scenario: secretName 缺失

- **WHEN** `secretName` 缺失、为空或仅由空白组成
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: secretName 非法

- **WHEN** `secretName` 为 `My_Secret` 或 `secret/name`
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: hosts 为空

- **WHEN** `hosts` 缺失、为 `null` 或为 `[]`
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: hosts 含 IP

- **WHEN** `hosts` 含 `1.2.3.4` 或 `2001:db8::1`
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: hosts 元素非字符串

- **WHEN** `hosts` 含数字或对象元素
- **THEN** 渲染 MUST 以明确错误中止

### Requirement: Ingress 字符串简写归一化

系统 MUST 支持 `defaultBackend` 字符串简写、`rules` 值字符串简写与 `tls` 元素字符串简写。

所有简写 MUST 以逗号或空白作为段分隔符，两者等价；连续分隔符 MUST 折叠，空段 MUST 丢弃。匹配前 MUST 去除整体首尾空白。固定关键字 `resource`、`service` 与 `pathType` 枚举 MUST 大小写不敏感匹配。

`defaultBackend` 简写形式 MUST 为 `resource <name> <kind> [apiGroup]` 或 `service <name> <name|number>`，MUST NOT 包含前导 `<path>` 或 `[pathType]`；出现前导 path 段时 MUST 视为格式不匹配并中断报错。除已声明字段外出现多余段时 MUST 中断报错。

`rules` 条目的简写形式 MUST 为 `<path> [pathType] resource <name> <kind> [apiGroup]` 或 `<path> [pathType] service <name> <name|number>`；省略 `pathType` 时 MUST 使用 `Prefix`。`<path>` MUST 必填且 MUST 以 `/` 开头。

`defaultBackend` 的 `resource` 形式 MUST 只接受 `name`、`kind` 与可选 `apiGroup`；`service` 形式 MUST 只接受 `name` 与 `<name|number>`。`rules` 条目的 `resource` 形式与 `service` 形式 MUST 接受对应字段加上 `<path>` 与 `[pathType]`。

`<name|number>` 段 MUST 为纯数字时解释为 `number`，否则解释为 `name`。解析结果 MUST 交给对应结构模板做格式与范围校验。

`tls` 元素 MUST 以第 1 段作为 `secretName`，其余段作为 `hosts`；`hosts` MUST 至少包含 1 个有效值，否则 MUST 中断报错。

#### Scenario: 空格分隔

- **WHEN** `defaultBackend` 为 `service web 80`
- **THEN** 归一化结果为 `service.name: web` 与 `service.port.number: 80`

#### Scenario: 逗号分隔

- **WHEN** `defaultBackend` 为 `service,web,80`
- **THEN** 结果与空格分隔一致

#### Scenario: 连续分隔符

- **WHEN** `defaultBackend` 为 `service,,web, ,80`
- **THEN** 空段被丢弃，结果与 `service web 80` 一致

#### Scenario: 命名端口

- **WHEN** `defaultBackend` 为 `service web http`
- **THEN** 归一化结果为 `service.port.name: http`

#### Scenario: resource 简写

- **WHEN** `rules` 条目为 `/api Exact resource cfg ConfigMap apps`
- **THEN** 归一化结果含 `path: /api`、`pathType: Exact`、`resource.kind: ConfigMap`、`resource.name: cfg` 与 `resource.apiGroup: apps`

#### Scenario: 省略 pathType

- **WHEN** `rules` 条目为 `/api service web 80`
- **THEN** 归一化结果含 `pathType: Prefix`

#### Scenario: defaultBackend 前导 path

- **WHEN** `defaultBackend` 为 `/api Prefix service web 80`
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: 多余段

- **WHEN** 简写为 `service web 80 extra` 或 `resource cfg ConfigMap apps extra`
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: 关键字大小写

- **WHEN** 简写中的关键字为 `Resource`、`SERVICE` 或 pathType 为 `PREFIX`
- **THEN** MUST 按大小写不敏感规则正常解析

#### Scenario: rules 的 path 不以斜杠开头

- **WHEN** `rules` 条目为 `api Prefix service web 80`
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: tls 简写

- **WHEN** `tls` 元素为 `my-secret, *.foo.com, bar.com`
- **THEN** 归一化结果为 `secretName: my-secret` 与 `hosts: ["*.foo.com", "bar.com"]`

#### Scenario: tls 缺少 hosts

- **WHEN** `tls` 元素只含 `my-secret`
- **THEN** 渲染 MUST 以明确错误中止

### Requirement: Ingress 输入形态判别与优先级

`defaultBackend` MUST 按 YAML 标量语义判别：字符串走字符串简写，对象走原生渲染；其他类型 MUST 中断并报错。当同一字段在多个数据源同时出现且类型不同时，MUST 采用 `base.get` 的既有数据源优先级取首个命中值，MUST NOT 新增类型冲突检测。

`rules` MUST 按类型判别：数组走原生渲染，对象走字符串简写，其他类型 MUST 中断并报错。对象形态的每个键 MUST 作为对应 `IngressRule` 的 `host`，其值 MUST 为数组，且元素 MUST 全部为字符串；不满足时 MUST 中断并报错。原生数组中的每个元素 MUST 为非空对象。

`tls` MUST 逐元素判别：字符串元素走字符串简写，对象元素走原生渲染，其他类型 MUST 中断并报错。

对象形态 `rules` 的输出顺序 MUST 按 host 键的字典序。

#### Scenario: defaultBackend 对象与字符串混用

- **WHEN** 高优先级数据源的 `defaultBackend` 为对象、低优先级数据源为字符串
- **THEN** MUST 采用对象形态，且不报类型冲突错误

#### Scenario: rules 对象元素非字符串

- **WHEN** `rules` 为对象且某 host 值为 `[1, 2]`
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: rules 对象 host 值非数组

- **WHEN** `rules` 为对象且某 host 值为字符串
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: tls 混排

- **WHEN** `tls` 为 `[my-secret, foo.com]` 与 `{secretName: other, hosts: [bar.com]}` 混排
- **THEN** 两类元素分别归一化并按输入顺序渲染

#### Scenario: 简写中的 host 含通配符

- **WHEN** `rules` 的对象键为 `*.foo.com`
- **THEN** 该键 MUST 作为 `host` 交给 `definitions.ingressRule` 校验与渲染

#### Scenario: tls 元素类型非法

- **WHEN** `tls` 含数字元素
- **THEN** 渲染 MUST 以明确错误中止

## 非目标

- 不输出 `status`。
- 不新增 `Ingress` 之外的 Kubernetes 资源模板。
- 不修改 `base.get` 的数据源优先级与类型冲突语义。
- `base.env` 只新增 `K8S.INGRESS_BACKEND`，不修改既有常量键与值。
