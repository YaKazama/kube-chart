# GCP GKE FrontendConfig / BackendConfig / ManagedCertificate 模板支持设计

## 技术目标

- capability：`gcp.gke.frontendConfig.frontendConfig`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/gcp/GKE/FrontendConfig/_FrontendConfig.tpl`（define `gcp.gke.frontendConfig.frontendConfig`）
- capability：`gcp.gke.frontendConfig.frontendConfigSpec`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/gcp/GKE/FrontendConfig/_FrontendConfigSpec.tpl`（define `gcp.gke.frontendConfig.frontendConfigSpec`）
- capability：`gcp.gke.backendConfig.backendConfig`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/gcp/GKE/BackendConfig/_BackendConfig.tpl`（define `gcp.gke.backendConfig.backendConfig`）
- capability：`gcp.gke.backendConfig.backendConfigSpec`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/gcp/GKE/BackendConfig/_BackendConfigSpec.tpl`（define `gcp.gke.backendConfig.backendConfigSpec`）
- capability：`gcp.gke.managedCertificate.managedCertificate`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/gcp/GKE/ManagedCertificate/_ManagedCertificate.tpl`（define `gcp.gke.managedCertificate.managedCertificate`）
- capability：`gcp.gke.managedCertificate.managedCertificateSpec`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/gcp/GKE/ManagedCertificate/_ManagedCertificateSpec.tpl`（define `gcp.gke.managedCertificate.managedCertificateSpec`）
- capability：`gcp.gke.definitions.redirectToHttps`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/gcp/GKE/Definitions/_RedirectToHttps.tpl`（define `gcp.gke.definitions.redirectToHttps`）
- capability：`gcp.gke.definitions.cdn`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/gcp/GKE/Definitions/_Cdn.tpl`（define `gcp.gke.definitions.cdn`）
- capability：`gcp.gke.definitions.cdnCachePolicy`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/gcp/GKE/Definitions/_CdnCachePolicy.tpl`（define `gcp.gke.definitions.cdnCachePolicy`）
- capability：`gcp.gke.definitions.cdnNegativeCachingPolicy`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/gcp/GKE/Definitions/_CdnNegativeCachingPolicy.tpl`（define `gcp.gke.definitions.cdnNegativeCachingPolicy`）
- capability：`gcp.gke.definitions.cdnSignedUrlKeys`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/gcp/GKE/Definitions/_CdnSignedUrlKeys.tpl`（define `gcp.gke.definitions.cdnSignedUrlKeys`）
- capability：`gcp.gke.definitions.connectionDraining`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/gcp/GKE/Definitions/_ConnectionDraining.tpl`（define `gcp.gke.definitions.connectionDraining`）
- capability：`gcp.gke.definitions.healthCheck`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/gcp/GKE/Definitions/_HealthCheck.tpl`（define `gcp.gke.definitions.healthCheck`）
- capability：`gcp.gke.definitions.securityPolicy`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/gcp/GKE/Definitions/_SecurityPolicy.tpl`（define `gcp.gke.definitions.securityPolicy`）
- capability：`gcp.gke.definitions.logging`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/gcp/GKE/Definitions/_Logging.tpl`（define `gcp.gke.definitions.logging`）
- capability：`gcp.gke.definitions.iap`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/gcp/GKE/Definitions/_Iap.tpl`（define `gcp.gke.definitions.iap`）
- capability：`gcp.gke.definitions.iapOauthClientCredentials`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/gcp/GKE/Definitions/_IapOauthClientCredentials.tpl`（define `gcp.gke.definitions.iapOauthClientCredentials`）
- capability：`gcp.gke.definitions.sessionAffinity`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/gcp/GKE/Definitions/_SessionAffinity.tpl`（define `gcp.gke.definitions.sessionAffinity`）
- capability：`gcp.gke.definitions.customRequestHeaders`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/gcp/GKE/Definitions/_CustomRequestHeaders.tpl`（define `gcp.gke.definitions.customRequestHeaders`）
- capability：`gcp.gke.definitions.customResponseHeaders`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/gcp/GKE/Definitions/_CustomResponseHeaders.tpl`（define `gcp.gke.definitions.customResponseHeaders`）

## 设计决策

### Decision: 模板目录与命名归属

- requirements：`FrontendConfig 资源渲染`、`FrontendConfigSpec 字段渲染`、`BackendConfig 资源渲染`、`BackendConfigSpec 字段渲染`、`ManagedCertificate 资源渲染`、`ManagedCertificateSpec 字段渲染` 及全部 `Definitions` 字段渲染
- choice：资源与 Spec 分别放 `FrontendConfig`、`BackendConfig`、`ManagedCertificate` 子目录，模板名 `gcp.gke.<资源>.<能力>`；共享结构放 `Definitions`，模板名 `gcp.gke.definitions.<能力>`。
- rationale：draft 已确认的目录与命名；继承 `cloud/<Provider>` 的小写厂商段规则。

### Decision: 顶层资源与扁平输入

- requirements：`FrontendConfig 资源渲染`、`BackendConfig 资源渲染`、`ManagedCertificate 资源渲染`
- choice：固定输出 `apiVersion` 与 `kind`，设置 `_kind`/`_rkind` 并移除 `_pkind`，委托 `definitions.objectMeta` 与对应 Spec 模板；Spec 字段与 `metadata` 同层，不读取 `metadata`/`spec` 包装键。
- rationale：遵循仓库顶层资源模板的扁平上下文与身份键约定；三个资源均为命名空间级资源。

### Decision: 顶层 spec 必填输出

- requirements：`FrontendConfig 资源渲染`、`BackendConfig 资源渲染`、`ManagedCertificate 资源渲染`
- choice：Spec 子模板返回空内容或非法 YAML 时 `fail`，不省略 `spec`；`metadata` 返回空内容、缺少 `name` 或非法 YAML 时 `fail`。
- rationale：draft 要求资源模板输出 `apiVersion`、`kind`、`metadata`、`spec`，未定义资源级空 `spec` 省略行为。

### Decision: Spec 透传与可选对象委托

- requirements：`FrontendConfigSpec 字段渲染`、`BackendConfigSpec 字段渲染`、`RedirectToHttps 字段渲染`、`CDN 字段渲染`、`CachePolicy 字段渲染`、`NegativeCachingPolicy 字段渲染`、`SignedUrlKeys 字段渲染`、`ConnectionDraining 字段渲染`、`HealthCheck 字段渲染`、`SecurityPolicy 字段渲染`、`Logging 字段渲染`、`IAP 字段渲染`、`IAPOauthClientCredentials 字段渲染`、`SessionAffinity 字段渲染`、`CustomRequestHeaders 字段渲染`、`CustomResponseHeaders 字段渲染`
- choice：Spec 经 `base.get` 读取可选对象并解析为原生 map 后委托子模板；缺失、`null`、空串、仅空白或空 map 时省略；非 map 中断；子模板空输出时省略该字段。
- rationale：draft 要求原生扁平输入且不提供字符串简写；可选字段空值与空输出省略遵循现行规则。

### Decision: 对象字段渲染顺序

- requirements：全部字段渲染 Requirement
- choice：各结构模板按 spec 显式字段顺序（字典序）逐字段渲染；Spec 与嵌套对象经 `fromYaml` 恢复后由 `base.map`/`toYamlPretty` 输出，map 字段按 key 字典序、数组按元素顺序；不要求与 tmp-draft.md 一致。
- rationale：draft 要求字段顺序以 Helm 渲染函数结果为准；`base.map` 与 `toYamlPretty` 输出字典序。

### Decision: 必填与可选字段语义

- requirements：全部字段渲染 Requirement
- choice：必填 boolean 经 `base.scalar.bool` 归一化，缺失、`null`、空串或仅空白时 `fail`；显式 `false` 输出；必填 string 缺失、为空串或仅空白时 `fail`；可选字段缺失、`null`、空串或仅空白时省略；整数显式 `0` 输出；`securityPolicy.name` 显式空串按字面键识别并输出 `""`。
- rationale：遵循仓库 boolean、可选字段空值与显式空值语义规则。

### Decision: 枚举归一化与整数校验

- requirements：`RedirectToHttps 字段渲染`、`CDN 字段渲染`、`ConnectionDraining 字段渲染`、`HealthCheck 字段渲染`、`SessionAffinity 字段渲染`
- choice：枚举字段先 `base.string.normalize` 再 `base.string.enum` 做大小写不敏感归一化，最终由 `base.field` 允许值列表终检；整数字段经 `base.scalar.int` 后按需用 `base.int.range` 或 `base.port` 校验，拒绝小数；可选字段仅空白时在调用前省略。
- rationale：复用既有枚举归一化与整数校验能力，并在字段层补齐空白省略边界。

### Decision: CDN 与 IAP 互斥校验

- requirements：`BackendConfigSpec 字段渲染`
- choice：仅在 `cdn.enabled` 与 `iap.enabled` 解析结果同为 `true` 时 `fail`；任一为 `false` 或缺失不视为冲突。
- rationale：draft 已确认以两者同时为 `true` 作为中断条件。

### Decision: 健康检查跨字段约束

- requirements：`HealthCheck 字段渲染`
- choice：`checkIntervalSec` 缺失时按文档默认值 `5` 参与比较；`timeoutSec` 大于生效的 `checkIntervalSec` 时 `fail`；`port` 按 1～65535 校验。
- rationale：draft 要求 `timeoutSec <= checkIntervalSec`；缺失时采用文档默认值避免漏判。

### Decision: 查询字符串黑名单与白名单互斥

- requirements：`CachePolicy 字段渲染`
- choice：`queryStringBlacklist` 与 `queryStringWhitelist` 解析为非空数组时视为已设置；两者同时非空时 `fail`；空数组按未设置省略。
- rationale：draft 要求二者二选一；空集合规则沿用仓库可选集合约定。

### Decision: 日志采样率约束

- requirements：`Logging 字段渲染`
- choice：`sampleRate` 接受原生 int/float64 并要求位于 [0.0, 1.0]；配置时必须同时 `enable: true`，否则 `fail`；输出保留原始数值。
- rationale：draft 已确认严格校验与 `enable` 联动要求。

### Decision: 请求与响应标头校验

- requirements：`CustomRequestHeaders 字段渲染`、`CustomResponseHeaders 字段渲染`
- choice：`headers` 为非空 string 数组，逐项 trim 后按首个 `:` 拆分并要求名称与值均非空；非法元素、空数组、非数组或缺失时 `fail`；保持输入顺序输出。
- rationale：draft 声明格式 `header-name:header-value`；用拆分校验而非新增常量避免改动 `base.env`。

### Decision: ManagedCertificate 域名校验

- requirements：`ManagedCertificateSpec 字段渲染`
- choice：`domains` 为非空 string 数组，逐项 trim 后按 `.` 连接标签校验，至少包含一个 `.` 且每段为合法 DNS 标签；非法元素、空数组、非数组或缺失时 `fail`；保持输入顺序输出。
- rationale：draft 要求 FQDN；复用 `base.env` 的 `NET.DOMAIN_NAME` 校验标签并以 `.` 判断 FQDN，无需新增常量。

## 依赖契约

### Dependency: `definitions.objectMeta`

- 契约引用：`templates/api-resources/Definitions/_ObjectMeta.tpl` 的 `definitions.objectMeta` 整体契约；调用前写入 `_kind`/`_rkind` 为 `FrontendConfig`、`BackendConfig` 或 `ManagedCertificate` 并移除 `_pkind`，输出命名空间级资源元数据。

### Dependency: `base.get`

- 契约引用：`openspec/references/core-capabilities.md` 的 `base.get` 契约（`templates/base/_get.tpl`）；必填字段传 `required=true`，可选字段使用默认模式。
- 适配：`base.get` 将显式空字符串视为未命中；`securityPolicy.name` 的显式空字符串须在该结构层按字面键保留。

### Dependency: `base.field`

- 契约引用：`openspec/references/core-capabilities.md` 的 `base.field` 契约（`templates/base/_field.tpl`）；按字段类型选择 `base.rawString`、`base.map`、`base.slice`、`base.int`、`base.bool`。

### Dependency: `base.string.normalize` 与 `base.string.enum`

- 契约引用：`openspec/references/core-capabilities.md` 的 YAML 标量归一化与枚举归一化（`templates/base/_convert.tpl`）；用于字符串解码与枚举官方拼写，字段层负责 trim 与空值判定。

### Dependency: `base.scalar.int`、`base.scalar.bool`、`base.int`、`base.bool`、`base.int.range`、`base.port`、`base.scalar`

- 契约引用：`openspec/references/core-capabilities.md` 的 YAML 标量归一化，以及 `templates/base/_scalar.tpl`、`templates/base/_types.tpl`、`templates/base/_validate.tpl` 对应 define 的模板契约；用于整数、布尔与浮点字段的归一化、范围/端口校验与渲染。
- 适配：`base.scalar.int` 对仅空白字符串中断；规格要求空白省略的可选整数字段须在字段层调用前判空。

### Dependency: `base.map`、`base.slice`、`base.rawString`、`base.string.empty`

- 契约引用：`templates/base/_types.tpl`、`templates/base/_convert.tpl` 对应 define 的模板契约；作为 `base.field` 的渲染模板输出 map、array 与字符串，`base.string.empty` 用于 `securityPolicy.name` 显式空串。
- 适配：`base.map` 经 `toYamlPretty` 输出字典序，`base.slice` 保持元素顺序；规格字段顺序以该输出为准。

### Dependency: `base.isFromYamlError` 与 `base.isFromYamlArrayError`

- 契约引用：`openspec/references/core-capabilities.md` 的 YAML 解析保护（`templates/base/_convert.tpl`）；校验子模板输出与数组恢复。

### Dependency: `base.env`

- 契约引用：`templates/base/_env.tpl` 的 `base.env` 契约；仅使用 `NET.DOMAIN_NAME` 校验 `ManagedCertificate.spec.domains`，不新增常量键。

### Dependency: `gcp.gke.definitions.redirectToHttps`

- availability：unavailable
- source：无
- operation：add
- input：原生 RedirectToHttps 对象 map，含必填 `enabled` 与可选 `responseCodeName`。
- output：按 `enabled`、`responseCodeName` 顺序的 YAML 字段片段；`enabled` 缺失或 `responseCodeName` 非法枚举时中断。
- ownership：本 change 负责 `RedirectToHttps` 字段校验与渲染。

### Dependency: `gcp.gke.definitions.cdn`

- availability：unavailable
- source：无
- operation：add
- input：原生 CDN 对象 map，含必填 `enabled` 与可选缓存策略、TTL、负缓存、签名 URL 等字段。
- output：YAML 字段片段（字段顺序见 `CDN 字段渲染`）；`enabled` 缺失、枚举或整数非法时中断。
- ownership：本 change 负责 `CDN` 字段校验与渲染，并委托子结构模板。

### Dependency: `gcp.gke.definitions.cdnCachePolicy`

- availability：unavailable
- source：无
- operation：add
- input：原生 CachePolicy 对象 map，可选 `includeHost`、`includeProtocol`、`includeQueryString`、`queryStringBlacklist`、`queryStringWhitelist`。
- output：YAML 字段片段（字段顺序见 `CachePolicy 字段渲染`）；黑名单与白名单同时非空时中断。
- ownership：本 change 负责 `CachePolicy` 字段校验与渲染。

### Dependency: `gcp.gke.definitions.cdnNegativeCachingPolicy`

- availability：unavailable
- source：无
- operation：add
- input：原生 NegativeCachingPolicy 对象 map，可选 `code`、`ttl`。
- output：按 `code`、`ttl` 顺序的 YAML 字段片段；非法整数时中断。
- ownership：本 change 负责 `NegativeCachingPolicy` 字段校验与渲染。

### Dependency: `gcp.gke.definitions.cdnSignedUrlKeys`

- availability：unavailable
- source：无
- operation：add
- input：原生 SignedUrlKeys 对象 map，可选 `keyName`、`keyValue`、`secretName`。
- output：按 `keyName`、`keyValue`、`secretName` 顺序的 YAML 字段片段。
- ownership：本 change 负责 `SignedUrlKeys` 字段校验与渲染。

### Dependency: `gcp.gke.definitions.connectionDraining`

- availability：unavailable
- source：无
- operation：add
- input：原生 ConnectionDraining 对象 map，可选 `drainingTimeoutSec`。
- output：`drainingTimeoutSec` 字段片段；范围 0～3600，越界时中断。
- ownership：本 change 负责 `ConnectionDraining` 字段校验与渲染。

### Dependency: `gcp.gke.definitions.healthCheck`

- availability：unavailable
- source：无
- operation：add
- input：原生 HealthCheck 对象 map，必填 `type` 与可选探测字段。
- output：YAML 字段片段（字段顺序见 `HealthCheck 字段渲染`）；`type` 缺失、枚举非法、端口越界或 `timeoutSec` 超限时中断。
- ownership：本 change 负责 `HealthCheck` 字段校验与渲染。

### Dependency: `gcp.gke.definitions.securityPolicy`

- availability：unavailable
- source：无
- operation：add
- input：原生 SecurityPolicy 对象 map，必填 `name`。
- output：`name` 字段片段；显式空串输出 `""`；缺失或非字符串时中断。
- ownership：本 change 负责 `SecurityPolicy` 字段校验与渲染。

### Dependency: `gcp.gke.definitions.logging`

- availability：unavailable
- source：无
- operation：add
- input：原生 Logging 对象 map，必填 `enable` 与可选 `sampleRate`。
- output：按 `enable`、`sampleRate` 顺序的 YAML 字段片段；`sampleRate` 越界或 `enable` 不为 `true` 时中断。
- ownership：本 change 负责 `Logging` 字段校验与渲染。

### Dependency: `gcp.gke.definitions.iap`

- availability：unavailable
- source：无
- operation：add
- input：原生 IAP 对象 map，必填 `enabled` 与可选 `oauthclientCredentials`。
- output：按 `enabled`、`oauthclientCredentials` 顺序的 YAML 字段片段；`enabled` 缺失时中断。
- ownership：本 change 负责 `IAP` 字段校验与渲染并委托 `iapOauthClientCredentials`。

### Dependency: `gcp.gke.definitions.iapOauthClientCredentials`

- availability：unavailable
- source：无
- operation：add
- input：原生 IAPOauthClientCredentials 对象 map，必填 `secretName`。
- output：`secretName` 字段片段；缺失、为 `null` 或空白时中断。
- ownership：本 change 负责 `IAPOauthClientCredentials` 字段校验与渲染。

### Dependency: `gcp.gke.definitions.sessionAffinity`

- availability：unavailable
- source：无
- operation：add
- input：原生 SessionAffinity 对象 map，必填 `affinityType` 与可选 `affinityCookieTtlSec`。
- output：YAML 字段片段（字段顺序见 `SessionAffinity 字段渲染`）；枚举非法或整数非法时中断。
- ownership：本 change 负责 `SessionAffinity` 字段校验与渲染。

### Dependency: `gcp.gke.definitions.customRequestHeaders`

- availability：unavailable
- source：无
- operation：add
- input：原生 CustomRequestHeaders 对象 map，必填 `headers`。
- output：`headers` 字段片段；缺失、空数组、元素非字符串或格式非法时中断。
- ownership：本 change 负责 `CustomRequestHeaders` 字段校验与渲染。

### Dependency: `gcp.gke.definitions.customResponseHeaders`

- availability：unavailable
- source：无
- operation：add
- input：原生 CustomResponseHeaders 对象 map，必填 `headers`。
- output：`headers` 字段片段；缺失、空数组、元素非字符串或格式非法时中断。
- ownership：本 change 负责 `CustomResponseHeaders` 字段校验与渲染。

### Dependency: `gcp.gke.frontendConfig.frontendConfigSpec`

- availability：unavailable
- source：无
- operation：add
- input：与 ObjectMeta 字段同层的 map，可包含 `sslPolicy`、`redirectToHttps`。
- output：YAML 字段片段（字段顺序见 `FrontendConfigSpec 字段渲染`）；全部字段不生效时为空输出。
- ownership：本 change 负责 `spec` 字段边界并委托 `redirectToHttps`。

### Dependency: `gcp.gke.backendConfig.backendConfigSpec`

- availability：unavailable
- source：无
- operation：add
- input：与 ObjectMeta 字段同层的 map，可包含 BackendConfigSpec 全部字段。
- output：YAML 字段片段（字段顺序见 `BackendConfigSpec 字段渲染`）；`cdn.enabled` 与 `iap.enabled` 同为 `true` 时中断。
- ownership：本 change 负责 `spec` 字段边界并委托各子结构模板。

### Dependency: `gcp.gke.managedCertificate.managedCertificateSpec`

- availability：unavailable
- source：无
- operation：add
- input：与 ObjectMeta 字段同层的 map，含必填 `domains`。
- output：`domains` 字段片段；缺失或非法域名时中断。
- ownership：本 change 负责 `spec` 字段边界并校验 FQDN 数组。

### Dependency: `gcp.gke.frontendConfig.frontendConfig`

- availability：unavailable
- source：无
- operation：add
- input：可写 map 上下文，含 ObjectMeta 字段与 FrontendConfigSpec 字段。
- output：包含 `apiVersion`、`kind`、`metadata`、`spec` 的 FrontendConfig YAML 字符串。
- ownership：本 change 负责固定资源身份、顶层字段顺序与 `status` 排除。

### Dependency: `gcp.gke.backendConfig.backendConfig`

- availability：unavailable
- source：无
- operation：add
- input：可写 map 上下文，含 ObjectMeta 字段与 BackendConfigSpec 字段。
- output：包含 `apiVersion`、`kind`、`metadata`、`spec` 的 BackendConfig YAML 字符串。
- ownership：本 change 负责固定资源身份、顶层字段顺序与 `status` 排除。

### Dependency: `gcp.gke.managedCertificate.managedCertificate`

- availability：unavailable
- source：无
- operation：add
- input：可写 map 上下文，含 ObjectMeta 字段与 `domains`。
- output：包含 `apiVersion`、`kind`、`metadata`、`spec` 的 ManagedCertificate YAML 字符串。
- ownership：本 change 负责固定资源身份、顶层字段顺序与 `status` 排除。

## 代码边界

### `templates/cloud/gcp/GKE/FrontendConfig/_FrontendConfig.tpl`

- access：write
- operations：`add` `gcp.gke.frontendConfig.frontendConfig`
- writable-scopes：整文件（新建）

### `templates/cloud/gcp/GKE/FrontendConfig/_FrontendConfigSpec.tpl`

- access：write
- operations：`add` `gcp.gke.frontendConfig.frontendConfigSpec`
- writable-scopes：整文件（新建）

### `templates/cloud/gcp/GKE/BackendConfig/_BackendConfig.tpl`

- access：write
- operations：`add` `gcp.gke.backendConfig.backendConfig`
- writable-scopes：整文件（新建）

### `templates/cloud/gcp/GKE/BackendConfig/_BackendConfigSpec.tpl`

- access：write
- operations：`add` `gcp.gke.backendConfig.backendConfigSpec`
- writable-scopes：整文件（新建）

### `templates/cloud/gcp/GKE/ManagedCertificate/_ManagedCertificate.tpl`

- access：write
- operations：`add` `gcp.gke.managedCertificate.managedCertificate`
- writable-scopes：整文件（新建）

### `templates/cloud/gcp/GKE/ManagedCertificate/_ManagedCertificateSpec.tpl`

- access：write
- operations：`add` `gcp.gke.managedCertificate.managedCertificateSpec`
- writable-scopes：整文件（新建）

### `templates/cloud/gcp/GKE/Definitions/_RedirectToHttps.tpl`

- access：write
- operations：`add` `gcp.gke.definitions.redirectToHttps`
- writable-scopes：整文件（新建）

### `templates/cloud/gcp/GKE/Definitions/_Cdn.tpl`

- access：write
- operations：`add` `gcp.gke.definitions.cdn`
- writable-scopes：整文件（新建）

### `templates/cloud/gcp/GKE/Definitions/_CdnCachePolicy.tpl`

- access：write
- operations：`add` `gcp.gke.definitions.cdnCachePolicy`
- writable-scopes：整文件（新建）

### `templates/cloud/gcp/GKE/Definitions/_CdnNegativeCachingPolicy.tpl`

- access：write
- operations：`add` `gcp.gke.definitions.cdnNegativeCachingPolicy`
- writable-scopes：整文件（新建）

### `templates/cloud/gcp/GKE/Definitions/_CdnSignedUrlKeys.tpl`

- access：write
- operations：`add` `gcp.gke.definitions.cdnSignedUrlKeys`
- writable-scopes：整文件（新建）

### `templates/cloud/gcp/GKE/Definitions/_ConnectionDraining.tpl`

- access：write
- operations：`add` `gcp.gke.definitions.connectionDraining`
- writable-scopes：整文件（新建）

### `templates/cloud/gcp/GKE/Definitions/_HealthCheck.tpl`

- access：write
- operations：`add` `gcp.gke.definitions.healthCheck`
- writable-scopes：整文件（新建）

### `templates/cloud/gcp/GKE/Definitions/_SecurityPolicy.tpl`

- access：write
- operations：`add` `gcp.gke.definitions.securityPolicy`
- writable-scopes：整文件（新建）

### `templates/cloud/gcp/GKE/Definitions/_Logging.tpl`

- access：write
- operations：`add` `gcp.gke.definitions.logging`
- writable-scopes：整文件（新建）

### `templates/cloud/gcp/GKE/Definitions/_Iap.tpl`

- access：write
- operations：`add` `gcp.gke.definitions.iap`
- writable-scopes：整文件（新建）

### `templates/cloud/gcp/GKE/Definitions/_IapOauthClientCredentials.tpl`

- access：write
- operations：`add` `gcp.gke.definitions.iapOauthClientCredentials`
- writable-scopes：整文件（新建）

### `templates/cloud/gcp/GKE/Definitions/_SessionAffinity.tpl`

- access：write
- operations：`add` `gcp.gke.definitions.sessionAffinity`
- writable-scopes：整文件（新建）

### `templates/cloud/gcp/GKE/Definitions/_CustomRequestHeaders.tpl`

- access：write
- operations：`add` `gcp.gke.definitions.customRequestHeaders`
- writable-scopes：整文件（新建）

### `templates/cloud/gcp/GKE/Definitions/_CustomResponseHeaders.tpl`

- access：write
- operations：`add` `gcp.gke.definitions.customResponseHeaders`
- writable-scopes：整文件（新建）

## 验证设计

- 真实依赖：复用本 Chart 现有 `definitions.objectMeta`、`base.*` 正式模板与 `base.env` 常量；在 `/tmp/sd-kube-chart/cloud-gcp-gke` 的最小 application Chart 中装载本 library Chart 与 values，不创建模板替身。
- 最小有效场景：`helm template` 分别渲染 FrontendConfig（仅 `sslPolicy`）、BackendConfig（仅 `timeoutSec`）、ManagedCertificate（单个域名），断言顶层顺序为 `apiVersion`、`kind`、`metadata`、`spec`，`spec` 及嵌套对象字段按字典序，不补全默认值且不含 `status`。
- 较完整有效场景：覆盖三个资源全部字段、枚举大小写归一化、显式 `false`/`0`、`securityPolicy.name: ""`、可选字段 `null`/空字符串/仅空白省略、`GENERATED_COOKIE`、`sampleRate: 0.5`、自定义与 Google 管理 OAuth 客户端、多域名列表与 `namespace`/`labels`/`annotations`。
- 关键失败场景：覆盖必填缺失或空白（`redirectToHttps.enabled`、`cdn.enabled`、`healthCheck.type`、`securityPolicy.name`、`logging.enable`、`iap.enabled`、`iap.oauthclientCredentials.secretName`、`sessionAffinity.affinityType`、`headers`、`domains`）、枚举非法、`drainingTimeoutSec` 与 `port` 越界、`timeoutSec` 超限、`sampleRate` 越界或未启用、黑名单与白名单冲突、`cdn.enabled` 与 `iap.enabled` 同为 `true`、非原生类型与数组元素非法；断言非零退出且错误指向对应字段。
