# Gateway API 模板严格数组校验与上下文别名重构任务

## 实施

- [x] T1 `templates/extensions/gateway-api/Definitions/_BackendTLSPolicyValidation.tpl`：在 `gateway-api.definitions.backendTLSPolicyValidation` 中将 `caCertificateRefs`/`subjectAltNames` 的空白字符串、空对象与 `null` 元素分支改为 `fail`；在 `.normalize` 中对 `@()`、仅空白括号、`subject ()` 及逗号拆分空段直接 `fail`；移除渲染定义顶部 `$validation := .` 别名并直接使用 `.`；同步契约与字段注释。
- [x] T2 `templates/extensions/gateway-api/Definitions/_HTTPHeaderFilter.tpl`：在 `gateway-api.definitions.httpHeaderFilter` 中将 `set`/`add`/`remove` 的空白字符串、空对象与 `null` 元素分支改为 `fail`；移除 `$filter := .` 别名并直接使用 `.`；同步契约与字段注释。
- [x] T3 `templates/extensions/gateway-api/Definitions/_GRPCRouteRule.tpl`：在 `gateway-api.definitions.grpcRouteRule` 中将 `matches`/`filters`/`backendRefs` 的空白字符串、空对象与 `null` 元素分支改为 `fail`；移除 `$rule := .` 别名并直接使用 `.`；同步契约与字段注释。
- [x] T4 `templates/extensions/gateway-api/Definitions/_GRPCRouteMatch.tpl`：在 `gateway-api.definitions.grpcRouteMatch` 中将 `headers` 的空白字符串、空对象与 `null` 元素分支改为 `fail`；移除 `$match := .` 别名并直接使用 `.`；同步契约与字段注释。
- [x] T5 `templates/extensions/gateway-api/Definitions/_GRPCBackendRef.tpl`：在 `gateway-api.definitions.grpcBackendRef` 中将 `filters` 的空白字符串、空对象与 `null` 元素分支改为 `fail`；在 `.normalize` 中将 `filters (...)` 拆分空段由跳过改为 `fail`；移除 `$backendRef := .` 别名并直接使用 `.`；同步契约与注释。
- [x] T6 `templates/extensions/gateway-api/Definitions/_HTTPRequestMirrorFilter.tpl`：移除 `gateway-api.definitions.httpRequestMirrorFilter` 顶部 `$mirror := .` 别名并将字段读取改为直接使用 `.`，不修改 `.normalize` 内局部变量。
- [x] T7 `templates/extensions/gateway-api/Definitions/_ParentReference.tpl`：移除 `gateway-api.definitions.parentReference` 顶部 `$ref := .` 别名并将字段读取改为直接使用 `.`，不修改 `.normalize` 内局部变量。
- [x] T8 `templates/extensions/gateway-api/Definitions/_ParametersReference.tpl`：移除 `gateway-api.definitions.parametersReference` 顶部 `$ref := .` 别名并将字段读取改为直接使用 `.`，不修改 `.normalize` 内局部变量。
- [x] T9 `templates/extensions/gateway-api/Definitions/_GRPCMethodMatch.tpl`：移除 `gateway-api.definitions.grpcMethodMatch` 顶部 `$methodMatch := .` 别名并将字段读取改为直接使用 `.`，不修改 `.normalize` 内局部变量。
- [x] T10 `templates/extensions/gateway-api/Definitions/_SubjectAltName.tpl`：移除 `gateway-api.definitions.subjectAltName` 顶部 `$alt := .` 别名并将字段读取改为直接使用 `.`，不修改 `.normalize` 内局部变量。
- [x] T11 `templates/extensions/gateway-api/Definitions/_BackendRef.tpl`：移除 `gateway-api.definitions.backendRef` 顶部 `$ref := .` 别名并将字段读取改为直接使用 `.`，不修改 `.normalize` 内局部变量。
- [x] T12 `templates/extensions/gateway-api/Definitions/_ReferenceGrantTo.tpl`：移除 `gateway-api.definitions.referenceGrantTo` 顶部 `$ref := .` 别名并将字段读取改为直接使用 `.`。
- [x] T13 `templates/extensions/gateway-api/Definitions/_HTTPHeader.tpl`：移除 `gateway-api.definitions.httpHeader` 顶部 `$header := .` 别名并将字段读取改为直接使用 `.`。
- [x] T14 `templates/extensions/gateway-api/Definitions/_LocalObjectReference.tpl`：移除 `gateway-api.definitions.localObjectReference` 顶部 `$ref := .` 别名并将字段读取改为直接使用 `.`，不修改 `.normalize` 内局部变量。
- [x] T15 `templates/extensions/gateway-api/Definitions/_ReferenceGrantFrom.tpl`：移除 `gateway-api.definitions.referenceGrantFrom` 顶部 `$ref := .` 别名并将字段读取改为直接使用 `.`。
- [x] T16 `templates/extensions/gateway-api/Definitions/_GRPCHeaderMatch.tpl`：移除 `gateway-api.definitions.grpcHeaderMatch` 顶部 `$match := .` 别名并将字段读取改为直接使用 `.`，不修改 `.normalize` 内局部变量。
- [x] T17 `templates/extensions/gateway-api/Definitions/_LocalPolicyTargetReferenceWithSectionName.tpl`：移除 `gateway-api.definitions.localPolicyTargetReferenceWithSectionName` 顶部 `$ref := .` 别名并将字段读取改为直接使用 `.`，不修改 `.normalize` 内局部变量。
- [x] T18 `templates/extensions/gateway-api/Definitions/_SessionPersistence.tpl`：移除 `gateway-api.definitions.sessionPersistence` 顶部 `$sp := .` 别名并将字段读取改为直接使用 `.`，不修改 `.normalize` 内局部变量。
- [x] T19 `templates/extensions/gateway-api/Routing/_GRPCRouteSpec.tpl`：在 `gateway-api.routing.grpcRouteSpec` 中将 `parentRefs`/`rules` 的空白字符串、空对象与 `null` 元素分支改为 `fail`，将 `hostnames` 的 `null` 与空白字符串直接 `fail` 并移除空项清洗；保留 `parentRefs` 选择器去重 `continue`；同步契约与字段注释。
- [x] T20 `templates/extensions/gateway-api/Routing/_TCPRouteSpec.tpl`：在 `gateway-api.routing.tcpRouteSpec` 中将 `parentRefs` 与 `rules[0].backendRefs` 的空白字符串（含规则简写空后端段）、空对象与 `null` 元素分支改为 `fail`；保留 `parentRefs` 选择器去重 `continue`；同步契约与字段注释。
- [x] T21 `templates/extensions/gateway-api/Routing/_TLSRouteSpec.tpl`：在 `gateway-api.routing.tlsRouteSpec` 中将 `parentRefs` 与 `rules[0].backendRefs` 的空白字符串（含规则简写空后端段）、空对象与 `null` 元素分支改为 `fail`，将 `hostnames` 空白字符串直接 `fail` 并移除空项清洗；保留 `parentRefs` 选择器去重 `continue`；同步契约与字段注释。
- [x] T22 `templates/extensions/gateway-api/Routing/_UDPRouteSpec.tpl`：在 `gateway-api.routing.udpRouteSpec` 中将 `parentRefs` 与 `rules[0].backendRefs` 的空白字符串（含规则简写空后端段）、空对象与 `null` 元素分支改为 `fail`；保留 `parentRefs` 选择器去重 `continue`；同步契约与字段注释。
- [x] T23 `templates/extensions/gateway-api/PolicySecurity/_BackendTLSPolicySpec.tpl`：在 `gateway-api.policySecurity.backendTLSPolicySpec` 中将 `targetRefs` 的空白字符串、空对象与 `null` 元素分支改为 `fail`；同步契约与字段注释。
- [x] T24 `templates/extensions/gateway-api/PolicySecurity/_ReferenceGrantSpec.tpl`：在 `gateway-api.policySecurity.referenceGrantSpec` 中将 `from`/`to` 的空白字符串、空对象与 `null` 元素分支改为 `fail`；同步契约与字段注释。

## 验证

- [x] V1 数组元素非法空值：在 `/tmp/sd-kube-chart/refactor-continue-abuse/` 最小 application Chart 中加载真实 `templates/base`、`definitions.objectMeta` 与 `templates/extensions/gateway-api`，按 Requirement `数组元素非法空值统一中断` 渲染仅对象、混合与字符串数组的空白字符串、`{}`、`null` 元素场景，预期全部中断并报告字段路径；验证可选数组缺失/字段级 `null`/空数组省略与必填数组缺失/字段级 `null`/空数组中断；真实依赖为 Chart 内真实模板，无 fixture。
- [x] V2 抽象字符串列表空段：按 Requirement `抽象字符串列表空段直接中断` 验证 Validation 的 `@(...)`/`subject (...)` 空括号与逗号空段、GRPCBackendRef 的 `filters (...)` 空括号与逗号空段、TCP/TLS/UDP 规则简写后端空段均中断；验证合法非空列表与等价原生对象输出一致且既有上限行为不变；真实依赖为 Chart 内真实模板，无 fixture。
- [x] V3 去重与合法输出回归：按 Requirement `parentRefs 重复选择器去重与既有边界保持` 验证重复选择器去重保留首次、默认值等价去重与选择字段组合不一致中断；渲染覆盖 18 处已移除上下文别名模板的合法输入，验证输出与字段顺序保持不变；真实依赖为 Chart 内真实模板，无 fixture。
- [x] V4 静态核查：运行 `rg -n "continue" templates/extensions/gateway-api` 确认仅剩 4 处 `parentRefs` 重复选择器跳过；运行 `rg -n '\{\{-\s*\$[A-Za-z0-9_]+\s*:=\s*\.\s*\}\}' templates/extensions/gateway-api` 确认仅剩 `_GRPCRouteFilter.tpl` 的 `$filter := .`；确认受影响注释无“去空”“空项丢弃”“忽略空项”等过时描述且修改文件末尾单换行。
