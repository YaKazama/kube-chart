---
updated_at: "2026-12-23T14:26:32Z"
---

# 腾讯云 TKE TkeServiceConfig 模板支持规格

## Purpose

为 Helm library Chart 提供腾讯云 TKE `TkeServiceConfig`（`cloud.tencent.com/v1alpha1`）原生格式输入的渲染能力。

## ADDED Requirements

### Requirement: TkeServiceConfig 资源渲染

系统 MUST 提供 `tencent.tke.serviceConfig.tkeServiceConfig` 命名模板，渲染 `cloud.tencent.com/v1alpha1` 的 `TkeServiceConfig` 资源。输出 MUST 按 `apiVersion`、`kind`、`metadata`、`spec` 的顺序排列：`apiVersion` MUST 固定为 `cloud.tencent.com/v1alpha1`，`kind` MUST 固定为 `TkeServiceConfig`，`metadata` MUST 按共享 ObjectMeta 规则输出命名空间级资源元数据，`spec` MUST 按 `TkeServiceConfigSpec` 字段行为输出。输入使用与 `metadata` 同层的扁平结构，`metadata` 字段与 `l7Listeners`、`l4Listeners` MUST 同层输入，MUST NOT 读取 `metadata`、`spec` 或 `loadBalancer` 嵌套包装键。输出 MUST NOT 包含 `status`；未定义字段 MUST 被忽略。`metadata` 缺少可用名称、`metadata` 或 `spec` 输出为空、或 `l7Listeners` 与 `l4Listeners` 均缺失、为 `null` 或为空数组时 MUST 中断渲染。

#### Scenario: 渲染最小 TkeServiceConfig

- **WHEN** 输入包含合法名称、合法的顶层 `l7Listeners` 且其中仅含必填字段
- **THEN** 输出依次包含 `apiVersion: "cloud.tencent.com/v1alpha1"`、`kind: "TkeServiceConfig"`、`metadata` 与 `spec`，且不包含 `status`

#### Scenario: 忽略 status 与未定义字段

- **WHEN** 输入包含 `status` 或任何未定义字段
- **THEN** 渲染成功且输出不包含 `status` 或未定义字段

#### Scenario: 必填内容缺失

- **WHEN** 缺少可用名称或 `l7Listeners` 与 `l4Listeners` 均缺失
- **THEN** 渲染中断

### Requirement: TkeServiceConfigSpec 字段渲染

系统 MUST 提供 `tencent.tke.serviceConfig.tkeServiceConfigSpec` 命名模板，只输出 `loadBalancer` 字段；`l7Listeners` 与 `l4Listeners` MUST 与 `metadata` 字段同层输入，按 `LoadBalancer 字段渲染` 渲染，MUST NOT 读取 `loadBalancer` 嵌套包装键。`l7Listeners` 与 `l4Listeners` 均缺失、为 `null` 或为空数组时 MUST 中断渲染；未定义字段 MUST 忽略。

#### Scenario: 渲染 loadBalancer

- **WHEN** 输入在顶层提供非空的 `l7Listeners` 或 `l4Listeners`
- **THEN** 输出仅包含 `loadBalancer` 字段

#### Scenario: 监听器均缺失或为空

- **WHEN** `l7Listeners` 与 `l4Listeners` 均缺失、为 `null` 或为空数组
- **THEN** 渲染中断

#### Scenario: 不读取 loadBalancer 包装键

- **WHEN** 输入仅将 `l7Listeners` 或 `l4Listeners` 置于 `loadBalancer` 对象内且顶层未提供监听器
- **THEN** 渲染中断

### Requirement: LoadBalancer 字段渲染

系统 MUST 提供 `tencent.tke.definitions.loadBalancer` 命名模板，按 `l7Listeners`、`l4Listeners` 的顺序渲染 `LoadBalancer` 字段片段。两个字段均为原生对象数组，元素 MUST 为对象，数组 MUST 保持输入顺序；`l7Listeners` 逐项按 `L7Listener 字段渲染` 渲染，`l4Listeners` 逐项按 `L4Listener 字段渲染` 渲染。`l7Listeners` 与 `l4Listeners` MUST 至少提供一个非空数组；两者均缺失、为 `null` 或为空数组时 MUST 中断渲染。字符串简写、非对象元素或 `null` 元素 MUST 中断渲染；输入未声明的字段 MUST 忽略。

#### Scenario: 仅 l7Listeners

- **WHEN** 输入提供非空 `l7Listeners` 且未提供 `l4Listeners`
- **THEN** 输出仅包含 `l7Listeners`，且元素顺序与输入一致

#### Scenario: 仅 l4Listeners

- **WHEN** 输入提供非空 `l4Listeners` 且未提供 `l7Listeners`
- **THEN** 输出仅包含 `l4Listeners`，且元素顺序与输入一致

#### Scenario: 同时提供

- **WHEN** 同时提供非空的 `l7Listeners` 与 `l4Listeners`
- **THEN** 输出按 `l7Listeners`、`l4Listeners` 顺序包含两者

#### Scenario: 两者均缺失或为空

- **WHEN** `l7Listeners` 与 `l4Listeners` 均缺失、为 `null` 或为空数组
- **THEN** 渲染中断

#### Scenario: 非原生数组元素

- **WHEN** `l7Listeners` 或 `l4Listeners` 的元素为字符串简写、空对象或 `null`
- **THEN** 渲染中断

### Requirement: L7Listener 字段渲染

系统 MUST 提供 `tencent.tke.definitions.l7Listener` 命名模板，按 `protocol`、`port`、`listenerName`、`defaultServer`、`keepaliveEnable`、`snatEnable`、`domains` 的顺序渲染 `Listener` 字段片段。

- `protocol`（string，必填）：枚举 `HTTP`、`HTTPS`，输入大小写不敏感并 MUST 归一化为官方拼写；缺失或非法时 MUST 中断渲染。
- `port`（int，必填）：1～65535 的整数，拒绝小数与非法类型。
- `listenerName`（string，可选）：非空时输出去除首尾空白后的字符串；缺失、为 `null` 或空白时 MUST 省略。
- `defaultServer`（string，可选）：同 `listenerName` 的省略与校验规则。
- `keepaliveEnable`（int，可选）：整数值；缺失、为 `null` 时省略。
- `snatEnable`（boolean，可选）：显式 `true` 与 `false` MUST 输出；缺失、为 `null`、空字符串或空白时省略。
- `keepaliveEnable` 为 `1` 且生效 `snatEnable` 为 `false` 时 MUST 中断渲染。
- `domains`（Domain array，必填）：非空原生对象数组，逐项按 `Domain 字段渲染` 渲染。

未定义字段 MUST 忽略；字符串简写、非法类型或嵌套子模板输出非法时 MUST 中断渲染。

#### Scenario: 渲染完整 L7Listener

- **WHEN** 输入提供合法的 `protocol`、`port`、可选字段与 `domains`
- **THEN** 输出按 `protocol`、`port`、`listenerName`、`defaultServer`、`keepaliveEnable`、`snatEnable`、`domains` 顺序包含已提供字段

#### Scenario: protocol 非官方大小写

- **WHEN** `protocol` 为 `https` 或 `Http`
- **THEN** 输出归一化为 `HTTPS` 或 `HTTP`

#### Scenario: keepaliveEnable 与 snatEnable 冲突

- **WHEN** `keepaliveEnable` 为 `1` 且 `snatEnable` 为 `false`
- **THEN** 渲染中断

#### Scenario: domains 缺失或为空

- **WHEN** `domains` 缺失、为 `null`、为空数组或包含非对象元素
- **THEN** 渲染中断

### Requirement: L4Listener 字段渲染

系统 MUST 提供 `tencent.tke.definitions.l4Listener` 命名模板，按 `protocol`、`port`、`listenerName`、`snatEnable`、`deregisterTargetRst`、`session`、`healthCheck`、`scheduler`、`proxyProtocol`、`idleConnectTimeout` 的顺序渲染字段片段。

- `protocol`（string，必填）：枚举 `TCP`、`UDP`、`TCP_SSL`、`QUIC`，大小写不敏感并归一化为官方拼写；缺失或非法时中断。
- `port`（int，必填）：1～65535。
- `listenerName`（string，可选）：按 `L7Listener` 同名字段规则处理。
- `snatEnable`、`deregisterTargetRst`（boolean，可选）：显式 `true`/`false` 输出，缺失或空白省略。
- `session`（Session，可选）：原生对象，按 `Session 字段渲染` 渲染。
- `healthCheck`（L4HealthCheck，可选）：原生对象，按 `L4HealthCheck 字段渲染` 渲染。
- `scheduler`（string，可选）：枚举 `WRR`、`LEAST_CONN`，大小写不敏感归一化。
- `proxyProtocol`（ProxyProtocol，可选）：原生对象，按 `ProxyProtocol 字段渲染` 渲染。
- `idleConnectTimeout`（int，可选）：10～1980 的整数；`protocol` 不为 `TCP` 或 `UDP` 时提供 MUST 中断渲染。

#### Scenario: 渲染完整 L4Listener

- **WHEN** 输入提供全部合法字段
- **THEN** 输出按上述官方顺序包含已提供字段

#### Scenario: idleConnectTimeout 协议约束

- **WHEN** `protocol` 为 `TCP_SSL` 或 `QUIC` 且提供了 `idleConnectTimeout`
- **THEN** 渲染中断

#### Scenario: 字段非法

- **WHEN** `protocol` 不在枚举内、`port` 越界、`scheduler` 非法或 `idleConnectTimeout` 不在 10～1980
- **THEN** 渲染中断

### Requirement: Domain 字段渲染

系统 MUST 提供 `tencent.tke.definitions.domain` 命名模板，按 `domain`、`http2`、`rules` 的顺序渲染 `Domain` 字段片段。

- `domain`（string，必填）：缺失或非字符串 MUST 中断渲染；显式空字符串 MUST 渲染为 `domain: ""`；空字符串表示使用 VIP 作为域名；非空值去除首尾空白后输出。
- `http2`（boolean，可选）：显式 `true`/`false` 输出，缺失或空白省略。
- `rules`（DomainRule array，必填）：非空原生对象数组，逐项按 `DomainRule 字段渲染` 渲染。

#### Scenario: 显式空 domain

- **WHEN** `domain` 明确提供为空字符串 `""`
- **THEN** 输出包含 `domain: ""`，不得省略该字段或按缺失中断

#### Scenario: domain 缺失或非字符串

- **WHEN** `domain` 缺失、为 `null`、为数字或为对象
- **THEN** 渲染中断

#### Scenario: rules 非法

- **WHEN** `rules` 缺失、为空数组或包含非对象元素
- **THEN** 渲染中断

### Requirement: DomainRule 字段渲染

系统 MUST 提供 `tencent.tke.definitions.domainRule` 命名模板，按 `url`、`forwardType`、`session`、`scheduler`、`healthCheck` 的顺序渲染 `DomainRule` 字段片段。

- `url`（string，必填）：缺失、空白或非字符串时中断。
- `forwardType`（string，可选）：枚举 `HTTP`、`HTTPS`、`GRPC`，大小写不敏感归一化；未声明时不输出。
- `session`（Session，可选）：按 `Session 字段渲染` 渲染。
- `scheduler`（string，可选）：枚举 `WRR`、`LEAST_CONN`、`IP_HASH`。
- `healthCheck`（L7HealthCheck，可选）：按 `L7HealthCheck 字段渲染` 渲染；生效 `forwardType` 为 `HTTPS` 时 `checkType` 只能为 `TCP` 或 `HTTPS`，为 `GRPC` 时只能为 `TCP` 或 `GRPC`，否则 MUST 中断渲染。

#### Scenario: 渲染完整 DomainRule

- **WHEN** 输入提供全部合法字段
- **THEN** 输出按 `url`、`forwardType`、`session`、`scheduler`、`healthCheck` 顺序包含已提供字段

#### Scenario: forwardType 与 checkType 冲突

- **WHEN** `forwardType` 为 `HTTPS` 且 `healthCheck.checkType` 为 `HTTP`
- **THEN** 渲染中断

### Requirement: Session 字段渲染

系统 MUST 提供 `tencent.tke.definitions.session` 命名模板，按 `enable`、`sessionExpireTime` 的顺序渲染 `Session` 字段片段。`enable`（boolean，必填）缺失、为 `null` 或空白 MUST 中断渲染；显式 `true`/`false` MUST 输出。`sessionExpireTime`（int，可选）：整数值输出；在 L4 场景为 30～3600，越界 MUST 中断渲染。未定义字段 MUST 忽略。

#### Scenario: 渲染 session

- **WHEN** 输入提供 `enable: true` 与 `sessionExpireTime: 3600`
- **THEN** 输出依次包含 `enable: true` 与 `sessionExpireTime: 3600`

#### Scenario: enable 缺失

- **WHEN** `session` 对象存在但缺少 `enable`
- **THEN** 渲染中断

### Requirement: L7HealthCheck 字段渲染

系统 MUST 提供 `tencent.tke.definitions.l7HealthCheck` 命名模板，按 `enable`、`intervalTime`、`timeout`、`healthNum`、`unHealthNum`、`httpCheckPath`、`httpCheckDomain`、`httpCheckMethod`、`httpCode`、`sourceIpType`、`checkType`、`checkPort` 的顺序输出已提供字段。

- `enable`（boolean，必填）：显式 `true`/`false` 输出；缺失或空白中断。
- `intervalTime`、`timeout`、`healthNum`、`unHealthNum`、`checkPort`（int，可选）：整数值输出；同时提供 `intervalTime` 与 `timeout` 时 `intervalTime` MUST 大于 `timeout`，否则中断。
- `httpCheckPath`、`httpCheckDomain`（string，可选）：非空时输出。
- `httpCheckMethod`（string，可选）：枚举 `HEAD`、`GET`，大小写不敏感归一化。
- `httpCode`（int，可选）：1～31。
- `sourceIpType`（int，可选）：取值 `0` 或 `1`。
- `checkType`（string，可选）：枚举 `HTTP`、`HTTPS`、`TCP`、`GRPC`，大小写不敏感归一化。

#### Scenario: 渲染完整 L7HealthCheck

- **WHEN** 输入提供全部合法字段
- **THEN** 输出按上述顺序包含已提供字段

#### Scenario: intervalTime 不大于 timeout

- **WHEN** 同时提供 `intervalTime: 5` 与 `timeout: 5`
- **THEN** 渲染中断

#### Scenario: 枚举或范围非法

- **WHEN** `httpCheckMethod` 不在 `HEAD`/`GET`、`httpCode` 越界或 `sourceIpType` 非 `0`/`1`
- **THEN** 渲染中断

### Requirement: L4HealthCheck 字段渲染

系统 MUST 提供 `tencent.tke.definitions.l4HealthCheck` 命名模板，按 `enable`、`checkType`、`checkPort`、`intervalTime`、`healthNum`、`unHealthNum`、`timeout`、`httpCode`、`httpCheckPath`、`httpCheckDomain`、`httpCheckMethod`、`httpVersion`、`sourceIpType` 的顺序输出已提供字段。

- `enable`（boolean，必填）：按 `L7HealthCheck` 同名字段规则处理。
- `checkType`（string，可选）：枚举 `TCP`、`HTTP`、`CUSTOM`，大小写不敏感归一化。
- `checkPort`（int，可选）：整数值输出。
- `intervalTime`（int，可选）：5～300。
- `healthNum`、`unHealthNum`（int，可选）：2～10。
- `timeout`（int，可选）：2～60，且 MUST 小于 `intervalTime`。
- `httpCode`（int，可选）：1～31。
- `httpCheckPath`（string，可选）：非空时输出。
- `httpCheckDomain`（string，可选）：提供时 MUST 非空，空字符串或空白 MUST 中断渲染。
- `httpCheckMethod`（string，可选）：枚举 `HEAD`、`GET`。
- `httpVersion`（string，条件必填）：枚举 `HTTP/1.0`、`HTTP/1.1`；`checkType` 为 `HTTP` 时 MUST 提供，缺失 MUST 中断渲染。
- `sourceIpType`（int，可选）：取值 `0` 或 `1`。

#### Scenario: checkType 为 HTTP 缺少 httpVersion

- **WHEN** `checkType` 为 `HTTP` 且未提供 `httpVersion`
- **THEN** 渲染中断

#### Scenario: timeout 不小于 intervalTime

- **WHEN** 同时提供 `timeout: 5` 与 `intervalTime: 5`
- **THEN** 渲染中断

#### Scenario: httpCheckDomain 为空

- **WHEN** `httpCheckDomain` 为空字符串或空白字符串
- **THEN** 渲染中断

#### Scenario: 数值范围非法

- **WHEN** `intervalTime` 超出 5～300、`healthNum` 或 `unHealthNum` 超出 2～10、`timeout` 超出 2～60 或 `httpCode` 超出 1～31
- **THEN** 渲染中断

### Requirement: ProxyProtocol 字段渲染

系统 MUST 提供 `tencent.tke.definitions.proxyProtocol` 命名模板，只输出 `enable`（boolean，可选）；显式 `true`/`false` MUST 输出，缺失、为 `null`、空字符串或空白 MUST 省略该字段。未定义字段 MUST 忽略。

#### Scenario: 显式 false

- **WHEN** 输入为 `{enable: false}`
- **THEN** 输出包含 `enable: false`

#### Scenario: 未提供 enable

- **WHEN** 输入为空对象或未提供 `enable`
- **THEN** 输出为空内容

### Requirement: 原生格式约束

系统 MUST 对所有新增模板的输入仅接受原生格式：对象字段 MUST 仅接受原生对象，MUST NOT 接受字符串简写；数组字段 MUST 仅接受原生对象数组，元素 MUST NOT 为字符串简写、`null` 或空对象；`domain` 的显式空字符串例外，按 `Domain 字段渲染` 渲染。输入不是原生格式时 MUST 中断渲染。

#### Scenario: 对象字段使用字符串简写

- **WHEN** `session`、`healthCheck`、`proxyProtocol` 或其他对象字段以字符串简写提供
- **THEN** 渲染中断

#### Scenario: 数组元素不是对象

- **WHEN** `l7Listeners`、`l4Listeners`、`domains` 或 `rules` 的元素为字符串简写、`null` 或空对象
- **THEN** 渲染中断

## 非目标

- 不渲染 `status` 或任何状态结构。
- 不提供字符串简写或其他非原生输入格式的兼容解析。
- 不实现 Ingress 注解渲染或其他腾讯云资源模板。
- 不校验腾讯云账号白名单、组件版本或与 Ingress 的引用关系。
