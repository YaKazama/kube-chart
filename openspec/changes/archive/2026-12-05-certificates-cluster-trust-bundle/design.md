# certificates.clusterTrustBundle 设计

## 技术目标

- capability：`certificates.clusterTrustBundle`
- artifact-type：`Helm 命名模板`
- target：`templates/api-resources/Certificates/_ClusterTrustBundle.tpl` 中的 `certificates.clusterTrustBundle`

## 设计决策

### Decision: 顶层资源结构参考 apps.deployment

- requirements：`渲染 certificates.k8s.io/v1beta1 ClusterTrustBundle`
- choice：新增 `_ClusterTrustBundle.tpl`，固定渲染 `certificates.k8s.io/v1beta1` 与 `ClusterTrustBundle`；原地设置 `_kind` 与 `_rkind` 并移除 `_pkind`；以 `.` 调用 `definitions.objectMeta` 与 `certificates.clusterTrustBundleSpec`；分别完成两个子模板的 YAML 解析与非空校验后，用 `base.field` 依次输出 `metadata` 与 `spec`；signerName/name 前缀校验由 spec 子模板负责。
- rationale：用户指定参考 `apps.deployment`；ClusterTrustBundle 为 cluster-scoped，namespace 排除集中在 `definitions.objectMeta`；signerName/name 前缀在 spec 子模板内使用同一上下文校验，顶层只负责组合输出。

### Decision: definitions.objectMeta 增加 ClusterTrustBundle namespace 排除与名称模式

- requirements：`definitions.objectMeta 对 ClusterTrustBundle 的 namespace 与名称校验`
- choice：在 `_ObjectMeta.tpl` 的 namespace 排除列表中增加 `ClusterTrustBundle`，并在名称模式选择中为 `ClusterTrustBundle` 使用新增的 `clustertrustbundle` 模式；其他身份与字段逻辑保持不变。
- rationale：ClusterTrustBundle 为 cluster-scoped 且名称可包含 `:`；将 namespace 排除与名称校验收口到共享 metadata 模板，避免顶层后处理，且不影响其他资源。

### Decision: 新增 ClusterTrustBundle 专用名称模式

- requirements：`definitions.objectMeta 对 ClusterTrustBundle 的 namespace 与名称校验`
- choice：在 `base.env` 增加 `RFC.CLUSTER_TRUST_BUNDLE` 正则，校验冒号分隔的 RFC 1123 子域名序列；在 `base.name` 增加 `clustertrustbundle` 模式，使用该正则并限制 253 字符；该模式保持 `base.string.normalize` 后的原值，不做小写、`nospace` 或尾连字符归一化，由正则拒绝空格、大写与非法边界；`_ObjectMeta.tpl` 仅在 `ClusterTrustBundle` 身份选择该模式。
- rationale：现有 `rbac` 模式允许下划线等超出官方名称格式的字符；专用模式收紧字符集，同时保留 `:` 分隔能力，避免影响其他资源的名称校验。

### Decision: 新增 ClusterTrustBundle spec 子模板

- requirements：`渲染 ClusterTrustBundleSpec`
- choice：新增 `_ClusterTrustBundleSpec.tpl`，定义 `certificates.clusterTrustBundleSpec`；从平铺上下文按 `signerName`、`trustBundle` 顺序渲染；`trustBundle` 必填，`signerName` 可选。
- rationale：用户要求一并创建 spec 子模板；字段集合与官方 v1beta1 定义一致。

### Decision: signerName 复用 CSR domain-prefixed path 规则

- requirements：`渲染 ClusterTrustBundleSpec`
- choice：`signerName` 非空时使用 `base.get` 与 `base.string.normalize` 解码，`trim` 后读取 `base.env` 的 `BATCH.JOB.MANAGED_BY` 正则校验整体结构；额外校验总长不超过 571、domain 不超过 253、name 不超过 317；以第一个 `/` 分割 domain 与 name；以 `quote` 与 `base.rawString` 渲染。
- rationale：用户要求复用 CertificateSigningRequest 的 signerName 规则；复用既有正则避免新增重复表达式或修改 CSR 模板，长度边界由本层补充。

### Decision: trustBundle 仅做必填非空字符串透传

- requirements：`渲染 ClusterTrustBundleSpec`
- choice：`base.get` 必填取值，`base.string.normalize` 解码，`trim` 后为空则中断；以 `quote` 与 `base.rawString` 原样渲染，不解析 PEM、X.509 或 CA 结构。
- rationale：用户明确要求仅校验必填非空，结构交由 kube-apiserver。

### Decision: signerName 非空时校验 metadata.name 前缀

- requirements：`渲染 certificates.k8s.io/v1beta1 ClusterTrustBundle`、`渲染 ClusterTrustBundleSpec`
- choice：在 `certificates.clusterTrustBundleSpec` 的 signerName 非空分支中，使用 `base.name` 的 `clustertrustbundle` 模式取得渲染后名称，将 signerName 的 `/` 替换为 `:` 后使用 `hasPrefix` 校验；缺失或不匹配时以 `[certificates.clusterTrustBundleSpec] signerName` 前缀错误中断。
- rationale：官方 v1beta1 要求 signerName 非空时对象名以翻译后的 signerName 为前缀；spec 子模板接收 `.`，可直接使用与 metadata 相同的 `base.name` 模式校验，顶层模板只负责组合输出。

## 依赖契约

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`update`
- input：当前可写 map 上下文；`_kind` 与 `_rkind` 已设置为 `ClusterTrustBundle`、`_pkind` 已移除，metadata 输入按该模板契约平铺。
- output：ObjectMeta YAML 字段片段；在 ClusterTrustBundle 身份下不包含 `namespace`；无法生成非空 metadata 时由依赖层中断。
- ownership：依赖层负责 metadata 字段取值、名称、标签、注解、类型校验及 ClusterTrustBundle namespace 排除；本层只负责 YAML 解析错误保护与非空校验。

### Dependency: `base.name`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`update`
- input：上下文与模式；本 change 增加 `clustertrustbundle` 模式。
- output：校验通过的名称；非法名称中断。
- ownership：依赖层负责名称取值、标准化、模式正则与长度校验；本层负责在 `_ObjectMeta.tpl` 中按 `ClusterTrustBundle` 身份选择该模式，并由 spec 子模板调用该模式校验 signerName/metadata.name 前缀。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list <key> <value> <渲染模板>`；本层使用 `base.map`、`base.rawString`。
- output：YAML 字段片段；空值不输出。
- ownership：依赖层负责字段渲染与类型门禁；本层只在字段生效条件满足后调用。

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：`metadata` 与 `spec` 的 map。
- output：YAML map 字符串；非 map 中断。
- ownership：依赖层负责 map 类型门禁与序列化；本层负责非空校验与字段嵌入。

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` 返回值。
- output：布尔字符串 `"true"` 或 `"false"`。
- ownership：依赖层只识别 Helm YAML 解析错误形态；本层据结果决定中断或继续。

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：当前上下文与字段路径；`trustBundle` 使用必填模式，`signerName` 使用可选模式。
- output：字段 YAML 文本；必填缺失或为空时中断。
- ownership：依赖层负责数据源优先级、别名、必填与空值边界；本层负责字段语义与校验。

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`base.get` 返回的 YAML 标量文本。
- output：解码后的字符串；非 string 标量或非法 YAML 中断。
- ownership：依赖层负责 YAML 标量解码；本层负责 trim、非空与字段规则。

### Dependency: `base.rawString`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：已由 `quote` 处理的字符串。
- output：原字符串；不执行 trim、零折叠或其他规范化。
- ownership：依赖层负责保持字面值；本层负责原始值解码、字段校验与引用。

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`update`
- input：空字符串占位。
- output：常量 Map；本 change 增加 `RFC.CLUSTER_TRUST_BUNDLE`，并继续提供 `BATCH.JOB.MANAGED_BY` domain-prefixed path 正则。
- ownership：依赖层负责常量定义；本层负责 `ClusterTrustBundle` 名称模式与 signerName 总长、domain/name 分段长度及字段级失败。

## 代码边界

### `templates/base/_env.tpl`

- access：`write`
- operations：`update`（新增 `RFC.CLUSTER_TRUST_BUNDLE`）
- writable-scopes：`RFC.CLUSTER_TRUST_BUNDLE` 常量及其注释

### `templates/base/_k8s.tpl`

- access：`write`
- operations：`update`（`base.name` 新增 `clustertrustbundle` 模式）
- writable-scopes：`base.name` 的模式选择、正则/长度分支与契约注释

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`write`
- operations：`update`（namespace 排除增加 `ClusterTrustBundle`；名称模式选择增加 `clustertrustbundle`）
- writable-scopes：`definitions.objectMeta` namespace 排除条件与名称模式选择中的 `ClusterTrustBundle` 身份

### `templates/api-resources/Certificates/_ClusterTrustBundleSpec.tpl`

- access：`write`
- operations：`add certificates.clusterTrustBundleSpec`
- writable-scopes：`certificates.clusterTrustBundleSpec` 命名模板及其紧邻契约注释

### `templates/api-resources/Certificates/_ClusterTrustBundle.tpl`

- access：`write`
- operations：`add certificates.clusterTrustBundle`
- writable-scopes：`certificates.clusterTrustBundle` 命名模板及其紧邻契约注释

### `templates/api-resources/Apps/_Deployment.tpl`

- access：`read`
- operations：`consume`（顶层资源结构与失败边界参考）

### `templates/api-resources/Certificates/_CertificateSigningRequestSpec.tpl`

- access：`read`
- operations：`consume`（signerName 规则参考）

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume`

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume`（`base.string.normalize`、`base.rawString`、`base.isFromYamlError`）

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume`

### `templates/base/_types.tpl`

- access：`read`
- operations：`consume`（`base.map`）

## 验证设计

- 最小有效场景：在 `/tmp/sd-kube-chart/` 新建最小 application Chart，加载五个变更模板与真实依赖；输入 `name` 与非空 `trustBundle`，执行 `helm template`，断言顶层顺序为 `apiVersion`、`kind`、`metadata`、`spec`，metadata 无 `namespace`，spec 只含 `trustBundle`，无 `status`。
- 较完整有效场景：输入 `name: example.com:team:signer:abc`、`signerName: example.com/team/signer` 与多行 `trustBundle`；断言字段按 `signerName`、`trustBundle` 顺序输出，签名值保持，无 `status`/`namespace`。
- namespace 回归场景：在同一隔离 Chart 中直接调用 `definitions.objectMeta`，以 `_kind=Deployment`、`name` 与合法 `namespace` 输入，断言仍输出 `namespace`。
- 名称模式回归场景：通过 `definitions.objectMeta` 以 `_kind=ClusterTrustBundle` 验证 `example.com:team:signer:abc` 可通过，`example.com::signer`、`Example.com:signer`、`example_com:signer` 失败；以 `_kind=Deployment` 验证既有名称行为不变。
- 关键失败场景：分别测试缺失/空/仅空白 `trustBundle`、`signerName` 结构/字符集/长度非法、`signerName` 非空但 `metadata.name` 缺失、`signerName` 前缀不匹配，以及缺失 `name`；断言 `helm template` 失败且不产生部分资源。
- fixture 边界：使用真实 `definitions.objectMeta` 与基础模板；该隔离 Chart 只证明当前模板行为，不替代 `/opsx:ck:publish`。
