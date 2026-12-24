---
change-id: cloud-gcp-gke
updated_at: "2026-12-24T05:22:18Z"
---

# GCP GKE FrontendConfig / BackendConfig / ManagedCertificate 模板支持

## 目标

- 为 library Chart 提供 GCP GKE 的 `FrontendConfig`、`BackendConfig`、`ManagedCertificate` 原生资源模板支持。
- 输出覆盖 [tmp-draft.md](../../../tmp-draft.md) 中的三个完整 YAML 示例及字段标注。
- 模板文件按 [AGENTS.md](../../../AGENTS.md) 与 `templates/cloud/gcp/GKE/` 既有目录划分落到 `templates/cloud/gcp/GKE/` 下。

## 需求

- 模板名从 `gcp` 开始并包含目录层级段，文件与 `define` 名对应：
  - `templates/cloud/gcp/GKE/FrontendConfig/_FrontendConfig.tpl` → `gcp.gke.frontendConfig.frontendConfig`、`_FrontendConfigSpec.tpl` → `gcp.gke.frontendConfig.frontendConfigSpec`。
  - `templates/cloud/gcp/GKE/BackendConfig/_BackendConfig.tpl` → `gcp.gke.backendConfig.backendConfig`、`_BackendConfigSpec.tpl` → `gcp.gke.backendConfig.backendConfigSpec`。
  - `templates/cloud/gcp/GKE/ManagedCertificate/_ManagedCertificate.tpl` → `gcp.gke.managedCertificate.managedCertificate`、`_ManagedCertificateSpec.tpl` → `gcp.gke.managedCertificate.managedCertificateSpec`。
  - `templates/cloud/gcp/GKE/Definitions/` 承载可跨资源复用的结构：`_Cdn.tpl` → `gcp.gke.definitions.cdn`、`_CdnCachePolicy.tpl` → `gcp.gke.definitions.cdnCachePolicy`、`_CdnNegativeCachingPolicy.tpl` → `gcp.gke.definitions.cdnNegativeCachingPolicy`、`_CdnSignedUrlKeys.tpl` → `gcp.gke.definitions.cdnSignedUrlKeys`、`_ConnectionDraining.tpl` → `gcp.gke.definitions.connectionDraining`、`_HealthCheck.tpl` → `gcp.gke.definitions.healthCheck`、`_SecurityPolicy.tpl` → `gcp.gke.definitions.securityPolicy`、`_Logging.tpl` → `gcp.gke.definitions.logging`、`_Iap.tpl` → `gcp.gke.definitions.iap`、`_IapOauthClientCredentials.tpl` → `gcp.gke.definitions.iapOauthClientCredentials`、`_SessionAffinity.tpl` → `gcp.gke.definitions.sessionAffinity`、`_CustomRequestHeaders.tpl` → `gcp.gke.definitions.customRequestHeaders`、`_CustomResponseHeaders.tpl` → `gcp.gke.definitions.customResponseHeaders`、`_RedirectToHttps.tpl` → `gcp.gke.definitions.redirectToHttps`。
- 只接受原生格式输入，不提供字符串简写。
- 模板只渲染资源本体：`apiVersion`、`kind`、`metadata`、`spec`，不渲染 `status`；最终渲染（含缩进、引号与字段顺序）以 `toYamlPretty` / `toYaml` / `mustToYaml` 等 Helm 函数的结果为准，不强制与 [tmp-draft.md](../../../tmp-draft.md) 字段顺序一致。
- `metadata` 复用 `definitions.objectMeta`。
- 字段必填/可选、默认值与版本约束以 [tmp-draft.md](../../../tmp-draft.md) 标注为准。
- 字段校验严格程度：枚举、范围与互斥约束均按文档明文中断渲染：
  - `redirectToHttps.responseCodeName` 枚举：`MOVED_PERMANENTLY_DEFAULT`、`FOUND`、`SEE_OTHER`、`TEMPORARY_REDIRECT`、`PERMANENT_REDIRECT`。
  - `healthCheck.type` 必填，枚举：`HTTP`、`HTTP2`、`HTTPS`。
  - `connectionDraining.drainingTimeoutSec` 范围 0～3600。
  - `sessionAffinity.affinityType` 枚举：`CLIENT_IP`、`GENERATED_COOKIE`。
  - `cdn.cacheMode` 枚举：`CACHE_ALL_STATIC`、`USE_ORIGIN_HEADERS`、`FORCE_CACHE_ALL`。
  - `logging.sampleRate` 范围 0.0～1.0；配置 `sampleRate` 时必须同时设置 `enable: true`，否则中断渲染。
  - `cdn.cachePolicy.queryStringBlacklist` 与 `queryStringWhitelist` 二选一，同时设置时中断。
  - `cdn.enabled` 与 `iap.enabled` 同时为 `true` 时中断。
  - `healthCheck.timeoutSec` 必须小于或等于 `checkIntervalSec`，违反时中断。
- 显式 null 与空值语义：可选字段的 null、空字符串或仅空白视为未设置并省略；显式 `false` 与 `0` 按语义输出；`securityPolicy.name` 显式空字符串按文档语义输出 `""`；可选集合的显式空集合按 [helm-templates](../../rules/helm-templates.md) 规则按未设置省略。

## 期望输入格式

- 只接受原生格式。
- 资源模板入参为与 `metadata` 同层的 map，`spec` 字段与 `metadata` 字段同层扁平输入，不读取 `spec` 或 `metadata` 嵌套包装键；不提供 `spec` 嵌套输入形态。

## 约束

- 模板命名遵循 [cloud 规则](../../rules/helm-layout/cloud.md)（`<小写厂商>.<能力>`）。
- 模板文件存放在 `templates/cloud/gcp/GKE/` 下，按资源名分子目录，跨资源复用结构放 `Definitions/`。
- `FrontendConfig`、`BackendConfig`、`ManagedCertificate` 均为命名空间级资源。
- 最终渲染以 `toYamlPretty` / `toYaml` / `mustToYaml` 等 Helm 函数的结果为准，不再强调与官方文档或 [tmp-draft.md](../../../tmp-draft.md) 的字段顺序一致；仅使用 Helm 内置函数、Go Template、Sprig 与 Helm 特有函数。

## 非目标

- 不处理 Ingress 注解渲染（`networking.gke.io/v1beta1.FrontendConfig`、`cloud.google.com/backend-config`、`networking.gke.io/managed-certificates` 由 Ingress/Service 的 annotations 原样承载）。
- 不实现 [tmp-draft.md](../../../tmp-draft.md) 之外的其他 GCP/GKE 资源模板。
- 不实现或渲染 `status`。

## 验收

- `templates/cloud/gcp/GKE/` 下提供上述模板文件与 `define` 名称。
- 原生输入渲染出的 YAML 可直接解析，字段集合与语义覆盖 [tmp-draft.md](../../../tmp-draft.md)，不含 `status`；字段顺序以 Helm 函数输出为准，不逐项比对文档顺序。
- 必填、枚举、互斥等失败边界按 [tmp-draft.md](../../../tmp-draft.md) 标注中断渲染。

## 开放问题

- 无
