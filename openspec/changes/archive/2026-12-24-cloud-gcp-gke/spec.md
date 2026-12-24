---
updated_at: "2026-12-24T05:33:27Z"
---

# GCP GKE FrontendConfig / BackendConfig / ManagedCertificate 模板支持规格

## Purpose

为 Helm library Chart 提供 GCP GKE 的 `FrontendConfig`、`BackendConfig` 与 `ManagedCertificate` 原生格式输入的渲染能力。

## ADDED Requirements

### Requirement: FrontendConfig 资源渲染

系统 MUST 提供 `gcp.gke.frontendConfig.frontendConfig` 命名模板，渲染 `networking.gke.io/v1beta1` 的 `FrontendConfig` 资源。输出 MUST 按 `apiVersion`、`kind`、`metadata`、`spec` 的顺序排列：`apiVersion` MUST 固定为 `networking.gke.io/v1beta1`，`kind` MUST 固定为 `FrontendConfig`，`metadata` MUST 委托 `definitions.objectMeta` 按共享 ObjectMeta 规则输出命名空间级资源元数据，`spec` MUST 按 `FrontendConfigSpec 字段渲染` 输出。输入 MUST 为与 `metadata` 同层的扁平 map，MUST NOT 读取 `metadata`、`spec` 嵌套包装键。输出 MUST NOT 包含 `status`；未定义字段 MUST 被忽略。`metadata` 缺少可用名称、`metadata` 或 `spec` 输出为空或非法 YAML 时 MUST 中断渲染。

#### Scenario: 渲染最小 FrontendConfig

- **WHEN** 输入包含合法名称与至少一个 `FrontendConfigSpec` 字段
- **THEN** 输出依次包含 `apiVersion: "networking.gke.io/v1beta1"`、`kind: "FrontendConfig"`、`metadata` 与 `spec`，且不包含 `status`

#### Scenario: 忽略 status 与未定义字段

- **WHEN** 输入包含 `status` 或任何未定义字段
- **THEN** 渲染成功且输出不包含 `status` 或未定义字段

#### Scenario: spec 为空

- **WHEN** `sslPolicy` 与 `redirectToHttps` 均缺失、为 `null`、空字符串或仅空白
- **THEN** 渲染中断

#### Scenario: metadata 非法

- **WHEN** 缺少可用名称或 `metadata` 无法输出
- **THEN** 渲染中断

### Requirement: FrontendConfigSpec 字段渲染

系统 MUST 提供 `gcp.gke.frontendConfig.frontendConfigSpec` 命名模板，按 `redirectToHttps`、`sslPolicy` 的顺序渲染 `FrontendConfigSpec` 字段片段；全部字段不生效时 MUST 返回空内容且不失败。

- `redirectToHttps`（RedirectToHttps，可选）：原生对象，按 `RedirectToHttps 字段渲染` 渲染；缺失、为 `null`、空字符串、仅空白或为空 map 时 MUST 省略；显式提供时委托子模板，子模板返回空内容时 MUST 省略该字段。
- `sslPolicy`（string，可选）：非空时去除首尾空白后输出；缺失、为 `null`、空字符串或仅空白时 MUST 省略。

未定义字段 MUST 忽略；非原生格式、字段类型非法或嵌套子模板输出非法时 MUST 中断渲染。

#### Scenario: 渲染 sslPolicy

- **WHEN** 输入提供非空 `sslPolicy`
- **THEN** 输出包含去除首尾空白后的 `sslPolicy`

#### Scenario: 仅渲染 redirectToHttps

- **WHEN** 输入仅提供 `redirectToHttps`
- **THEN** 输出仅包含 `redirectToHttps`

#### Scenario: 全部字段缺失

- **WHEN** `sslPolicy` 与 `redirectToHttps` 均缺失、为 `null`、空字符串或仅空白
- **THEN** 输出为空内容且渲染成功

### Requirement: RedirectToHttps 字段渲染

系统 MUST 提供 `gcp.gke.definitions.redirectToHttps` 命名模板，按 `enabled`、`responseCodeName` 的顺序渲染 `RedirectToHttps` 字段片段。

- `enabled`（boolean，必填）：缺失、为 `null`、空字符串或仅空白时 MUST 中断渲染；显式 `true`/`false` MUST 输出。
- `responseCodeName`（string，可选）：枚举 `MOVED_PERMANENTLY_DEFAULT`、`FOUND`、`SEE_OTHER`、`TEMPORARY_REDIRECT`、`PERMANENT_REDIRECT`，输入大小写不敏感并 MUST 归一化为官方拼写；缺失、为 `null`、空字符串或仅空白时 MUST 省略；非法值 MUST 中断渲染。

未定义字段 MUST 忽略；非法类型或非法布尔字符串时 MUST 中断渲染。

#### Scenario: 渲染完整 RedirectToHttps

- **WHEN** 输入提供 `enabled: true` 与 `responseCodeName: FOUND`
- **THEN** 输出包含 `enabled: true` 与 `responseCodeName: FOUND`

#### Scenario: responseCodeName 大小写归一化

- **WHEN** `responseCodeName` 为 `moved_permanently_default` 或 `permanent_redirect`
- **THEN** 输出归一化为 `MOVED_PERMANENTLY_DEFAULT` 或 `PERMANENT_REDIRECT`

#### Scenario: enabled 缺失

- **WHEN** `redirectToHttps` 对象存在但缺少 `enabled`
- **THEN** 渲染中断

#### Scenario: responseCodeName 非法

- **WHEN** `responseCodeName` 不在枚举内
- **THEN** 渲染中断

### Requirement: BackendConfig 资源渲染

系统 MUST 提供 `gcp.gke.backendConfig.backendConfig` 命名模板，渲染 `cloud.google.com/v1` 的 `BackendConfig` 资源。输出 MUST 按 `apiVersion`、`kind`、`metadata`、`spec` 的顺序排列：`apiVersion` MUST 固定为 `cloud.google.com/v1`，`kind` MUST 固定为 `BackendConfig`，`metadata` MUST 委托 `definitions.objectMeta` 按共享 ObjectMeta 规则输出命名空间级资源元数据，`spec` MUST 按 `BackendConfigSpec 字段渲染` 输出。输入 MUST 为与 `metadata` 同层的扁平 map，MUST NOT 读取 `metadata`、`spec` 嵌套包装键。输出 MUST NOT 包含 `status`；未定义字段 MUST 被忽略。`metadata` 缺少可用名称、`metadata` 或 `spec` 输出为空或非法 YAML 时 MUST 中断渲染。

#### Scenario: 渲染最小 BackendConfig

- **WHEN** 输入包含合法名称与至少一个 `BackendConfigSpec` 字段
- **THEN** 输出依次包含 `apiVersion: "cloud.google.com/v1"`、`kind: "BackendConfig"`、`metadata` 与 `spec`，且不包含 `status`

#### Scenario: 忽略 status 与未定义字段

- **WHEN** 输入包含 `status` 或任何未定义字段
- **THEN** 渲染成功且输出不包含 `status` 或未定义字段

#### Scenario: metadata 或 spec 非法

- **WHEN** 缺少可用名称或 `spec` 无有效输出
- **THEN** 渲染中断

### Requirement: BackendConfigSpec 字段渲染

系统 MUST 提供 `gcp.gke.backendConfig.backendConfigSpec` 命名模板，按 `cdn`、`connectionDraining`、`customRequestHeaders`、`customResponseHeaders`、`healthCheck`、`iap`、`logging`、`securityPolicy`、`sessionAffinity`、`timeoutSec` 的顺序渲染 `BackendConfigSpec` 字段片段。

- `cdn`（CDN，可选）：原生对象，按 `CDN 字段渲染` 渲染。
- `connectionDraining`（ConnectionDraining，可选）：原生对象，按 `ConnectionDraining 字段渲染` 渲染。
- `customRequestHeaders`（CustomRequestHeaders，可选）：原生对象，按 `CustomRequestHeaders 字段渲染` 渲染。
- `customResponseHeaders`（CustomResponseHeaders，可选）：原生对象，按 `CustomResponseHeaders 字段渲染` 渲染。
- `healthCheck`（HealthCheck，可选）：原生对象，按 `HealthCheck 字段渲染` 渲染。
- `iap`（IAP，可选）：原生对象，按 `IAP 字段渲染` 渲染。
- `logging`（Logging，可选）：原生对象，按 `Logging 字段渲染` 渲染。
- `securityPolicy`（SecurityPolicy，可选）：原生对象，按 `SecurityPolicy 字段渲染` 渲染。
- `sessionAffinity`（SessionAffinity，可选）：原生对象，按 `SessionAffinity 字段渲染` 渲染。
- `timeoutSec`（integer，可选）：接受 int/int64、无小数 float64 或纯整数字符串；缺失、为 `null`、空字符串或仅空白时 MUST 省略；显式 `0` MUST 输出；小数、布尔值与集合 MUST 中断渲染。

上述可选对象字段缺失、为 `null`、空字符串、仅空白或为空 map 时 MUST 省略；显式提供时 MUST 委托对应子模板渲染，子模板返回空内容时 MUST 省略该字段。

当 `cdn.enabled` 与 `iap.enabled` 同时为 `true` 时 MUST 中断渲染。未定义字段 MUST 忽略；非原生格式、类型非法或嵌套子模板输出非法时 MUST 中断渲染。

#### Scenario: 渲染完整 BackendConfigSpec

- **WHEN** 输入提供全部合法字段
- **THEN** 输出按上述顺序包含已提供字段

#### Scenario: 字段顺序

- **WHEN** 输入同时提供多个不同顺序的字段
- **THEN** 输出中已提供字段按 `cdn`、`connectionDraining`、`customRequestHeaders`、`customResponseHeaders`、`healthCheck`、`iap`、`logging`、`securityPolicy`、`sessionAffinity`、`timeoutSec` 的顺序排列

#### Scenario: CDN 与 IAP 冲突

- **WHEN** `cdn.enabled` 与 `iap.enabled` 同时为 `true`
- **THEN** 渲染中断

#### Scenario: timeoutSec 非法

- **WHEN** `timeoutSec` 为小数、布尔值或非标量
- **THEN** 渲染中断

### Requirement: CDN 字段渲染

系统 MUST 提供 `gcp.gke.definitions.cdn` 命名模板，按 `cacheMode`、`cachePolicy`、`clientTtl`、`defaultTtl`、`enabled`、`maxTtl`、`negativeCaching`、`negativeCachingPolicy`、`requestCoalescing`、`serveWhileStale`、`signedUrlCacheMaxAgeSec`、`signedUrlKeys` 的顺序渲染 `CDN` 字段片段。

- `cacheMode`（string，可选）：枚举 `CACHE_ALL_STATIC`、`USE_ORIGIN_HEADERS`、`FORCE_CACHE_ALL`，大小写不敏感并 MUST 归一化为官方拼写；缺失、为 `null`、空字符串或仅空白时 MUST 省略。
- `cachePolicy`（CachePolicy，可选）：原生对象，按 `CachePolicy 字段渲染` 渲染；缺失、为 `null`、空字符串、仅空白、为空 map 或子模板空输出时 MUST 省略。
- `clientTtl`、`defaultTtl`、`maxTtl`（integer，可选）：接受 int/int64、无小数 float64 或纯整数字符串；缺失、为 `null`、空字符串或仅空白时 MUST 省略；显式 `0` MUST 输出；小数、布尔值与集合 MUST 中断渲染。
- `enabled`（boolean，必填）：缺失、为 `null`、空字符串或仅空白时 MUST 中断渲染；显式 `true`/`false` MUST 输出。
- `negativeCaching`（boolean，可选）：显式 `true`/`false` MUST 输出；缺失、为 `null`、空字符串或仅空白时 MUST 省略。
- `negativeCachingPolicy`（NegativeCachingPolicy，可选）：原生对象，按 `NegativeCachingPolicy 字段渲染` 渲染；缺失、为 `null`、空字符串、仅空白、为空 map 或子模板空输出时 MUST 省略。
- `requestCoalescing`（boolean，可选）：显式 `true`/`false` MUST 输出；缺失、为 `null`、空字符串或仅空白时 MUST 省略。
- `serveWhileStale`、`signedUrlCacheMaxAgeSec`（integer，可选）：接受 int/int64、无小数 float64 或纯整数字符串；缺失、为 `null`、空字符串或仅空白时 MUST 省略；显式 `0` MUST 输出；小数、布尔值与集合 MUST 中断渲染。
- `signedUrlKeys`（SignedUrlKeys，可选）：原生对象，按 `SignedUrlKeys 字段渲染` 渲染；缺失、为 `null`、空字符串、仅空白、为空 map 或子模板空输出时 MUST 省略。

未定义字段 MUST 忽略；非原生格式、非法类型或枚举非法时 MUST 中断渲染。

#### Scenario: 渲染完整 CDN

- **WHEN** 输入提供全部合法字段
- **THEN** 输出按上述顺序包含已提供字段

#### Scenario: 仅启用 CDN

- **WHEN** 输入仅提供 `enabled: true`
- **THEN** 输出仅包含 `enabled: true`

#### Scenario: enabled 缺失

- **WHEN** `cdn` 对象存在但缺少 `enabled`
- **THEN** 渲染中断

#### Scenario: cacheMode 非法

- **WHEN** `cacheMode` 不在枚举内
- **THEN** 渲染中断

### Requirement: CachePolicy 字段渲染

系统 MUST 提供 `gcp.gke.definitions.cdnCachePolicy` 命名模板，按 `includeHost`、`includeProtocol`、`includeQueryString`、`queryStringBlacklist`、`queryStringWhitelist` 的顺序渲染 `CachePolicy` 字段片段。

- `includeHost`、`includeProtocol`、`includeQueryString`（boolean，可选）：显式 `true`/`false` MUST 输出；缺失、为 `null`、空字符串或仅空白时 MUST 省略。
- `queryStringBlacklist`、`queryStringWhitelist`（string array，可选）：缺失、为 `null`、空字符串、仅空白或空数组时 MUST 省略；字符串数组逐项去除首尾空白且每项 MUST 为非空字符串；两项同时设置为非空数组时 MUST 中断渲染。

未定义字段 MUST 忽略；非原生数组、非法布尔值、数组元素非字符串或去除首尾空白后为空时 MUST 中断渲染。

#### Scenario: 渲染完整 CachePolicy

- **WHEN** 输入提供全部合法字段且仅设置 `queryStringBlacklist`
- **THEN** 输出按 `includeHost`、`includeProtocol`、`includeQueryString`、`queryStringBlacklist` 顺序包含已提供字段

#### Scenario: 黑名单与白名单冲突

- **WHEN** 同时设置非空的 `queryStringBlacklist` 与 `queryStringWhitelist`
- **THEN** 渲染中断

#### Scenario: 空数组省略

- **WHEN** `queryStringBlacklist` 或 `queryStringWhitelist` 为空数组
- **THEN** 对应键不输出

### Requirement: NegativeCachingPolicy 字段渲染

系统 MUST 提供 `gcp.gke.definitions.cdnNegativeCachingPolicy` 命名模板，按 `code`、`ttl` 的顺序渲染 `NegativeCachingPolicy` 字段片段；`code` 与 `ttl` 均为可选 integer，接受 int/int64、无小数 float64 或纯整数字符串，缺失、为 `null`、空字符串或仅空白时 MUST 省略；显式 `0` MUST 输出；小数、布尔值与集合 MUST 中断渲染。未定义字段 MUST 忽略；非法类型时 MUST 中断渲染。

#### Scenario: 渲染 code 与 ttl

- **WHEN** 输入提供 `code: 404` 与 `ttl: 120`
- **THEN** 输出包含 `code: 404` 与 `ttl: 120`

### Requirement: SignedUrlKeys 字段渲染

系统 MUST 提供 `gcp.gke.definitions.cdnSignedUrlKeys` 命名模板，按 `keyName`、`keyValue`、`secretName` 的顺序渲染 `SignedUrlKeys` 字段片段；三个字段均为可选 string，缺失、为 `null`、空字符串或仅空白时 MUST 省略，非空时去除首尾空白后输出。未定义字段 MUST 忽略；非法类型时 MUST 中断渲染。

#### Scenario: 渲染完整 SignedUrlKeys

- **WHEN** 输入提供 `keyName`、`keyValue` 与 `secretName`
- **THEN** 输出按上述顺序包含三个字段

### Requirement: ConnectionDraining 字段渲染

系统 MUST 提供 `gcp.gke.definitions.connectionDraining` 命名模板，只渲染 `drainingTimeoutSec` 字段片段。`drainingTimeoutSec`（integer，可选）：接受 int/int64、无小数 float64 或纯整数字符串，取值 0～3600；缺失、为 `null`、空字符串或仅空白时 MUST 省略；显式 `0` MUST 输出；越界、小数或非法类型时 MUST 中断渲染。

#### Scenario: 渲染 drainingTimeoutSec

- **WHEN** 输入提供 `drainingTimeoutSec: 60`
- **THEN** 输出包含 `drainingTimeoutSec: 60`

#### Scenario: 范围越界

- **WHEN** `drainingTimeoutSec` 为 `-1` 或 `3601`
- **THEN** 渲染中断

### Requirement: HealthCheck 字段渲染

系统 MUST 提供 `gcp.gke.definitions.healthCheck` 命名模板，按 `checkIntervalSec`、`healthyThreshold`、`port`、`requestPath`、`timeoutSec`、`type`、`unhealthyThreshold` 的顺序渲染 `HealthCheck` 字段片段。

- `checkIntervalSec`（integer，可选）：接受 int/int64、无小数 float64 或纯整数字符串；缺失、为 `null`、空字符串或仅空白时 MUST 省略；显式 `0` MUST 输出。
- `healthyThreshold`、`unhealthyThreshold`（integer，可选）：接受 int/int64、无小数 float64 或纯整数字符串；缺失、为 `null`、空字符串或仅空白时 MUST 省略；显式 `0` MUST 输出。
- `port`（integer，可选）：1～65535 的端口号，缺失、为 `null`、空字符串或仅空白时 MUST 省略；越界、小数或非法类型时 MUST 中断渲染。
- `requestPath`（string，可选）：非空时去除首尾空白后输出；缺失、为 `null`、空字符串或仅空白时 MUST 省略。
- `timeoutSec`（integer，可选）：接受 int/int64、无小数 float64 或纯整数字符串；缺失、为 `null`、空字符串或仅空白时 MUST 省略；显式 `0` MUST 输出；`checkIntervalSec` 缺失时按默认值 5 参与比较，`timeoutSec` 大于生效的 `checkIntervalSec` 时 MUST 中断渲染。
- `type`（string，必填）：枚举 `HTTP`、`HTTP2`、`HTTPS`，大小写不敏感并 MUST 归一化为官方拼写；缺失、为 `null`、空字符串、仅空白或非法时 MUST 中断渲染。

未定义字段 MUST 忽略；非原生格式、字段类型非法或整数字段为小数、布尔值、集合时 MUST 中断渲染。

#### Scenario: 渲染完整 HealthCheck

- **WHEN** 输入提供全部合法字段
- **THEN** 输出按上述顺序包含已提供字段

#### Scenario: type 缺失

- **WHEN** `healthCheck` 对象缺少 `type`
- **THEN** 渲染中断

#### Scenario: type 非法

- **WHEN** `type` 为 `GRPC` 或不在枚举内
- **THEN** 渲染中断

#### Scenario: timeoutSec 大于 checkIntervalSec

- **WHEN** `checkIntervalSec` 为 `5` 且 `timeoutSec` 为 `10`
- **THEN** 渲染中断

#### Scenario: port 越界

- **WHEN** `port` 为 `0` 或 `65536`
- **THEN** 渲染中断

### Requirement: SecurityPolicy 字段渲染

系统 MUST 提供 `gcp.gke.definitions.securityPolicy` 命名模板，只渲染 `name` 字段片段。`name`（string，必填）：缺失、为 `null`、仅空白或非字符串时 MUST 中断渲染；显式空字符串 MUST 渲染为 `name: ""`；其余非空字符串去除首尾空白后输出。未定义字段 MUST 忽略。

#### Scenario: 渲染安全政策名称

- **WHEN** 输入提供 `name: "example-security-policy"`
- **THEN** 输出包含 `name` 字段且值为 `example-security-policy`

#### Scenario: 显式空 name

- **WHEN** `name` 明确提供为空字符串 `""`
- **THEN** 输出包含 `name: ""`，不得省略或按缺失中断

#### Scenario: name 缺失

- **WHEN** `securityPolicy` 对象缺少 `name`
- **THEN** 渲染中断

### Requirement: Logging 字段渲染

系统 MUST 提供 `gcp.gke.definitions.logging` 命名模板，按 `enable`、`sampleRate` 的顺序渲染 `Logging` 字段片段。

- `enable`（boolean，必填）：缺失、为 `null`、空字符串或仅空白时 MUST 中断渲染；显式 `true`/`false` MUST 输出。
- `sampleRate`（number，可选）：0.0～1.0 的原生数值（integer 或 float64）；缺失、为 `null`、空字符串或仅空白时 MUST 省略；显式 `0` MUST 输出；越界、非空字符串、布尔值或集合时 MUST 中断渲染；配置 `sampleRate` 时必须同时设置 `enable: true`，否则 MUST 中断渲染。

未定义字段 MUST 忽略；字段类型非法或非法布尔字符串时 MUST 中断渲染。

#### Scenario: 渲染 enable 与 sampleRate

- **WHEN** 输入提供 `enable: true` 与 `sampleRate: 0.5`
- **THEN** 输出包含 `enable: true` 与 `sampleRate: 0.5`

#### Scenario: sampleRate 未启用 logging

- **WHEN** 配置 `sampleRate` 但 `enable` 不为 `true`
- **THEN** 渲染中断

#### Scenario: sampleRate 越界

- **WHEN** `sampleRate` 为 `-0.1` 或 `1.1`
- **THEN** 渲染中断

### Requirement: IAP 字段渲染

系统 MUST 提供 `gcp.gke.definitions.iap` 命名模板，按 `enabled`、`oauthclientCredentials` 的顺序渲染 `IAP` 字段片段。

- `enabled`（boolean，必填）：缺失、为 `null`、空字符串或仅空白时 MUST 中断渲染；显式 `true`/`false` MUST 输出。
- `oauthclientCredentials`（IAPOauthClientCredentials，可选）：原生对象，按 `IAPOauthClientCredentials 字段渲染` 渲染；缺失、为 `null`、空字符串、仅空白或为空 map 时 MUST 省略；显式提供时委托子模板，子模板返回空内容时 MUST 省略该字段。

未定义字段 MUST 忽略；字段类型非法或非法布尔字符串时 MUST 中断渲染。

#### Scenario: 渲染自定义 OAuth 客户端

- **WHEN** 输入提供 `enabled: true` 与 `oauthclientCredentials.secretName`
- **THEN** 输出包含 `enabled: true` 与 `oauthclientCredentials`

#### Scenario: 渲染 Google 管理 OAuth 客户端

- **WHEN** 输入仅提供 `enabled: true`
- **THEN** 输出仅包含 `enabled: true`

#### Scenario: enabled 缺失

- **WHEN** `iap` 对象存在但缺少 `enabled`
- **THEN** 渲染中断

### Requirement: IAPOauthClientCredentials 字段渲染

系统 MUST 提供 `gcp.gke.definitions.iapOauthClientCredentials` 命名模板，只渲染必填 `secretName` 字段片段。`secretName`（string，必填）：缺失、为 `null`、空白或非字符串时 MUST 中断渲染；非空时去除首尾空白后输出。未定义字段 MUST 忽略。

#### Scenario: 渲染 secretName

- **WHEN** 输入提供 `secretName: my-secret`
- **THEN** 输出包含 `secretName` 字段且值为 `my-secret`

#### Scenario: secretName 缺失

- **WHEN** `oauthclientCredentials` 对象缺少 `secretName`
- **THEN** 渲染中断

### Requirement: SessionAffinity 字段渲染

系统 MUST 提供 `gcp.gke.definitions.sessionAffinity` 命名模板，按 `affinityCookieTtlSec`、`affinityType` 的顺序渲染 `SessionAffinity` 字段片段。

- `affinityCookieTtlSec`（integer，可选）：接受 int/int64、无小数 float64 或纯整数字符串；缺失、为 `null`、空字符串或仅空白时 MUST 省略；显式 `0` MUST 输出；用于 `GENERATED_COOKIE` 时设置 Cookie 保持活动时间。
- `affinityType`（string，必填）：枚举 `CLIENT_IP`、`GENERATED_COOKIE`，大小写不敏感并 MUST 归一化为官方拼写；缺失、为 `null`、空字符串、仅空白或非法时 MUST 中断渲染。

未定义字段 MUST 忽略；非原生格式或字段类型非法时 MUST 中断渲染。

#### Scenario: 客户端 IP 亲和性

- **WHEN** 输入仅提供 `affinityType: CLIENT_IP`
- **THEN** 输出仅包含 `affinityType` 字段且值为 `CLIENT_IP`

#### Scenario: 生成的 Cookie 亲和性

- **WHEN** 输入提供 `affinityType: GENERATED_COOKIE` 与 `affinityCookieTtlSec: 50`
- **THEN** 输出包含 `affinityCookieTtlSec: 50` 与 `affinityType: GENERATED_COOKIE`

#### Scenario: affinityType 非法

- **WHEN** `affinityType` 不在枚举内
- **THEN** 渲染中断

### Requirement: CustomRequestHeaders 字段渲染

系统 MUST 提供 `gcp.gke.definitions.customRequestHeaders` 命名模板，只渲染必填 `headers` 字段片段。`headers`（string array，必填）：非空字符串数组，逐项去除首尾空白后 MUST 匹配 `<header-name>:<header-value>`，其中首个 `:` 前的 header 名称与之后的 header 值均 MUST 非空；缺失、为 `null`、空字符串、非数组、为空数组、含非字符串元素或格式非法时 MUST 中断渲染；数组 MUST 保持输入顺序。

#### Scenario: 渲染请求标头

- **WHEN** 输入提供三个合法请求标头
- **THEN** 输出 `headers` 数组，顺序与输入一致

#### Scenario: headers 缺失或为空

- **WHEN** `headers` 缺失、为 `null`、为空数组或包含非字符串元素
- **THEN** 渲染中断

### Requirement: CustomResponseHeaders 字段渲染

系统 MUST 提供 `gcp.gke.definitions.customResponseHeaders` 命名模板，只渲染必填 `headers` 字段片段。`headers`（string array，必填）：非空字符串数组，逐项去除首尾空白后 MUST 匹配 `<header-name>:<header-value>`，其中首个 `:` 前的 header 名称与之后的 header 值均 MUST 非空；缺失、为 `null`、空字符串、非数组、为空数组、含非字符串元素或格式非法时 MUST 中断渲染；数组 MUST 保持输入顺序。

#### Scenario: 渲染响应标头

- **WHEN** 输入提供 `Strict-Transport-Security: max-age=28800; includeSubDomains`
- **THEN** 输出 `headers` 数组包含该标头

#### Scenario: headers 缺失或为空

- **WHEN** `headers` 缺失、为 `null`、为空数组或包含非字符串元素
- **THEN** 渲染中断

### Requirement: ManagedCertificate 资源渲染

系统 MUST 提供 `gcp.gke.managedCertificate.managedCertificate` 命名模板，渲染 `networking.gke.io/v1` 的 `ManagedCertificate` 资源。输出 MUST 按 `apiVersion`、`kind`、`metadata`、`spec` 的顺序排列：`apiVersion` MUST 固定为 `networking.gke.io/v1`，`kind` MUST 固定为 `ManagedCertificate`，`metadata` MUST 委托 `definitions.objectMeta` 按共享 ObjectMeta 规则输出命名空间级资源元数据，`spec` MUST 按 `ManagedCertificateSpec 字段渲染` 输出。输入 MUST 为与 `metadata` 同层的扁平 map，MUST NOT 读取 `metadata`、`spec` 嵌套包装键。输出 MUST NOT 包含 `status`；未定义字段 MUST 被忽略。`metadata` 缺少可用名称、`metadata` 或 `spec` 输出为空或非法 YAML 时 MUST 中断渲染。

#### Scenario: 渲染最小 ManagedCertificate

- **WHEN** 输入包含合法名称与至少一个域名
- **THEN** 输出依次包含 `apiVersion: "networking.gke.io/v1"`、`kind: "ManagedCertificate"`、`metadata` 与 `spec`，且不包含 `status`

#### Scenario: 忽略 status 与未定义字段

- **WHEN** 输入包含 `status` 或任何未定义字段
- **THEN** 渲染成功且输出不包含 `status` 或未定义字段

#### Scenario: metadata 或 spec 非法

- **WHEN** 缺少可用名称或 `domains` 为空
- **THEN** 渲染中断

### Requirement: ManagedCertificateSpec 字段渲染

系统 MUST 提供 `gcp.gke.managedCertificate.managedCertificateSpec` 命名模板，只渲染必填 `domains` 字段片段。`domains`（string array，必填）：非空字符串数组，逐项去除首尾空白，每项 MUST 为完整限定域名（FQDN），即由 `.` 连接的合法域名标签且至少包含一个 `.`；缺失、为 `null`、空字符串、非数组、为空数组、含非字符串元素或非法域名时 MUST 中断渲染；数组 MUST 保持输入顺序。未定义字段 MUST 忽略。

#### Scenario: 渲染 domains

- **WHEN** 输入提供 `domains: [example.com, www.example.com]`
- **THEN** 输出 `domains` 数组，顺序与输入一致

#### Scenario: domains 缺失或为空

- **WHEN** `domains` 缺失、为 `null` 或为空数组
- **THEN** 渲染中断

#### Scenario: 域名非法

- **WHEN** `domains` 包含空字符串、非字符串元素或非法域名
- **THEN** 渲染中断

## 非目标

- 不渲染 Ingress 注解（`networking.gke.io/v1beta1.FrontendConfig`、`cloud.google.com/backend-config`、`networking.gke.io/managed-certificates`）。
- 不实现 [tmp-draft.md](../../../tmp-draft.md) 之外的其他 GCP/GKE 资源模板。
- 不输出 `status`。
- 不强制 `spec` 及嵌套对象字段顺序与官方文档或 [tmp-draft.md](../../../tmp-draft.md) 一致；字段顺序以各 `ADDED Requirements` 显式列出的顺序为准。
