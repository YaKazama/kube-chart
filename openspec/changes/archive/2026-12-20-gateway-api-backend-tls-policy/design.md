# Gateway API BackendTLSPolicy 模板设计

## 技术目标

- capability：`gateway-api.policySecurity.backendTLSPolicy`
- artifact-type：`helm-library-template`
- target：`templates/extensions/gateway-api/PolicySecurity/_BackendTLSPolicy.tpl`

## 设计决策

### Decision: 资源与 Spec 分层提级

- requirements：`BackendTLSPolicy 资源入口与字段提级`
- choice：顶层模板固定渲染 `apiVersion`、`kind`、委托 `definitions.objectMeta` 渲染 `metadata`，再以当前平铺上下文委托 `gateway-api.policySecurity.backendTLSPolicySpec` 渲染 `spec`，不要求输入 `spec` 外层键。
- rationale：与既有 Gateway API 资源模板一致，保持身份控制键与字段提级语义。

### Decision: 共享定义与归一化分层

- requirements：`targetRefs 原生对象与抽象字符串`、`validation 输入形式与互斥必填`、`caCertificateRefs 与 LocalObjectReference 简写`、`SubjectAltName 条件字段与 subject 映射`
- choice：每个 Definitions 结构模板负责原生对象字段校验与渲染，同文件同名 `.normalize` 定义只负责对应抽象字符串解析为对象 map；父模板只做形态分派、混写遍历与数组清洗后委托结构模板。
- rationale：沿用 `parentReference` / `backendRef` 既有模式，隔离解析与字段校验边界。

### Decision: targetRefs 同一目标冲突判定

- requirements：`targetRefs 同一目标选择冲突`
- choice：以规范化后的 `group`、`kind`、`name` 组成 target 身份；同一 target 首次出现的选择形态（是否含 `sectionName`）作为判定基准，混用形态立即 `fail`，相同 `sectionName` 去重，不同 `sectionName` 保留。
- rationale：满足 Gateway API target 唯一性与分区并存约束，且只按规范化结果比较。

### Decision: validation 互斥与枚举收口

- requirements：`validation 输入形式与互斥必填`、`SubjectAltName 条件字段与 subject 映射`
- choice：`wellKnownCACertificates` 经 `base.string.enum` 只收敛到 `System`；`caCertificateRefs` 清洗后为空视为未提供，与 `wellKnownCACertificates` 恰一非空才通过；`subjectAltNames` 按 `type` 只读取并渲染对应字段。
- rationale：统一枚举归一化入口，避免原生与抽象分支出现两套互斥与条件必填逻辑。

### Decision: 数组清洗与数量边界

- requirements：`targetRefs 原生对象与抽象字符串`、`caCertificateRefs 与 LocalObjectReference 简写`、`SubjectAltName 条件字段与 subject 映射`
- choice：所有数组项先丢弃 `null`、空对象与仅空白字符串，再按渲染结构去重；必填 `targetRefs` 清洗后校验 1～16，可选 `caCertificateRefs` 与 `subjectAltNames` 为空省略、非空分别校验不超过 8 与 5。
- rationale：统一去空去重与 API 数量边界，失败集中在字段闭环内。

### Decision: 正则常量集中管理

- requirements：适用工程规则 `openspec/rules/helm-regex.md`
- choice：在 `base.env` 的 `GATEWAY.BACKEND_TLS_POLICY` 下新增 `TARGET_REF`、`VALIDATION`、`LOCAL_OBJECT_REFERENCE`、`SUBJECT_ALT_NAME`、`PRECISE_HOSTNAME`、`ABSOLUTE_URI`、`ANNOTATION_KEY`；调用层只读这些键，复用既有 `GATEWAY.SECTION_NAME`、`GATEWAY.KIND`、`GATEWAY.HOSTNAME`。
- rationale：符合项目正则集中契约，不内联或复制表达式，也不改动既有键。

### Decision: options 校验与渲染

- requirements：`spec options 渲染`
- choice：`options` 以 map 恢复并校验属性数不超过 16、键匹配 `ANNOTATION_KEY` 且长度不超过 253、值为长度不超过 4096 的 string；空 map 省略，非空交给 `base.field` 的 `base.map` 渲染。
- rationale：按 Gateway API Spec 校验，复用既有 map 渲染与类型门禁能力。

## 依赖契约

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`update`
- input：任意占位值；不读取内容。
- output：常量 YAML Map；新增 `GATEWAY.BACKEND_TLS_POLICY` 子树，既有键保持不变。
- ownership：`base.env` 只声明常量；新常量的格式语义与调用归属由本 change 的 gateway-api 模板负责。

### Dependency: `base.get`

- availability：`existing`
- operation：`consume`
- 契约：`openspec/references/core-capabilities.md` 的 `base.get`，本次无差异。

### Dependency: `base.field`

- availability：`existing`
- operation：`consume`
- 契约：`openspec/references/core-capabilities.md` 的 `base.field`，本次无差异。

### Dependency: `base.map`

- availability：`existing`
- operation：`consume`
- 契约：`openspec/references/core-capabilities.md` 的 `base.field` 与渲染模板契约，本次无差异。

### Dependency: `base.slice`

- availability：`existing`
- operation：`consume`
- 契约：`openspec/references/core-capabilities.md` 的 `base.field` 与渲染模板契约，本次无差异。

### Dependency: `base.string`

- availability：`existing`
- operation：`consume`
- 契约：`openspec/references/core-capabilities.md` 的 `base.field` 默认渲染契约，本次无差异。

### Dependency: `base.rawString`

- availability：`existing`
- operation：`consume`
- 契约：`templates/base/_convert.tpl` 的 `base.rawString` 整体契约，本次无差异。

### Dependency: `base.string.normalize`

- availability：`existing`
- operation：`consume`
- 契约：`openspec/references/core-capabilities.md` 的 YAML 标量归一化，本次无差异。

### Dependency: `base.string.enum`

- availability：`existing`
- operation：`consume`
- 契约：`openspec/references/core-capabilities.md` 的 YAML 标量归一化与枚举归一化，本次无差异。

### Dependency: `base.isFromYamlError`

- availability：`existing`
- operation：`consume`
- 契约：`openspec/references/core-capabilities.md` 的 YAML 解析保护，本次无差异。

### Dependency: `base.isFromYamlArrayError`

- availability：`existing`
- operation：`consume`
- 契约：`openspec/references/core-capabilities.md` 的 YAML 解析保护，本次无差异。

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`consume`
- input：当前资源上下文 map，包含 metadata 字段与 `_kind`、`_rkind` 身份键。
- output：ObjectMeta YAML 字段片段；非法名称或字段中断。
- ownership：metadata 字段校验与渲染由 `definitions.objectMeta` 负责；本 change 只固定资源身份并委托。

### Dependency: `gateway-api.policySecurity.backendTLSPolicySpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：可写 map，包含与 metadata 同层的 `targetRefs`、`validation`、`options`。
- output：非空 BackendTLSPolicySpec YAML 字段片段；字段非法时中断。
- ownership：spec 字段提级渲染、`targetRefs` 与 `validation` 归一化委托及互斥校验收口。

### Dependency: `gateway-api.definitions.localPolicyTargetReferenceWithSectionName`

- availability：`unavailable`
- source：无
- operation：`add`
- input：已归一化对象 map，包含 `group`、`kind`、`name` 与可选 `sectionName`。
- output：不含列表标记的 YAML 字段片段；字段非法时中断。
- ownership：原生目标引用字段时间模式与取值校验、渲染。

### Dependency: `gateway-api.definitions.localPolicyTargetReferenceWithSectionName.normalize`

- availability：`unavailable`
- source：无
- operation：`add`
- input：dict，包含字段路径 `key` 与抽象字符串 `value`。
- output：LocalPolicyTargetReferenceWithSectionName 对象 map YAML；格式不匹配时中断。
- ownership：`<name>[#sectionName]/<kind>/<group>` 抽象字符串的语法解析与显式空组保留。

### Dependency: `gateway-api.definitions.backendTLSPolicyValidation`

- availability：`unavailable`
- source：无
- operation：`add`
- input：已归一化对象 map，包含 `hostname`、`caCertificateRefs`、`wellKnownCACertificates`、`subjectAltNames`。
- output：不含父级键的 YAML 字段片段；字段非法或互斥不满足时中断。
- ownership：validation 互斥必填、`hostname` 校验与子结构委托渲染。

### Dependency: `gateway-api.definitions.backendTLSPolicyValidation.normalize`

- availability：`unavailable`
- source：无
- operation：`add`
- input：dict，包含字段路径 `key` 与抽象 validation 字符串 `value`。
- output：BackendTLSPolicyValidation 对象 map YAML；格式不匹配时中断。
- ownership：两种 validation 抽象格式解析、`@` 分派及 `subject` 列表映射。

### Dependency: `gateway-api.definitions.localObjectReference`

- availability：`unavailable`
- source：无
- operation：`add`
- input：已归一化对象 map，包含 `group`、`kind`、`name`。
- output：不含列表标记的 YAML 字段片段；字段非法时中断。
- ownership：LocalObjectReference 字段校验与渲染。

### Dependency: `gateway-api.definitions.localObjectReference.normalize`

- availability：`unavailable`
- source：无
- operation：`add`
- input：dict，包含字段路径 `key` 与 `<group>/<kind>/<name>` 抽象字符串 `value`。
- output：LocalObjectReference 对象 map YAML；格式不匹配时中断。
- ownership：引用列表项语法解析与核心组空首段保留。

### Dependency: `gateway-api.definitions.subjectAltName`

- availability：`unavailable`
- source：无
- operation：`add`
- input：已归一化对象 map，包含 `type` 与按类型条件必填的 `hostname` 或 `uri`。
- output：不含列表标记的 YAML 字段片段；字段非法时中断。
- ownership：SubjectAltName 类型枚举、条件必填字段与取值校验、渲染。

### Dependency: `gateway-api.definitions.subjectAltName.normalize`

- availability：`unavailable`
- source：无
- operation：`add`
- input：dict，包含字段路径 `key` 与 `<type>:<hostname|uri>` 抽象字符串 `value`。
- output：SubjectAltName 对象 map YAML；格式不匹配时中断。
- ownership：subject 列表项类型与值切分。

## 代码边界

### `templates/base/_env.tpl`

- access：`write`
- operations：在 `GATEWAY` 下新增 `BACKEND_TLS_POLICY` 常量子树（`TARGET_REF`、`VALIDATION`、`LOCAL_OBJECT_REFERENCE`、`SUBJECT_ALT_NAME`、`PRECISE_HOSTNAME`、`ABSOLUTE_URI`、`ANNOTATION_KEY`）。
- writable-scopes：`GATEWAY` 映射内新增 `BACKEND_TLS_POLICY` 子树，不修改既有键。

### `templates/extensions/gateway-api/PolicySecurity/_BackendTLSPolicy.tpl`

- access：`write`
- operations：新增 `gateway-api.policySecurity.backendTLSPolicy` 模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/PolicySecurity/_BackendTLSPolicySpec.tpl`

- access：`write`
- operations：新增 `gateway-api.policySecurity.backendTLSPolicySpec` 模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_LocalPolicyTargetReferenceWithSectionName.tpl`

- access：`write`
- operations：新增 `gateway-api.definitions.localPolicyTargetReferenceWithSectionName` 与 `gateway-api.definitions.localPolicyTargetReferenceWithSectionName.normalize` 模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_BackendTLSPolicyValidation.tpl`

- access：`write`
- operations：新增 `gateway-api.definitions.backendTLSPolicyValidation` 与 `gateway-api.definitions.backendTLSPolicyValidation.normalize` 模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_LocalObjectReference.tpl`

- access：`write`
- operations：新增 `gateway-api.definitions.localObjectReference` 与 `gateway-api.definitions.localObjectReference.normalize` 模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_SubjectAltName.tpl`

- access：`write`
- operations：新增 `gateway-api.definitions.subjectAltName` 与 `gateway-api.definitions.subjectAltName.normalize` 模板。
- writable-scopes：整文件（新建）。

## 验证设计

- 真实依赖边界：所有场景加载真实 `templates/base`、`templates/api-resources/Definitions/_ObjectMeta.tpl`、修改后的 `_env.tpl` 与本 change 新建模板；不得用同名 fixture 替代被修改的 `base.env` 或新模板。
- 最小有效：单个抽象 `targetRefs` 与 `<hostname>@System` 的 `validation`，确认平铺输入渲染出完整资源且无 `status`。
- 较完整有效：混合原生与抽象 `targetRefs`、两种 `validation` 抽象字符串与原生对象等价、`caCertificateRefs`/`subjectAltNames`、`options`、去空去重与两类可选数组省略。
- 关键失败：同一 target 整资源与 `sectionName` 混用；必填/可选数组数量越界；`wellKnownCACertificates` 与 `caCertificateRefs` 同缺或同存；非法枚举、字段格式与元素类型；`options` 超限或键值非法。
- 正则边界：覆盖典型匹配、尾随空 group 与空核心组段、缺省 `@` 与空 `subject ()`/`@()` 可选捕获、不匹配字符串与非法输入类型；所有正则场景读取真实 `base.env`。
