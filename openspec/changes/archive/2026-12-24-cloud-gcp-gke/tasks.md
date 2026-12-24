# GCP GKE FrontendConfig / BackendConfig / ManagedCertificate 模板支持任务

## 实施

- [x] T1 `templates/cloud/gcp/GKE/Definitions/_RedirectToHttps.tpl`：新增 `gcp.gke.definitions.redirectToHttps`，完成必填布尔、枚举归一化与校验。
- [x] T2 `templates/cloud/gcp/GKE/Definitions/_CdnCachePolicy.tpl`：新增 `gcp.gke.definitions.cdnCachePolicy`，完成布尔、字符串数组与黑名单/白名单互斥校验。
- [x] T3 `templates/cloud/gcp/GKE/Definitions/_CdnNegativeCachingPolicy.tpl`：新增 `gcp.gke.definitions.cdnNegativeCachingPolicy`，完成可选整数字段渲染。
- [x] T4 `templates/cloud/gcp/GKE/Definitions/_CdnSignedUrlKeys.tpl`：新增 `gcp.gke.definitions.cdnSignedUrlKeys`，完成可选字符串字段渲染。
- [x] T5 `templates/cloud/gcp/GKE/Definitions/_Cdn.tpl`：新增 `gcp.gke.definitions.cdn`，完成 `enabled`、缓存策略、TTL、负缓存、签名 URL 等字段与枚举校验，并委托三个子结构模板。
- [x] T6 `templates/cloud/gcp/GKE/Definitions/_ConnectionDraining.tpl`：新增 `gcp.gke.definitions.connectionDraining`，完成 `drainingTimeoutSec` 0～3600 范围校验与渲染。
- [x] T7 `templates/cloud/gcp/GKE/Definitions/_HealthCheck.tpl`：新增 `gcp.gke.definitions.healthCheck`，完成探测字段、`type` 必填枚举、端口范围与 `timeoutSec <= 生效 checkIntervalSec` 约束。
- [x] T8 `templates/cloud/gcp/GKE/Definitions/_SecurityPolicy.tpl`：新增 `gcp.gke.definitions.securityPolicy`，完成必填 `name`，显式空字符串渲染为 `""`。
- [x] T9 `templates/cloud/gcp/GKE/Definitions/_Logging.tpl`：新增 `gcp.gke.definitions.logging`，完成必填布尔、采样率范围与 `enable: true` 联动校验。
- [x] T10 `templates/cloud/gcp/GKE/Definitions/_IapOauthClientCredentials.tpl`：新增 `gcp.gke.definitions.iapOauthClientCredentials`，完成必填 `secretName` 渲染。
- [x] T11 `templates/cloud/gcp/GKE/Definitions/_Iap.tpl`：新增 `gcp.gke.definitions.iap`，完成必填布尔并委托 `iapOauthClientCredentials`。
- [x] T12 `templates/cloud/gcp/GKE/Definitions/_SessionAffinity.tpl`：新增 `gcp.gke.definitions.sessionAffinity`，完成必填枚举与可选整数渲染。
- [x] T13 `templates/cloud/gcp/GKE/Definitions/_CustomRequestHeaders.tpl`：新增 `gcp.gke.definitions.customRequestHeaders`，完成必填 `headers` 字符串数组与 `header-name:header-value` 格式校验。
- [x] T14 `templates/cloud/gcp/GKE/Definitions/_CustomResponseHeaders.tpl`：新增 `gcp.gke.definitions.customResponseHeaders`，完成必填 `headers` 字符串数组与 `header-name:header-value` 格式校验。
- [x] T15 `templates/cloud/gcp/GKE/FrontendConfig/_FrontendConfigSpec.tpl`：新增 `gcp.gke.frontendConfig.frontendConfigSpec`，完成字段渲染并委托 `redirectToHttps`。
- [x] T16 `templates/cloud/gcp/GKE/BackendConfig/_BackendConfigSpec.tpl`：新增 `gcp.gke.backendConfig.backendConfigSpec`，完成字段渲染并委托全部子结构模板，校验 `cdn.enabled` 与 `iap.enabled` 互斥。
- [x] T17 `templates/cloud/gcp/GKE/ManagedCertificate/_ManagedCertificateSpec.tpl`：新增 `gcp.gke.managedCertificate.managedCertificateSpec`，完成必填 `domains` FQDN 数组校验与渲染。
- [x] T18 `templates/cloud/gcp/GKE/FrontendConfig/_FrontendConfig.tpl`：新增 `gcp.gke.frontendConfig.frontendConfig`，固定 `apiVersion`/`kind`，设置资源身份，委托 `definitions.objectMeta` 与 `frontendConfigSpec`，排除 `status`。
- [x] T19 `templates/cloud/gcp/GKE/BackendConfig/_BackendConfig.tpl`：新增 `gcp.gke.backendConfig.backendConfig`，固定 `apiVersion`/`kind`，设置资源身份，委托 `definitions.objectMeta` 与 `backendConfigSpec`，排除 `status`。
- [x] T20 `templates/cloud/gcp/GKE/ManagedCertificate/_ManagedCertificate.tpl`：新增 `gcp.gke.managedCertificate.managedCertificate`，固定 `apiVersion`/`kind`，设置资源身份，委托 `definitions.objectMeta` 与 `managedCertificateSpec`，排除 `status`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/cloud-gcp-gke`（`helm template`，真实依赖为本 Chart 正式模板与 `base.env`，fixture 仅为最小 application Chart 与 values）：渲染三个资源的最小有效与较完整输入，断言顶层顺序为 `apiVersion`、`kind`、`metadata`、`spec`，`spec` 及嵌套对象字段按字典序、不逐项比对 tmp-draft 顺序，不补全默认值，显式 `false`/`0`/`""` 输出，可选字段 `null`/空字符串/仅空白与空集合省略，枚举大小写归一化、`sampleRate`、自定义与 Google 管理 OAuth 客户端、多域名与 metadata 字段，且不含 `status`；覆盖各 Requirement 的正常路径。
- [x] V2 `/tmp/sd-kube-chart/cloud-gcp-gke`（`helm template`）：对必填缺失或空白、枚举非法、`drainingTimeoutSec` 与 `port` 越界、`timeoutSec` 大于生效 `checkIntervalSec`、`sampleRate` 越界或未启用、黑名单与白名单冲突、`cdn.enabled` 与 `iap.enabled` 同为 `true`、非原生对象/数组、非法整数/布尔/数组元素/标头格式/域名格式断言渲染失败；覆盖对应 Requirement 的失败边界。
