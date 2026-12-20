# Gateway API GatewayClass 模板设计

## 技术目标

- capability：`gateway-api.infrastructure.gatewayClass`
- artifact-type：`helm-library-template`
- target：`templates/extensions/gateway-api/Infrastructure/_GatewayClass.tpl`

## 设计决策

### Decision: 资源入口、扁平 Spec 与集群级 metadata

- requirements：`GatewayClass 资源入口与扁平 Spec 渲染`
- choice：顶层模板固定渲染 `apiVersion`、`kind`，委托 `definitions.objectMeta` 渲染 `metadata`，再以当前平铺上下文委托 `gateway-api.infrastructure.gatewayClassSpec` 渲染 `spec`，不要求输入 `spec` 外层键。
- rationale：与既有资源模板一致；固定节点身份并保持字段提级语义。

### Decision: 集群级 metadata 复用 ObjectMeta

- requirements：`GatewayClass 资源入口与扁平 Spec 渲染`
- choice：在 `definitions.objectMeta` 的集群级资源排除列表中补充 `GatewayClass`，沿用其既有名称与标签规则，只跳过 `namespace` 输出。
- rationale：复用共享 ObjectMeta 能力，避免在资源模板重复实现 metadata 规则。

### Decision: 模板与归一化分层

- requirements：`parametersRef 原生对象与抽象字符串`、`ParametersReference 字段校验与归一化`
- choice：`gateway-api.definitions.parametersReference` 负责原生对象字段校验与渲染；同文件 `gateway-api.definitions.parametersReference.normalize` 只把简写解析为对象 map；`gatewayClassSpec` 只做形态分派、空值判断与委托。
- rationale：沿用 `parentReference` 与 `backendRef` 的既有解析、校验边界隔离模式。

### Decision: parametersRef 形态分派与空值边界

- requirements：`parametersRef 原生对象与抽象字符串`
- choice：可选 `parametersRef` 缺失、`null` 或仅空白字符串时省略；非空输入用 `fromYaml` 区分对象与字符串，空对象中断，对象直接委托，字符串经 `base.string.normalize` 与 `.normalize` 后委托。
- rationale：统一原生与抽象输入的失败边界，避免空值被误渲染为对象。

### Decision: ParametersReference 字段校验与渲染

- requirements：`ParametersReference 字段校验与归一化`
- choice：`group` 必填并允许显式空串，非空时按 DNS 子域名校验并转小写；`kind`、`name` 必填并保留拼写；`namespace` 可选、非空时按单 DNS 标签校验并转小写；字段缺失或非法中断。
- rationale：按 Gateway API v1.7 官方字段约束统一归一化，复用既有 `GATEWAY` 常量格式。

### Decision: controllerName 与 description 校验

- requirements：`controllerName 与 description 校验`
- choice：`controllerName` 必填，按 `GATEWAY.GATEWAY_CLASS.CONTROLLER` 全量匹配且长度 1～253，保留原拼写；`description` 可选，trim 后超过 64 字符中断，空值省略。
- rationale：对应官方 MaxLength 与域前缀路径模式，避免臆造额外格式限制。

### Decision: 正则常量集中管理

- requirements：适用工程规则 `openspec/rules/helm-regex.md`
- choice：在 `base.env` 的 `GATEWAY.GATEWAY_CLASS` 下新增 `CONTROLLER` 与 `PARAMETERS_REF`；字段校验复用既有 `GATEWAY.SECTION_NAME`、`GATEWAY.KIND` 与 `GATEWAY.NAMESPACE`。
- rationale：符合项目正则集中契约，不内联表达式，也不改动既有键。

## 依赖契约

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`update`
- input：任意占位值；不读取内容。
- output：常量 YAML Map；新增 `GATEWAY.GATEWAY_CLASS` 子树（`CONTROLLER`、`PARAMETERS_REF`），既有键保持不变。
- ownership：`base.env` 只声明常量；新常量的格式语义与调用归属由本 change 的 Gateway API 模板负责。

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`update`
- input：当前资源上下文 map，包含 metadata 字段与 `_kind`、`_rkind` 身份键。
- output：ObjectMeta YAML 字段片段；`GatewayClass` 作为集群级资源时不输出 `namespace`。
- ownership：metadata 字段校验与渲染由 `definitions.objectMeta` 负责；本 change 只补充 `GatewayClass` 的集群级 namespace 排除规则。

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

### Dependency: `base.rawString`

- availability：`existing`
- operation：`consume`
- 契约：`templates/base/_convert.tpl` 的 `base.rawString` 整体契约，本次无差异。

### Dependency: `base.string.normalize`

- availability：`existing`
- operation：`consume`
- 契约：`openspec/references/core-capabilities.md` 的 YAML 标量归一化，本次无差异。

### Dependency: `base.isFromYamlError`

- availability：`existing`
- operation：`consume`
- 契约：`openspec/references/core-capabilities.md` 的 YAML 解析保护，本次无差异。

### Dependency: `gateway-api.infrastructure.gatewayClass`

- availability：`unavailable`
- source：无
- operation：`add`
- input：可写 map 上下文，包含 ObjectMeta 字段与 `GatewayClassSpec` 字段。
- output：包含 `apiVersion`、`kind`、`metadata` 与 `spec` 的 YAML 字符串；子模板输出异常时中断。
- ownership：固定资源身份、委托 metadata 与 spec 并封装成单个资源。

### Dependency: `gateway-api.infrastructure.gatewayClassSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：上下文 map，`GatewayClassSpec` 字段位于 `.`，与 metadata 字段同层。
- output：`GatewayClassSpec` YAML 字段片段；字段非法时中断。
- ownership：`controllerName`、`parametersRef`、`description` 的校验、形态分派与渲染。

### Dependency: `gateway-api.definitions.parametersReference`

- availability：`unavailable`
- source：无
- operation：`add`
- input：已归一化对象 map，包含必填 `group`、`kind`、`name` 与可选 `namespace`。
- output：不含列表标记的 YAML 字段片段；字段非法时中断。
- ownership：`ParametersReference` 字段校验、归一化与渲染。

### Dependency: `gateway-api.definitions.parametersReference.normalize`

- availability：`unavailable`
- source：无
- operation：`add`
- input：dict，包含字段路径 `key` 与抽象字符串 `value`。
- output：`ParametersReference` 对象 map YAML；格式不匹配时中断。
- ownership：`<name>[#namespace]/<kind>/<group>` 简写解析与尾随空组保留。

## 代码边界

### `templates/base/_env.tpl`

- access：`write`
- operations：在 `GATEWAY` 下新增 `GATEWAY_CLASS` 常量子树（`CONTROLLER`、`PARAMETERS_REF`）。
- writable-scopes：`GATEWAY` 映射内新增 `GATEWAY_CLASS` 子树，不修改既有键。

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`write`
- operations：在 `namespace` 契约注释与集群级资源排除列表中补充 `GatewayClass`。
- writable-scopes：`definitions.objectMeta` 的 `namespace` 字段契约注释及排除条件中的资源列表。

### `templates/extensions/gateway-api/Infrastructure/_GatewayClass.tpl`

- access：`write`
- operations：新增 `gateway-api.infrastructure.gatewayClass` 模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Infrastructure/_GatewayClassSpec.tpl`

- access：`write`
- operations：新增 `gateway-api.infrastructure.gatewayClassSpec` 模板。
- writable-scopes：整文件（新建）。

### `templates/extensions/gateway-api/Definitions/_ParametersReference.tpl`

- access：`write`
- operations：新增 `gateway-api.definitions.parametersReference` 与 `gateway-api.definitions.parametersReference.normalize` 模板。
- writable-scopes：整文件（新建）。

## 验证设计

- 真实依赖边界：所有场景加载真实 `templates/base`、`templates/api-resources/Definitions/_ObjectMeta.tpl`、修改后的 `_env.tpl` 与本 change 新建模板；不得用同名 fixture 替代被修改的 `base.env`、`ObjectMeta` 或新模板。
- 最小有效：单个扁平 `name` 与 `controllerName`，确认渲染出固定 `apiVersion`、`kind`、`metadata`、`spec`，无 `status` 且 `metadata` 不含 `namespace`。
- 较完整有效：同时提供 `parametersRef` 原生对象与抽象字符串等价输入、`description`、大小写归一与空 group 通过尾随空段表示；缺失、`null` 与空白 `description`/`parametersRef` 省略。
- 关键失败：`controllerName` 缺失、格式或长度非法；`description` 类型非法或超过 64 字符；`parametersRef` 空对象、非法类型或简写格式不匹配；`ParametersReference` 必填缺失、格式非法、超长；metadata 名称缺失。
- 正则边界：使用真实 `base.env` 覆盖 `GATEWAY_CLASS.CONTROLLER` 典型匹配与不匹配、`PARAMETERS_REF` 带/不带 namespace、尾随空 group、非法段与非法类型；并覆盖 `ParametersReference` 字段格式边界。
