---
updated_at: "2026-12-19T14:13:01Z"
---

# Gateway API TLSRoute 规格

## Purpose

为 Kubernetes Gateway API v1.7 `gateway.networking.k8s.io/v1` 的 `TLSRoute` 提供 Helm library Chart 渲染能力，涵盖顶层资源、`TLSRouteSpec` 字段归一化与校验、规则简写和稳定示例。

## ADDED Requirements

### Requirement: TLSRoute 资源渲染

系统 MUST 通过 `gateway-api.routing.tlsRoute` 渲染单个 `gateway.networking.k8s.io/v1` `TLSRoute` YAML 资源，字段顺序固定为 `apiVersion`、`kind`、`metadata`、`spec`，不得输出 `status`、文档分隔符或其他资源。

#### Scenario: 最小有效渲染

- **WHEN** 调用 `gateway-api.routing.tlsRoute`，可写 map 上下文提供有效名称、至少一个 `spec.hostnames` 与最小 `spec.rules`
- **THEN** 输出 `apiVersion: "gateway.networking.k8s.io/v1"`、`kind: "TLSRoute"`、由 `definitions.objectMeta` 渲染的 `metadata` 与由 `gateway-api.routing.tlsRouteSpec` 渲染的 `spec`，顶层字段按上述顺序排列

#### Scenario: 元数据与资源身份

- **WHEN** 调用时提供 `name` 或 `fullname`、`generateName`、`namespace`、`labels`、`annotations` 或 `_pkind`
- **THEN** `_kind` 与 `_rkind` 固定为 `TLSRoute`，`_pkind` 被移除且不进入输出，`metadata` 按 `definitions.objectMeta` 的规则渲染；`name` 与 `fullname` 均缺失且未提供有效 `generateName`，或元数据非法时中断渲染

#### Scenario: metadata 或 spec 缺失或非法

- **WHEN** 名称缺失，或 `spec` 缺失、为空或非法
- **THEN** 渲染中断且不输出资源，失败信息来自对应校验；`definitions.objectMeta` 或 `gateway-api.routing.tlsRouteSpec` 返回空输出或无效 YAML 时分别以 `[gateway-api.routing.tlsRoute] metadata:` 与 `[gateway-api.routing.tlsRoute] spec:` 前缀中断，结果不是 map 时中断

### Requirement: TLSRouteSpec 字段

系统 MUST 通过 `gateway-api.routing.tlsRouteSpec` 渲染 `TLSRouteSpec` 的 `parentRefs`、`useDefaultGateways`、`hostnames`、`rules` 字段，校验字段类型、数量与取值，在可选字段未设置时省略对应输出，并保持与 TCPRoute、UDPRoute 基线一致的嵌套字段序列化顺序。

#### Scenario: parentRefs 省略与数量边界

- **WHEN** `spec.parentRefs` 未设置、为空或 `null`
- **THEN** 输出不包含 `parentRefs`
- **WHEN** `spec.parentRefs` 超过 32 项
- **THEN** 中断渲染并报告 `expected at most 32 entries`
- **WHEN** `spec.parentRefs` 不是数组
- **THEN** 中断渲染并报告 `spec.parentRefs:` 解析错误

#### Scenario: parentRefs 解析与同一父资源校验

- **WHEN** `spec.parentRefs` 包含对象或字符串简写 `name[@namespace][:port][#sectionName][/kind][/group]`
- **THEN** 每项委托 `gateway-api.definitions.parentReference` 解析并保持输入顺序输出；同一父资源按默认 `group=gateway.networking.k8s.io`、`kind=Gateway`、`namespace` 为 TLSRoute 所在命名空间归一化后判定
- **WHEN** 多项引用同一父资源但 `sectionName` 与 `port` 的显式使用组合不一致，或选择值组合重复
- **THEN** 分别以 `inconsistent use of sectionName and port for the same parent` 与 `duplicate parent selector` 中断渲染
- **WHEN** 任一父引用非法
- **THEN** 中断渲染，失败信息由本层或 `gateway-api.definitions.parentReference` 给出，本层包装时包含 `spec.parentRefs[<index>]`

#### Scenario: useDefaultGateways 枚举归一化

- **WHEN** `spec.useDefaultGateways` 省略
- **THEN** 输出不包含 `useDefaultGateways`
- **WHEN** 提供大小写不敏感的 `all` 或 `none`
- **THEN** 按官方拼写输出 `All` 或 `None`
- **WHEN** 提供其他值或空字符串
- **THEN** 中断渲染并报告合法值 `All`、`None`
- **WHEN** 提供非字符串类型
- **THEN** 中断渲染，由字符串标量归一化报告类型错误

#### Scenario: hostnames 必填与数量边界

- **WHEN** `spec.hostnames` 缺失、`null` 或空数组
- **THEN** 中断渲染并报告必填字段缺失或为空
- **WHEN** `spec.hostnames` 超过 1024 项
- **THEN** 中断渲染并报告 `expected 1 to 1024 entries`
- **WHEN** `spec.hostnames` 不是数组
- **THEN** 中断渲染并报告 `spec.hostnames:` 解析错误
- **WHEN** `spec.hostnames` 的元素不是字符串
- **THEN** 中断渲染并报告 `spec.hostnames[<index>]: expected string`

#### Scenario: hostnames 归一化与格式校验

- **WHEN** `spec.hostnames` 提供大小写混合或带首尾空白的主机名，如 `"  APP.Example.COM  "`
- **THEN** 去除首尾空白并转为小写，按输入顺序输出 `app.example.com`
- **WHEN** `spec.hostnames` 包含精确域名或单个通配符首标签，如 `example.com`、`*.example.com`
- **THEN** 校验通过并原样归一化输出
- **WHEN** 主机名为空、仅空白、超过 253 字符、包含端口或非法字符、包含 IPv4 地址，或通配符不是唯一首标签（如 `foo.*.example.com`）
- **THEN** 中断渲染并报告 `spec.hostnames[<index>]` 格式要求；IPv4 地址报告 `IP addresses are not allowed`，其他非法 IP 形式按主机名格式要求中断

#### Scenario: rules 与 backendRefs 结构

- **WHEN** `spec.rules` 为字符串简写
- **THEN** 归一化为恰好包含一条规则的数组并输出
- **WHEN** `spec.rules` 为恰好一个对象的数组
- **THEN** 按该对象解析并输出单条规则
- **WHEN** `spec.rules` 缺失、为空，或不是字符串及恰好一个对象的数组
- **THEN** 中断渲染
- **WHEN** `backendRefs` 缺失、数量不在 1～16，或数组写法中的元素不是对象
- **THEN** 中断渲染
- **WHEN** 后端项为对象或字符串简写
- **THEN** 按输入顺序委托 `gateway-api.definitions.backendRef` 解析并输出 1～16 项

#### Scenario: 规则名归一化与校验

- **WHEN** 规则 `name` 省略
- **THEN** 输出不包含 `name`
- **WHEN** 规则 `name` 以任意大小写或首尾空白提供
- **THEN** 去除首尾空白、转小写并按 1～253 字符的 DNS 子域名格式输出
- **WHEN** `name` 为空、仅空白、超过 253 字符或不符合 DNS 子域名格式
- **THEN** 中断渲染并报告规则名格式要求

### Requirement: TLSRoute 规则简写

系统 MUST 支持 `TLSRouteSpec.rules` 的字符串简写 `[<ruleName> -> ]<backend>[, <backend> ...]`，箭头大小写不敏感，后端目标以逗号分隔并逐个委托 `gateway-api.definitions.backendRef` 解析；简写不匹配或后端非法 MUST 中断渲染。

#### Scenario: 典型规则简写

- **WHEN** `spec.rules` 为 `"tls -> tls-stable:443#9, tls-canary:443#1"`
- **THEN** 输出单条规则，规则名为 `tls`，`backendRefs` 依次包含 `tls-stable:443#9` 与 `tls-canary:443#1` 解析后的对象

#### Scenario: 省略规则名

- **WHEN** `spec.rules` 为 `"tls:443"` 或包含大小写混合的箭头与多余空白
- **THEN** 省略箭头时输出不包含规则 `name`，包含箭头时按大小写不敏感解析；前后空白被忽略

#### Scenario: 简写不匹配或后端非法

- **WHEN** `spec.rules` 字符串不匹配规则简写，包括目标中出现 `>`、箭头后为空或仅空白
- **THEN** 中断渲染并报告 `spec.rules: invalid rule or arrow`
- **WHEN** 任一后端项不符合 `gateway-api.definitions.backendRef` 的格式或取值
- **THEN** 中断渲染，失败信息由 `gateway-api.definitions.backendRef` 或其后端校验给出

### Requirement: TLSRoute 示例

仓库 MUST 提供 `examples/TLSRoute.yaml`，以与 `examples/TCPRoute.yaml`、`examples/UDPRoute.yaml` 对等的结构说明和两份可复制示例展示字符串简写与原生数组的等价输入，示例 MUST 使用虚构值且不含凭据。

#### Scenario: 示例内容与等价渲染

- **WHEN** 读取 `examples/TLSRoute.yaml` 并按其中任一份示例调用 `gateway-api.routing.tlsRoute`
- **THEN** 文件包含 values 结构说明、字符串简写与原生数组示例，两份示例在真实依赖下渲染出一致的 `TLSRoute` 资源

## 非目标

- 不修改现有 TCPRoute、UDPRoute 及其他 Gateway API 资源的行为。
- 不实现控制器侧路由逻辑或输出 `status`。
