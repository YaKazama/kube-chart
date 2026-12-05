# certificates.podCertificateRequest 设计

## 技术目标

- capability：`certificates.podCertificateRequest`
- artifact-type：`Helm 命名模板`
- target：`templates/api-resources/Certificates/_PodCertificateRequest.tpl` 中的 `certificates.podCertificateRequest`

## 设计决策

### Decision: 顶层资源结构参考 apps.deployment

- requirements：`渲染 certificates.k8s.io/v1beta1 PodCertificateRequest`
- choice：新增 `_PodCertificateRequest.tpl`，固定渲染 `certificates.k8s.io/v1beta1` 与 `PodCertificateRequest`；原地设置 `_kind` 与 `_rkind` 并移除 `_pkind`；以 `.` 调用 `definitions.objectMeta` 与 `certificates.podCertificateRequestSpec`；对两个子模板输出执行 YAML 解析错误与非空校验后交给 `base.field`。
- rationale：用户指定参考 `apps.deployment`；该资源为 namespaced，metadata 按 `definitions.objectMeta` 既有行为渲染 namespace；不输出 status。

### Decision: 新增 PodCertificateRequest spec 子模板

- requirements：`渲染 PodCertificateRequestSpec`
- choice：新增 `_PodCertificateRequestSpec.tpl`，定义 `certificates.podCertificateRequestSpec`；从平铺上下文按 `maxExpirationSeconds`、`nodeName`、`nodeUID`、`podName`、`podUID`、`serviceAccountName`、`serviceAccountUID`、`signerName`、`stubPKCS10Request`、`unverifiedUserAnnotations` 顺序渲染；不读取 `pkixPublicKey` 与 `proofOfPossession`。
- rationale：用户要求一并创建 spec 子模板；字段集合为需要渲染的 v1beta1 字段。

### Decision: 必填字符串统一校验

- requirements：`渲染 PodCertificateRequestSpec`
- choice：每个必填字符串使用 `base.get` 必填取值，`base.string.normalize` 解码，`trim` 后为空则中断，并以 `quote` 与 `base.rawString` 渲染；UID 字段不校验 UUID 格式；`stubPKCS10Request` 不解析 DER/ASN.1。
- rationale：用户要求必填、string、非空且非纯空白；UID 与 stub 结构交由 Kubernetes API 校验。

### Decision: signerName 复用 CSR domain-prefixed path 规则

- requirements：`渲染 PodCertificateRequestSpec`
- choice：`signerName` 使用 `base.get` 必填取值，`base.string.normalize` 解码并 `trim` 后读取 `base.env` 的 `BATCH.JOB.MANAGED_BY` 正则校验整体结构；额外校验总长不超过 571、domain 不超过 253、name 不超过 317；以第一个 `/` 分割 domain 与 name；以 `quote` 与 `base.rawString` 渲染。
- rationale：用户明确要求复用 CertificateSigningRequest 的 signerName 规则；复用既有正则避免新增重复表达式。

### Decision: maxExpirationSeconds 区间校验

- requirements：`渲染 PodCertificateRequestSpec`
- choice：`base.get` 以 `allowEmpty=false` 取值，缺失或 null 时不输出；`base.scalar.int` 解码、`base.int` 转换后使用 `base.int.range` 校验 3600–7862400，并以 `base.int` 渲染。
- rationale：用户要求合法区间 3600–7862400，缺失时省略并由 API server 使用默认值。

### Decision: unverifiedUserAnnotations 严格校验

- requirements：`渲染 PodCertificateRequestSpec`
- choice：`base.get` 取 object，`fromYaml` 恢复并排除 `base.isFromYamlError`；空对象不输出；逐项使用 `base.labelKey` 校验 key 语法并要求 key 包含 `/`（domain-prefixed），value 必须为 string；非空时以 `base.field` + `base.map` 渲染。
- rationale：用户要求 key 与 value 均严格校验；复用既有标签/注解 key 能力并补充 domain-prefixed 要求。

## 依赖契约

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`consume`
- input：当前可写 map 上下文；`_kind` 与 `_rkind` 已设置为 `PodCertificateRequest`、`_pkind` 已移除，metadata 输入按该模板契约平铺。
- output：ObjectMeta YAML 字段片段；无法生成非空 metadata 时由依赖层中断。
- ownership：依赖层负责 metadata 字段取值、名称、标签、注解、namespace 与类型校验；本层负责 YAML 解析错误保护和非空校验。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list <key> <value> <渲染模板>`；本层使用 `base.map`、`base.rawString`、`base.int`。
- output：YAML 字段片段；空值不输出。
- ownership：依赖层负责字段渲染与类型门禁；本层只在字段生效条件满足后调用。

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：`metadata`、`spec` 与 `unverifiedUserAnnotations` 的 map。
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
- input：当前上下文与字段路径；必填字符串使用必填模式，`maxExpirationSeconds` 使用 `allowEmpty=false`，`unverifiedUserAnnotations` 使用可选模式。
- output：字段 YAML 文本；必填缺失或禁止空值时中断。
- ownership：依赖层负责数据源优先级、别名、必填与空值边界；本层负责字段语义、类型与范围校验。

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
- operation：`consume`
- input：空字符串占位。
- output：常量 Map；本层读取 `BATCH.JOB.MANAGED_BY` 作为官方 domain-prefixed path 正则。
- ownership：依赖层负责常量定义；本层负责 signerName 总长、domain/name 分段长度与字段级失败。

### Dependency: `base.scalar.int`

- availability：`existing`
- source：`templates/base/_scalar.tpl`
- operation：`consume`
- input：`list <raw> <allowQuoted>`。
- output：十进制整数文本或空字符串；非法输入中断。
- ownership：依赖层负责 YAML 标量解码与带引号策略；本层负责 `base.int` 转换和区间校验。

### Dependency: `base.int`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：整数文本或其他整数形式。
- output：十进制整数文本；非整数或超范围中断。
- ownership：依赖层负责整数形态与 int64 范围；本层负责转成模板数值并调用范围校验。

### Dependency: `base.int.range`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：`list <num> <min> <max>`；本层传 3600 与 7862400。
- output：校验通过的数值；超出闭区间中断。
- ownership：依赖层负责数值区间校验；本层负责字段错误前缀与渲染条件。

### Dependency: `base.labelKey`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：`list <key> <模板名> <字段路径>`。
- output：校验通过的 key；名称段或前缀非法时中断。
- ownership：依赖层负责 annotation key 名称段与可选 DNS 前缀校验；本层负责要求 key 必须包含 `/`，即 domain-prefixed。

## 代码边界

### `templates/api-resources/Certificates/_PodCertificateRequestSpec.tpl`

- access：`write`
- operations：`add certificates.podCertificateRequestSpec`
- writable-scopes：`certificates.podCertificateRequestSpec` 命名模板及其紧邻契约注释

### `templates/api-resources/Certificates/_PodCertificateRequest.tpl`

- access：`write`
- operations：`add certificates.podCertificateRequest`
- writable-scopes：`certificates.podCertificateRequest` 命名模板及其紧邻契约注释

### `templates/api-resources/Apps/_Deployment.tpl`

- access：`read`
- operations：`consume`（顶层资源结构与失败边界参考）

### `templates/api-resources/Certificates/_CertificateSigningRequestSpec.tpl`

- access：`read`
- operations：`consume`（signerName 规则参考）

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`read`
- operations：`consume`（ObjectMeta 渲染依赖）

### `templates/base/_env.tpl`

- access：`read`
- operations：`consume`（读取 `BATCH.JOB.MANAGED_BY`）

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume`

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume`（`base.string.normalize`、`base.rawString`、`base.isFromYamlError`）

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume`

### `templates/base/_scalar.tpl`

- access：`read`
- operations：`consume`（`base.scalar.int`）

### `templates/base/_validate.tpl`

- access：`read`
- operations：`consume`（`base.int.range`）

### `templates/base/_types.tpl`

- access：`read`
- operations：`consume`（`base.map`、`base.int`）

### `templates/base/_k8s.tpl`

- access：`read`
- operations：`consume`（`base.labelKey`）

## 验证设计

- 最小有效场景：在 `/tmp/sd-kube-chart/` 新建最小 application Chart，加载两个新模板与真实依赖；输入 `name`、`namespace` 与全部必填 spec 字段，不提供可选字段；断言顶层顺序为 `apiVersion`、`kind`、`metadata`、`spec`，metadata 含 namespace，spec 只含必填字段，无 `status`/`pkixPublicKey`/`proofOfPossession`。
- 较完整有效场景：加入 `maxExpirationSeconds: 3600` 与合法 `unverifiedUserAnnotations`；断言字段按 API 顺序输出，annotations key/value 保持。
- 边界有效场景：`maxExpirationSeconds` 分别取 3600 与 7862400；断言正常输出。
- 关键失败场景：分别测试必填字段缺失/空/仅空白/非 string、`maxExpirationSeconds` 为 3599/7862401/非 integer、`signerName` 结构/字符集/长度非法、`unverifiedUserAnnotations` 非 object、key 无 `/`、key 前缀/名称非法、value 非 string，以及缺失 `name`；断言 `helm template` 失败且不产生部分资源。
- fixture 边界：使用真实 `definitions.objectMeta` 与基础模板；该隔离 Chart 只证明当前模板行为，不替代 `/opsx:ck:publish`。
