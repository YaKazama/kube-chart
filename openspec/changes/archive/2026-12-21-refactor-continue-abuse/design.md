# Gateway API 模板严格数组校验与上下文别名重构设计

## 技术目标

- capability：`gateway-api`
- artifact-type：`helm-library-template`
- target：`templates/extensions/gateway-api`

## 设计决策

### Decision: 数组元素非法空值直接失败

- requirements：`数组元素非法空值统一中断`
- choice：删除数组遍历中跳过空白字符串、空对象 `{}` 与 `null` 的分支并统一 `fail`，保留有效元素渲染、去重与数量上限校验。
- rationale：消除静默跳过，按尽早报错原则统一数组元素失败边界。

### Decision: 非 continue 的 hostnames 空值跳过一并收敛

- requirements：`数组元素非法空值统一中断`
- choice：删除 `GRPCRouteSpec` 与 `TLSRouteSpec` 中 `hostnames` 的空白字符串与 `null` 跳过逻辑并直接失败，同时移除对应的空项清洗。
- rationale：空白与 `null` 元素同属非法数组元素，必须与其余数组统一失败。

### Decision: 抽象字符串列表空段直接失败

- requirements：`抽象字符串列表空段直接中断`
- choice：在 Validation、GRPCBackendRef 与 TCP/TLS/UDP 规则简写的列表拆分处，对空括号、仅空白括号与拆分后空段立即 `fail`，合法列表保持既有归一化与上限校验。
- rationale：与数组元素失败边界一致，不再静默忽略空段。

### Decision: 字段级必填与可选语义沿用 `base.get`

- requirements：`数组元素非法空值统一中断`
- choice：数组字段本身继续通过 `base.get` 的 `required` 与默认 `allowEmpty` 处理缺失、字段级 `null` 与显式空数组；元素级校验只处理数组内元素。
- rationale：用户确认字段必填区别由 `base.get` 标识，复用既有字段级取值契约。

### Decision: parentRefs 重复选择器去重保留 continue

- requirements：`parentRefs 重复选择器去重与既有边界保持`
- choice：重复父引用选择器继续以父资源身份与 `sectionName`/`port` 选择值组合去重，命中已见组合时保留 `continue` 以保留首次出现项，选择字段组合不一致时仍中断。
- rationale：`mustUniq` 无法在显式与隐式默认字段差异下等价去重，仅此 4 处保留。

### Decision: 移除非必要上下文别名

- requirements：适用工程规则 `openspec/rules/helm-simplification.md`
- choice：移除 18 处模板顶部的 `$x := .` 别名并直接使用 `.`；仅在 `gateway-api.definitions.grpcRouteFilter` 保留 `$filter := .`，供 `range` 遮蔽 `.` 后访问外层上下文。
- rationale：只保留作用域遮蔽所需的上下文变量，删除无意义透传局部变量。

### Decision: 契约注释同步失败边界

- requirements：适用工程规则 `openspec/rules/helm-templates.md`
- choice：更新受影响模板的整体契约、字段注释与归一化注释，删除“去空”“空项丢弃”“忽略空项”描述并写明非法空值与空段中断边界。
- rationale：模板注释契约需与实际失败边界一致，避免文档漂移。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- 契约：`openspec/references/core-capabilities.md` 的 `base.get`；本次沿用字段级 `required` 与 `allowEmpty` 语义，契约无差异。

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`consume`
- 契约：`templates/base/_env.tpl` 的 `base.env`；继续使用既有 `SPLIT` 与 `GATEWAY` 常量，不新增或修改常量键。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- 契约：`openspec/references/core-capabilities.md` 的 `base.field`；仅调整失败边界与上下文写法，渲染调用契约无差异。

## 代码边界

### `templates/extensions/gateway-api/Definitions/_BackendTLSPolicyValidation.tpl`

- access：`write`
- operations：update `gateway-api.definitions.backendTLSPolicyValidation` 的数组元素失败分支、`gateway-api.definitions.backendTLSPolicyValidation.normalize` 的空括号与空段处理，移除渲染定义上下文别名并同步注释。
- writable-scopes：`gateway-api.definitions.backendTLSPolicyValidation` 的 `caCertificateRefs`/`subjectAltNames` 数组遍历与契约/字段注释；`gateway-api.definitions.backendTLSPolicyValidation.normalize` 的 `@(...)` 与 `subject (...)` 拆分处及注释；顶部 `$validation := .` 别名。

### `templates/extensions/gateway-api/Definitions/_HTTPHeaderFilter.tpl`

- access：`write`
- operations：update `gateway-api.definitions.httpHeaderFilter` 的 `set`/`add`/`remove` 数组元素失败分支，移除上下文别名并同步注释。
- writable-scopes：`gateway-api.definitions.httpHeaderFilter` 的三个数组遍历、契约与字段注释；顶部 `$filter := .` 别名。

### `templates/extensions/gateway-api/Definitions/_GRPCRouteRule.tpl`

- access：`write`
- operations：update `gateway-api.definitions.grpcRouteRule` 的 `matches`/`filters`/`backendRefs` 数组元素失败分支，移除上下文别名并同步注释。
- writable-scopes：`gateway-api.definitions.grpcRouteRule` 的三个数组遍历、契约与字段注释；顶部 `$rule := .` 别名。

### `templates/extensions/gateway-api/Definitions/_GRPCRouteMatch.tpl`

- access：`write`
- operations：update `gateway-api.definitions.grpcRouteMatch` 的 `headers` 数组元素失败分支，移除上下文别名并同步注释。
- writable-scopes：`gateway-api.definitions.grpcRouteMatch` 的 `headers` 遍历、契约与字段注释；顶部 `$match := .` 别名。

### `templates/extensions/gateway-api/Definitions/_GRPCBackendRef.tpl`

- access：`write`
- operations：update `gateway-api.definitions.grpcBackendRef` 的 `filters` 数组元素失败分支与 `gateway-api.definitions.grpcBackendRef.normalize` 的空段失败处理，移除上下文别名并同步注释。
- writable-scopes：`gateway-api.definitions.grpcBackendRef` 的 `filters` 遍历与契约/字段注释；`gateway-api.definitions.grpcBackendRef.normalize` 的 `filters (...)` 分组拆分处与注释；顶部 `$backendRef := .` 别名。

### `templates/extensions/gateway-api/Definitions/_HTTPRequestMirrorFilter.tpl`

- access：`write`
- operations：update `gateway-api.definitions.httpRequestMirrorFilter` 的上下文引用。
- writable-scopes：`gateway-api.definitions.httpRequestMirrorFilter` 顶部 `$mirror := .` 别名及其字段读取引用（不修改 `.normalize` 内局部变量）。

### `templates/extensions/gateway-api/Definitions/_ParentReference.tpl`

- access：`write`
- operations：update `gateway-api.definitions.parentReference` 的上下文引用。
- writable-scopes：`gateway-api.definitions.parentReference` 顶部 `$ref := .` 别名及其字段读取引用（不修改 `.normalize` 内局部变量）。

### `templates/extensions/gateway-api/Definitions/_ParametersReference.tpl`

- access：`write`
- operations：update `gateway-api.definitions.parametersReference` 的上下文引用。
- writable-scopes：`gateway-api.definitions.parametersReference` 顶部 `$ref := .` 别名及其字段读取引用（不修改 `.normalize` 内局部变量）。

### `templates/extensions/gateway-api/Definitions/_GRPCMethodMatch.tpl`

- access：`write`
- operations：update `gateway-api.definitions.grpcMethodMatch` 的上下文引用。
- writable-scopes：`gateway-api.definitions.grpcMethodMatch` 顶部 `$methodMatch := .` 别名及其字段读取引用（不修改 `.normalize` 内局部变量）。

### `templates/extensions/gateway-api/Definitions/_SubjectAltName.tpl`

- access：`write`
- operations：update `gateway-api.definitions.subjectAltName` 的上下文引用。
- writable-scopes：`gateway-api.definitions.subjectAltName` 顶部 `$alt := .` 别名及其字段读取引用（不修改 `.normalize` 内局部变量）。

### `templates/extensions/gateway-api/Definitions/_BackendRef.tpl`

- access：`write`
- operations：update `gateway-api.definitions.backendRef` 的上下文引用。
- writable-scopes：`gateway-api.definitions.backendRef` 顶部 `$ref := .` 别名及其字段读取引用（不修改 `.normalize` 内局部变量）。

### `templates/extensions/gateway-api/Definitions/_ReferenceGrantTo.tpl`

- access：`write`
- operations：update `gateway-api.definitions.referenceGrantTo` 的上下文引用。
- writable-scopes：`gateway-api.definitions.referenceGrantTo` 顶部 `$ref := .` 别名及其字段读取引用。

### `templates/extensions/gateway-api/Definitions/_HTTPHeader.tpl`

- access：`write`
- operations：update `gateway-api.definitions.httpHeader` 的上下文引用。
- writable-scopes：`gateway-api.definitions.httpHeader` 顶部 `$header := .` 别名及其字段读取引用。

### `templates/extensions/gateway-api/Definitions/_LocalObjectReference.tpl`

- access：`write`
- operations：update `gateway-api.definitions.localObjectReference` 的上下文引用。
- writable-scopes：`gateway-api.definitions.localObjectReference` 顶部 `$ref := .` 别名及其字段读取引用（不修改 `.normalize` 内局部变量）。

### `templates/extensions/gateway-api/Definitions/_ReferenceGrantFrom.tpl`

- access：`write`
- operations：update `gateway-api.definitions.referenceGrantFrom` 的上下文引用。
- writable-scopes：`gateway-api.definitions.referenceGrantFrom` 顶部 `$ref := .` 别名及其字段读取引用。

### `templates/extensions/gateway-api/Definitions/_GRPCHeaderMatch.tpl`

- access：`write`
- operations：update `gateway-api.definitions.grpcHeaderMatch` 的上下文引用。
- writable-scopes：`gateway-api.definitions.grpcHeaderMatch` 顶部 `$match := .` 别名及其字段读取引用（不修改 `.normalize` 内局部变量）。

### `templates/extensions/gateway-api/Definitions/_LocalPolicyTargetReferenceWithSectionName.tpl`

- access：`write`
- operations：update `gateway-api.definitions.localPolicyTargetReferenceWithSectionName` 的上下文引用。
- writable-scopes：`gateway-api.definitions.localPolicyTargetReferenceWithSectionName` 顶部 `$ref := .` 别名及其字段读取引用（不修改 `.normalize` 内局部变量）。

### `templates/extensions/gateway-api/Definitions/_SessionPersistence.tpl`

- access：`write`
- operations：update `gateway-api.definitions.sessionPersistence` 的上下文引用。
- writable-scopes：`gateway-api.definitions.sessionPersistence` 顶部 `$sp := .` 别名及其字段读取引用（不修改 `.normalize` 内局部变量）。

### `templates/extensions/gateway-api/Routing/_GRPCRouteSpec.tpl`

- access：`write`
- operations：update `gateway-api.routing.grpcRouteSpec` 的 `parentRefs`、`hostnames`、`rules` 数组失败边界，收敛非 continue 空值跳过并同步注释。
- writable-scopes：`gateway-api.routing.grpcRouteSpec` 的 `parentRefs`/`hostnames`/`rules` 遍历、契约与字段注释；保留 `parentRefs` 选择器去重 `continue`。

### `templates/extensions/gateway-api/Routing/_TCPRouteSpec.tpl`

- access：`write`
- operations：update `gateway-api.routing.tcpRouteSpec` 的 `parentRefs` 与 `rules[0].backendRefs` 数组失败边界（含规则简写后端空段）并同步注释。
- writable-scopes：`gateway-api.routing.tcpRouteSpec` 的 `parentRefs`/`rules[0].backendRefs` 遍历、契约与字段注释；保留 `parentRefs` 选择器去重 `continue`。

### `templates/extensions/gateway-api/Routing/_TLSRouteSpec.tpl`

- access：`write`
- operations：update `gateway-api.routing.tlsRouteSpec` 的 `parentRefs`、`hostnames` 与 `rules[0].backendRefs` 数组失败边界（含规则简写后端空段）并同步注释。
- writable-scopes：`gateway-api.routing.tlsRouteSpec` 的 `parentRefs`/`hostnames`/`rules[0].backendRefs` 遍历、契约与字段注释；保留 `parentRefs` 选择器去重 `continue`。

### `templates/extensions/gateway-api/Routing/_UDPRouteSpec.tpl`

- access：`write`
- operations：update `gateway-api.routing.udpRouteSpec` 的 `parentRefs` 与 `rules[0].backendRefs` 数组失败边界（含规则简写后端空段）并同步注释。
- writable-scopes：`gateway-api.routing.udpRouteSpec` 的 `parentRefs`/`rules[0].backendRefs` 遍历、契约与字段注释；保留 `parentRefs` 选择器去重 `continue`。

### `templates/extensions/gateway-api/PolicySecurity/_BackendTLSPolicySpec.tpl`

- access：`write`
- operations：update `gateway-api.policySecurity.backendTLSPolicySpec` 的 `targetRefs` 数组失败边界并同步注释。
- writable-scopes：`gateway-api.policySecurity.backendTLSPolicySpec` 的 `targetRefs` 遍历、契约与字段注释。

### `templates/extensions/gateway-api/PolicySecurity/_ReferenceGrantSpec.tpl`

- access：`write`
- operations：update `gateway-api.policySecurity.referenceGrantSpec` 的 `from`/`to` 数组失败边界并同步注释。
- writable-scopes：`gateway-api.policySecurity.referenceGrantSpec` 的 `from`/`to` 遍历、契约与字段注释。

## 验证设计

- 最小有效场景：在 `/tmp/sd-kube-chart/refactor-continue-abuse/` 最小 application Chart 中加载真实 `templates/base`、`definitions.objectMeta` 与 `templates/extensions/gateway-api`，渲染 GRPCRoute、BackendTLSPolicy、ReferenceGrant、GatewayClass 与 TCP/TLS/UDPRoute 代表性合法输入，验证输出与字段顺序保持不变；真实依赖为 Chart 内真实模板，无 fixture。
- 较完整有效场景：覆盖所有受影响数组字段与抽象列表的非空合法输入及 `parentRefs` 重复选择器去重，验证去重保留首次、数量上限与合法输出一致。
- 关键失败场景：对仅对象、混合与字符串数组注入空白字符串、`{}`、`null` 元素，对 Validation、GRPCBackendRef 与路由规则简写注入空段与空括号，断言渲染中断并报告字段路径；验证字段级缺失/`null`/空数组的必填与可选差异。
- 静态核查：确认剩余 `continue` 仅为 4 处 `parentRefs` 去重，剩余上下文别名为 `gateway-api.definitions.grpcRouteFilter` 的 1 处，契约与字段注释已消除过时的去空描述。
