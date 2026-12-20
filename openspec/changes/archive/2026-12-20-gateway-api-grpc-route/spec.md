---
updated_at: "2026-12-20T15:20:36Z"
---

# Gateway API GRPCRoute 模板规格

## Purpose

为 `gateway.networking.k8s.io/v1` 的 `GRPCRoute` 提供 Helm library Chart 渲染能力，使调用方能够以原生对象或抽象字符串配置 gRPC 路由，并输出符合 Gateway API v1.7 的资源。

## ADDED Requirements

### Requirement: GRPCRoute 资源入口与扁平 Spec 渲染

系统 MUST 渲染 `apiVersion` 固定为 `gateway.networking.k8s.io/v1`、`kind` 固定为 `GRPCRoute` 的顶层资源，并在与 `metadata` 同层接受 `GRPCRouteSpec` 的 `parentRefs`、`useDefaultGateways`、`hostnames` 与 `rules` 字段后输出为 `spec`。系统 MUST NOT 要求输入提供 `spec` 外层键，MUST NOT 读取嵌套在 `spec` 下的字段，MUST NOT 渲染 `status`。`spec` 必填，扁平输入归一化后未产生任何 `spec` 字段时 MUST 中断渲染。

#### Scenario: 最小资源渲染

- **WHEN** 调用方提供平铺的 `name` 与至少一个 `GRPCRouteSpec` 字段且不包含 `spec` 外层键
- **THEN** 渲染结果包含固定 `apiVersion`、`kind`、`metadata` 与 `spec`，且不包含 `status`

#### Scenario: 嵌套 spec 不被读取

- **WHEN** 调用方只提供 `name` 与嵌套的 `spec` 对象
- **THEN** 渲染中断并报告 `spec` 归一化后为空

#### Scenario: 必填 metadata 缺失

- **WHEN** metadata 所需的 `name` 缺失、为空或类型非法
- **THEN** 渲染中断并报告名称字段错误

#### Scenario: spec 为空

- **WHEN** 调用方未提供任何 `GRPCRouteSpec` 字段
- **THEN** 渲染中断并报告 `spec` 为空

### Requirement: GRPCRouteSpec 顶层字段

系统 MUST 按 Gateway API v1.7 约束渲染 `GRPCRouteSpec` 顶层字段：

- `parentRefs` 可选，只接受数组，清洗后最多 32 项；每项可为 ParentReference 对象或 `<name>[@namespace][:port][#sectionName][/kind][/group]` 字符串简写，二者可混写；同一父资源的选择字段组合须一致且选择值不重复；空值省略。
- `useDefaultGateways` 可选，取值只接受 `All` 与 `None`，输入不区分大小写并归一化为官方拼写；缺失时省略，非法值、空字符串或无效类型 MUST 中断。
- `hostnames` 可选，只接受字符串数组，清洗后最多 16 项；元素去除首尾空白并转小写，须为 1～253 字符的 Hostname（允许单个通配符首标签，拒绝 IP 地址）；去空去重后为空时省略。
- `rules` 可选，只接受原生数组，清洗后最多 16 项；数组元素 MUST 为对象；字符串或非数组输入 MUST 中断。

#### Scenario: parentRefs 原生与抽象混写

- **WHEN** `parentRefs` 混写 ParentReference 对象与字符串简写
- **THEN** 渲染结果按归一化后的对象输出，末尾空 group 与 `#sectionName` 按 ParentReference 规则保留，同一父资源选择冲突时中断

#### Scenario: useDefaultGateways 枚举归一化

- **WHEN** `useDefaultGateways` 提供 `all` 或 `none`，或提供非法枚举值
- **THEN** 合法值归一化为 `All`/`None` 输出；非法值中断

#### Scenario: hostnames 归一化与上限

- **WHEN** `hostnames` 提供大小写混合、通配符、空项或重复项，或清洗后超过 16 项 / 包含 IP 地址
- **THEN** 合法项转小写、去空去重后输出；非法主机名、IP 地址或超过 16 项时中断

#### Scenario: rules 类型与上限

- **WHEN** `rules` 提供字符串或非数组，或清洗后超过 16 项
- **THEN** 渲染中断并报告数组类型或数量错误

### Requirement: GRPCRouteRule 与 matches

系统 MUST 接受 `rules` 中每个对象按 GRPCRouteRule 渲染，字段均可选：

- `name` 可选，须为 1～253 字符的 SectionName，归一化为小写输出；同一 GRPCRoute 内规则名称 MUST 唯一，重复时中断。
- `matches` 可选，只接受原生数组，清洗后最多 64 项；元素 MUST 为对象。
- `matches[].method` 可选，接受 `GRPCMethodMatch` 对象或字符串 `[type] [service] [method]`；`type` 可选，只接受 `Exact` 与 `RegularExpression`（大小写不敏感归一化，缺失时不补默认值）；`service` 与 `method` 可选，去除首尾空白后各最长 1024 字符；两者 MUST 至少有一个非空。字符串简写按空格或逗号拆分，首段若为上述枚举值则作为 `type`，其余段依次映射为 `service`、`method`，超过两段或两者均为空时中断。
- `matches[].headers` 可选，接受对象数组、字符串数组或二者混写，清洗后最多 16 项；`type` 可选，只接受 `Exact` 与 `RegularExpression`（大小写不敏感归一化，缺失时不补默认值）；`name` 必填，须为 1～256 字符且符合 HTTP header 名称格式；`value` 必填，去除首尾空白后须为 1～4096 字符。字符串简写为 `[type] <name=value>`，按空格或逗号拆分，`=` 分隔 header 名称与值；简写中的名称与值不得包含空白或逗号；类型或字段非法时中断。

#### Scenario: rule 名称去重

- **WHEN** 两条规则归一化后使用相同的 `name`
- **THEN** 渲染中断并报告规则名称重复

#### Scenario: method 对象与简写一致

- **WHEN** `matches[].method` 分别以原生对象与等价的 `[type] [service] [method]` 字符串提供
- **THEN** 两种输入渲染出相同的 `method` 字段，类型归一化为官方拼写，缺失 `type` 时不输出默认值

#### Scenario: method 必填字段边界

- **WHEN** `method` 同时缺少 `service` 与 `method`，或字符串简写段数超过合法上限
- **THEN** 渲染中断并报告 `method` 格式或必填错误

#### Scenario: header 匹配对象与简写一致

- **WHEN** `matches[].headers` 分别以对象与等价的 `[type] <name=value>` 字符串提供
- **THEN** 两种输入渲染出相同的 header 匹配项，`type` 大小写不敏感归一化，`name` 与 `value` 保留语义

#### Scenario: header 匹配校验与上限

- **WHEN** `headers` 的 `name` 缺失或不符合 header 名称格式、`value` 为空或超过 4096 字符，或清洗后超过 16 项
- **THEN** 渲染中断并报告对应字段或数量错误

### Requirement: GRPCRouteFilter 与过滤配置

系统 MUST 支持 `rules[].filters` 与 `backendRefs[].filters` 的过滤器配置。`filters` 接受数组，元素可为原生 `GRPCRouteFilter` 对象或字符串简写，二者可混写；清洗后每个 `filters` 字段最多 16 项，`rules[].backendRefs[]` 字符串中内嵌的 `filters (...)` 最多 4 组。

原生 `GRPCRouteFilter` MUST 满足：

- `type` 必填，只接受 `RequestHeaderModifier`、`ResponseHeaderModifier`、`RequestMirror`、`ExtensionRef`，大小写不敏感并归一化为官方拼写。
- `requestHeaderModifier`、`responseHeaderModifier`、`requestMirror`、`extensionRef` 四者互斥唯一：`type` 设置时必须恰有一个字段有非空值，且该字段 MUST 与 `type` 对应；否则中断。
- `requestHeaderModifier` 与 `responseHeaderModifier` 为 `HTTPHeaderFilter`：`set`、`add` 为 HTTPHeader 数组，`remove` 为 header 名称 string 数组，各自清洗后最多 16 项；`set`/`add` 每项 `name` 必填且为 1～256 字符 header 名称、`value` 必填且为 1～4096 字符；`remove` 每项为合法 header 名称；同一 HTTPHeaderFilter 内同一 header 名称（大小写不敏感）只允许在一个动作中出现一次，重复或跨动作冲突时中断。
- `requestMirror` 为 `HTTPRequestMirrorFilter`：`backendRef` 必填，按 BackendObjectReference 字段校验并渲染（核心组 Service 必须指定 `port`）；`percent` 可选整数 0～100，`fraction` 可选对象（`numerator` 必填整数 ≥ 0，`denominator` 可选整数 ≥ 1 且默认不输出）；`percent` 与 `fraction` 互斥，同时提供时中断，两者都不提供时合法。
- `extensionRef` 为 LocalObjectReference：`group` 必填且允许空字符串，`kind` 必填，`name` 必填。

字符串简写 MUST 支持以下四种形式，关键字与枚举大小写不敏感并归一化为官方拼写：

- `<type> -> set|add|remove (<name=value>|[need_remove_key] ...)` 对应 `requestHeaderModifier` 或 `responseHeaderModifier`；`->` 固定，前后允许空白；`set|add|remove` 为固定界定词，前后允许空白；括号内条目仅以空白分隔，至少一项；`set`/`add` 条目为 `name=value`，`remove` 条目为 header 名称（可写作 `name` 或 `[name]`）；简写条目中的名称与值不得包含空白或逗号。
- `<type> -> <name>[@namespace][:port][/kind][/group][#percent]|[#<numerator>[/denominator]]` 对应 `requestMirror`；`#<integer>` 映射为 `percent`，`#<numerator>/<denominator>` 映射为 `fraction`，无 `#` 时两者均不设置；`name`、`namespace`、`port`、`kind`、`group` 按 BackendObjectReference 规则校验。
- `<type> -> <group>/<kind>/<name>` 对应 `extensionRef`；`group` 允许为空并以 `/<kind>/<name>` 表示核心 API 组。
- 简写中的 `type` 枚举值 MUST 与对应格式匹配，格式或字段非法时中断。

#### Scenario: 过滤器 type 与字段互斥

- **WHEN** 原生 filter 缺少 `type`、两个字段同时有值、`type` 与唯一字段不匹配或没有任何字段有值
- **THEN** 渲染中断并报告过滤器互斥或匹配错误

#### Scenario: 四种字符串过滤器等价

- **WHEN** `filters` 分别以四种字符串简写提供等价配置
- **THEN** 渲染结果与对应原生对象一致，类型与动作关键字归一化为官方拼写

#### Scenario: header modifier 动作与冲突

- **WHEN** header modifier 简写使用 `set`、`add` 或 `remove`，或同一 HTTPHeaderFilter 对同一 header 名称在多个动作/重复项中设置
- **THEN** 合法配置按对应字段渲染；冲突配置渲染中断

#### Scenario: requestMirror 的 percent 与 fraction 互斥

- **WHEN** `requestMirror` 同时提供 `percent` 与 `fraction`，或简写 `#` 格式非法 / 数值越界
- **THEN** 渲染中断；仅提供其一或两者均不提供时合法

#### Scenario: filters 数量与格式上限

- **WHEN** `rules[].filters` 清洗后超过 16 项、`backendRefs[].filters` 原生字段超过 16 项，或字符串后端引用内嵌 `filters (...)` 超过 4 组
- **THEN** 渲染中断并报告过滤器数量错误

### Requirement: GRPCBackendRef 与 backendRefs

系统 MUST 接受 `rules[].backendRefs` 为原生数组，元素可为 GRPCBackendRef 对象或字符串简写，二者可混写；清洗后最多 16 项。原生对象 MUST 按 Gateway API v1.7 校验 `group`、`kind`、`name`、`namespace`、`port`、`weight` 与可选 `filters`：`name` 必填且 1～253 字符，`group` 可选且允许空字符串或 DNS 子域名，`kind` 可选，`namespace` 可选单个 DNS 标签，`port` 可选但核心组 Service 必填 1～65535，`weight` 可选整数 0～1000000（显式 0 保留），`filters` 按过滤器规则渲染且原生字段最多 16 项。

字符串简写 MUST 支持 `<name>[@namespace][:port][#weight][/kind][/group][ filters (rules[].filters[], ...)]`：基础引用部分按 BackendRef 简写语义解析；可选 `filters (...)` 以空白与基础引用分隔，`filters` 为固定界定词，括号内最多 4 组过滤器简写，组间以 `,` 分隔，每组按过滤器简写解析；基础引用、过滤器或数量非法时中断。

#### Scenario: 原生与字符串 backendRef 等价

- **WHEN** `backendRefs` 分别以原生对象与等价字符串简写提供，包含 `weight` 与 `filters`
- **THEN** 两种输入渲染出相同的 `backendRefs` 字段内容

#### Scenario: 内嵌 filters 上限

- **WHEN** 字符串 backendRef 的 `filters (...)` 包含 4 组过滤器，或包含 5 组
- **THEN** 4 组合法并全部渲染；5 组时渲染中断

#### Scenario: backendRef 字段与端口约束

- **WHEN** 核心组 Service backend 缺少 `port`、`weight` 越界或 `group`/`kind`/`name`/`namespace` 格式非法
- **THEN** 渲染中断并报告对应字段错误

#### Scenario: backendRefs 清洗与上限

- **WHEN** `backendRefs` 包含 null、空对象、空白字符串或重复项，或清洗后超过 16 项
- **THEN** 空项与重复项被丢弃；清洗后超过 16 项时中断

### Requirement: SessionPersistence

系统 MUST 支持 `rules[].sessionPersistence` 为原生 `SessionPersistence` 对象或字符串简写；缺失、`null`、仅空白字符串或归一化后无字段时 MUST 省略该字段。原生对象 MUST 支持：

- `absoluteTimeout` 可选，须匹配 Duration 格式 `^([0-9]{1,5}(h|m|s|ms)){1,4}$`；
- `type` 可选，只接受 `Cookie` 与 `Header`，大小写不敏感并归一化为官方拼写；缺失时省略；
- `cookie` 可选 CookieConfig：`name` 可选且为 1～256 字符的合法 CookieName、`path` 可选最长 1024 字符、`lifetimeType` 可选只接受 `Permanent` 与 `Session`（大小写不敏感归一化，缺失时省略）；
- `header` 可选 HeaderConfig：`name` 必填且为 1～256 字符的合法 HeaderName；
- `cookie` 与 `header` 互斥，不能同时有值，但可同时都不设置；原生对象不要求 `type` 与 `cookie`/`header` 匹配；
- 当 `cookie.lifetimeType` 为 `Permanent` 时 MUST 提供 `absoluteTimeout`。

字符串简写 MUST 支持两种形式，类型与枚举关键字大小写不敏感并归一化为官方拼写：

- `Cookie -> [lifetime][:name][:path][#absoluteTimeout]`：`type` 归一化为 `Cookie`；`#` 前按 `:` 最多拆分为 `lifetime`、`name`、`path` 三个可选段，依次映射到 `cookie.lifetimeType`、`cookie.name`、`cookie.path`，省略段留空；`#` 后为可选 `absoluteTimeout`。
- `Header -> <name>[#absoluteTimeout]`：`type` 归一化为 `Header`；`name` 必填；`#` 后为可选 `absoluteTimeout`。

#### Scenario: sessionPersistence 未设置省略

- **WHEN** `sessionPersistence` 缺失、为 `null`、空白字符串或空对象
- **THEN** 渲染结果不包含 `sessionPersistence` 字段

#### Scenario: cookie 与 header 互斥

- **WHEN** 原生 `sessionPersistence` 同时提供有值的 `cookie` 与 `header`
- **THEN** 渲染中断并报告互斥错误

#### Scenario: 原生与 cookie 简写等价

- **WHEN** `sessionPersistence` 分别以原生对象与 `Cookie -> ...` 简写提供等价配置
- **THEN** 两种输入渲染出相同的 `sessionPersistence` 字段内容，可选段按位置映射，未提供字段不输出默认值

#### Scenario: header 简写与必填 name

- **WHEN** `sessionPersistence` 使用 `Header -> <name>[#absoluteTimeout]` 简写，或缺少 header 名称
- **THEN** 合法配置渲染为 `header` 字段；缺少名称或格式非法时中断

#### Scenario: 时长与永久 cookie 校验

- **WHEN** `absoluteTimeout` 不符合 Duration 格式，或 `cookie.lifetimeType` 为 `Permanent` 却缺少 `absoluteTimeout`
- **THEN** 渲染中断并报告对应字段错误

### Requirement: 数组元素清洗与数量上限计数

系统 MUST 对所有接受的数组字段在归一化后丢弃 `null`、空对象、空白字符串与归一化后重复的元素；元素数量上限 MUST 在清洗后计算。超过上限时 MUST 中断渲染；清洗后为空的可选数组 MUST 省略，必填数组为空时 MUST 中断。`GRPCRouteSpec.rules` 保持上述原生数组边界，不接受字符串简写。

#### Scenario: 清洗后计数

- **WHEN** 某数组字段包含多个空项、重复项并满足上限，或清洗后仍超过该字段上限
- **THEN** 空项与重复项被丢弃并重新计数；超过上限时中断

## 非目标

- 不修改既有 Gateway API 模板的可观察行为。
- 不渲染 `GRPCRoute.status`。
- 不校验 `parentRefs`、`backendRefs` 或 `requestMirror.backendRef` 指向资源在集群中的存在性、控制器支持范围或参考授权。
- 不实现 `GRPCRoute` 之外的其他 Gateway API 资源。
