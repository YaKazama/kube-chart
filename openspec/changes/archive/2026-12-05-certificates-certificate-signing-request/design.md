# certificates.certificateSigningRequest 设计

## 技术目标

- capability：`certificates.certificateSigningRequest`
- artifact-type：`Helm 命名模板`
- target：`templates/api-resources/Certificates/_CertificateSigningRequest.tpl` 中的 `certificates.certificateSigningRequest`

## 设计决策

### Decision: 顶层资源结构参考 apps.deployment

- requirements：`渲染 certificates.k8s.io/v1 CertificateSigningRequest`
- choice：新增 `_CertificateSigningRequest.tpl`，固定渲染 `certificates.k8s.io/v1` 与 `CertificateSigningRequest`；原地设置 `_kind` 与 `_rkind` 并移除 `_pkind`；以 `.` 调用 `definitions.objectMeta` 与 `certificates.certificateSigningRequestSpec`；metadata 的 namespace 排除由 `definitions.objectMeta` 处理，顶层不做后处理；对两个子模板输出执行 YAML 解析错误与非空校验后交给 `base.field`。
- rationale：用户指定参考 `apps.deployment`；CSR 为 cluster-scoped，namespace 排除集中在 `definitions.objectMeta`；子模板上下文按用户要求透传 `.`。

### Decision: definitions.objectMeta 增加 CSR namespace 排除

- requirements：`definitions.objectMeta 对 CertificateSigningRequest 省略 namespace`
- choice：在 `_ObjectMeta.tpl` 的 namespace 排除列表中增加 `CertificateSigningRequest`；其他身份与字段逻辑保持不变。
- rationale：CSR 为 cluster-scoped；将排除收口到共享 metadata 模板，避免顶层后处理，且不影响其他资源。

### Decision: 新增 CSR spec 子模板

- requirements：`渲染 CertificateSigningRequestSpec`
- choice：新增 `_CertificateSigningRequestSpec.tpl`，定义 `certificates.certificateSigningRequestSpec`；从平铺上下文按 `expirationSeconds`、`request`、`signerName`、`usages` 顺序渲染，忽略 `username`、`uid`、`groups`、`extra`。
- rationale：用户要求一并创建 spec 子模板；四个字段为创建时可设置字段，其余由 API server 填充。

### Decision: request 仅做非空字符串校验

- requirements：`渲染 CertificateSigningRequestSpec`
- choice：`base.get` 必填取值，`base.string.normalize` 解码，`trim` 后为空则中断；以 `quote` 与 `base.rawString` 渲染原字符串，不解析 base64、PEM 或 ASN.1。
- rationale：用户明确要求仅校验必填非空，结构交由 kube-apiserver。

### Decision: signerName 复用 domain-prefixed path 正则

- requirements：`渲染 CertificateSigningRequestSpec`
- choice：`base.string.normalize` 解码并 `trim` 后读取 `base.env` 的 `BATCH.JOB.MANAGED_BY` 正则校验整体结构；额外校验总长不超过 571、domain 不超过 253、name 不超过 317；以第一个 `/` 分割 domain 与 name；以 `quote` 与 `base.rawString` 渲染。
- rationale：该常量已实现官方 domain-prefixed path 规则；复用避免新增重复正则或修改公共模板，长度边界由本层补充。

### Decision: usages 枚举白名单

- requirements：`渲染 CertificateSigningRequestSpec`
- choice：`base.get` 取数组，`fromYamlArray` 恢复并排除 `base.isFromYamlArrayError`；逐项要求 string，`trim` 后由 `base.string.enum` 按 23 个官方值归一化；非空时以 `base.slice` 渲染。
- rationale：严格白名单且遵循项目枚举大小写归一化规则。

### Decision: expirationSeconds 最小值

- requirements：`渲染 CertificateSigningRequestSpec`
- choice：`base.get` 以 `allowEmpty=false` 取值，`base.scalar.int` 解码，`base.int` 转换，`base.int.range` 仅设置下限 600，`base.field` 以 `base.int` 渲染。
- rationale：用户仅要求最小值 600，复用现有整数能力。

## 依赖契约

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`update`
- input：当前可写 map 上下文；`_kind` 与 `_rkind` 已设置为 `CertificateSigningRequest`、`_pkind` 已移除，metadata 输入按该模板契约平铺。
- output：ObjectMeta YAML 字段片段；在 CSR 身份下不包含 `namespace`；无法生成非空 metadata 时由依赖层中断。
- ownership：依赖层负责 metadata 字段取值、名称、标签、注解、类型校验及 CSR namespace 排除；本层只负责 YAML 解析错误保护与非空校验。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list <key> <value> <渲染模板>`；本层使用 `base.map`、`base.rawString`、`base.int`、`base.slice`。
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
- input：当前上下文与字段路径；`request`、`signerName` 使用必填模式，`expirationSeconds` 使用 `allowEmpty=false`，`usages` 使用可选模式。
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

### Dependency: `base.string.enum`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`list <value> <allows>`，`allows` 为 23 个官方 KeyUsage 值。
- output：大小写归一化后的官方枚举值；未命中时中断。
- ownership：依赖层负责大小写不敏感匹配与合法范围错误；本层负责数组元素类型和调用时机。

### Dependency: `base.scalar.int`

- availability：`existing`
- source：`templates/base/_scalar.tpl`
- operation：`consume`
- input：`list <raw> <allowQuoted>`。
- output：十进制整数文本或空字符串；非法输入中断。
- ownership：依赖层负责 YAML 标量解码与带引号策略；本层负责 `base.int` 转换和下限校验。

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
- input：`list <num> <min>`；本层仅传下限 600。
- output：校验通过的数值；小于下限中断。
- ownership：依赖层负责数值区间校验；本层负责字段错误前缀与渲染条件。

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`consume`
- input：空字符串占位。
- output：常量 Map；本层读取 `BATCH.JOB.MANAGED_BY` 作为官方 domain-prefixed path 正则。
- ownership：依赖层负责常量定义；本层负责 signerName 总长、domain/name 分段长度与字段级失败。

### Dependency: `base.isFromYamlArrayError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYamlArray` 返回值。
- output：布尔字符串 `"true"` 或 `"false"`。
- ownership：依赖层只识别 Helm YAML 数组解析错误形态；本层据结果决定中断或继续。

### Dependency: `base.slice`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：`usages` 字符串数组。
- output：YAML 列表字符串；非 slice 中断。
- ownership：依赖层负责列表类型门禁与序列化；本层负责元素类型与枚举校验。

## 代码边界

### `templates/api-resources/Certificates/_CertificateSigningRequestSpec.tpl`

- access：`write`
- operations：`add certificates.certificateSigningRequestSpec`
- writable-scopes：`certificates.certificateSigningRequestSpec` 命名模板及其紧邻契约注释

### `templates/api-resources/Certificates/_CertificateSigningRequest.tpl`

- access：`write`
- operations：`add certificates.certificateSigningRequest`
- writable-scopes：`certificates.certificateSigningRequest` 命名模板及其紧邻契约注释

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`write`
- operations：`update`（namespace 排除条件增加 `CertificateSigningRequest`）
- writable-scopes：`definitions.objectMeta` namespace 排除条件中的 `CertificateSigningRequest` 身份

### `templates/api-resources/Apps/_Deployment.tpl`

- access：`read`
- operations：`consume`（顶层资源结构与失败边界参考）

### `templates/base/_env.tpl`

- access：`read`
- operations：`consume`（读取 `BATCH.JOB.MANAGED_BY`）

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume`

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume`（`base.string.normalize`、`base.rawString`、`base.string.enum`、`base.isFromYamlError`、`base.isFromYamlArrayError`）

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
- operations：`consume`（`base.map`、`base.int`、`base.slice`）

## 验证设计

- 最小有效场景：在 `/tmp/sd-kube-chart/` 新建最小 application Chart，加载三个变更模板与真实依赖；输入 `name`、`request`、`signerName: example.com/signer`，执行 `helm template`，断言顶层顺序为 `apiVersion`、`kind`、`metadata`、`spec`，metadata 无 `namespace`，spec 只含 `request`、`signerName`，无 `status`。
- 较完整有效场景：加入 labels、annotations、输入 `namespace: batch-demo`、`signerName: example.com/team/signer`、`expirationSeconds: 3600`、`usages: ["client auth", "Digital Signature"]`，并额外提供 `username`、`uid`、`groups`、`extra`、`status`；断言字段按 API 顺序输出、usages 归一化为官方拼写、namespace 与 API server 填充字段不输出。
- namespace 回归场景：在同一隔离 Chart 中直接调用 `definitions.objectMeta`，以 `_kind=Deployment`、`name` 与合法 `namespace` 输入，断言仍输出 `namespace`。
- 关键失败场景：分别测试缺失或仅空白的 `request`、缺失 `signerName`、无 `/`、空 domain、空 name、大写 domain、非法 path 字符、总长超过 571、domain 超过 253、name 超过 317、`expirationSeconds: 599`、`usages` 非数组、元素非 string、非法枚举，以及缺失 `name`；断言 `helm template` 失败且不产生部分资源。
- fixture 边界：使用真实 `definitions.objectMeta` 与基础模板；该隔离 Chart 只证明当前模板行为，不替代 `/opsx:ck:publish`。
