# Gateway API ReferenceGrant 设计

## 技术目标

- capability：`gateway-api.policySecurity.referenceGrant`
- artifact-type：Helm 命名模板（Gateway API 扩展资源层）
- target：`templates/extensions/gateway-api/PolicySecurity/_ReferenceGrant.tpl` 中的 `gateway-api.policySecurity.referenceGrant`

## 设计决策

### Decision: 固定顶层资源标识与字段顺序

- requirements：`ReferenceGrant 资源渲染`、`顶层资源标识与字段顺序`
- choice：固定输出 `gateway.networking.k8s.io/v1` 与 `ReferenceGrant`，顶层字段只按 `apiVersion`、`kind`、`metadata`、`spec` 顺序输出，不输出 `status` 与文档分隔符。
- rationale：Gateway API v1.7 参考规格定义该资源的固定 `apiVersion` 与 `kind`；draft 要求 `apiVersion`/`kind` 使用固定值。

### Decision: 资源身份控制键与 metadata 委托

- requirements：`顶层资源标识与字段顺序`、`metadata 渲染`
- choice：原地写入 `_kind`、`_rkind` 为 `ReferenceGrant` 并移除 `_pkind`，将 `.` 透传 `definitions.objectMeta`；解析失败或空输出以本模板 `metadata:` 前缀中断，非空结果输出为 `metadata`。
- rationale：draft 要求 `metadata` 复用 `definitions.objectMeta` 并透传 `.`；资源身份控制键遵循资源边界规则。

### Decision: spec 名称占位委托

- requirements：`spec 委托`
- choice：以相同 `.` 上下文调用 `gateway-api.policySecurity.referenceGrantSpec`，不创建该定义；解析失败或空输出以本模板 `spec:` 前缀中断，非空 map 输出为 `spec`。
- rationale：draft 只按名称占位引用且明确 `spec` 不能为空，该依赖按 unavailable 处理。

## 依赖契约

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`consume`
- input：`ReferenceGrant` 顶层上下文，含 `_kind`、`_rkind` 为 `ReferenceGrant`、已移除 `_pkind`，以及 `name`、`fullname`、`generateName`、`labels`、`annotations`、`namespace` 等 ObjectMeta 字段
- output：可嵌入 `metadata` 下的 ObjectMeta YAML 字段片段；非法入参中断渲染
- ownership：该模板负责 metadata 字段内容、名称与 namespace 规则；本模板负责委托、解析保护、空输出校验与输出 `metadata` 键

### Dependency: `gateway-api.policySecurity.referenceGrantSpec`

- availability：`unavailable`
- source：无
- operation：`consume`
- input：与 `gateway-api.policySecurity.referenceGrant` 相同的 `.` 上下文
- output：可嵌入 `spec` 下的 ReferenceGrantSpec YAML 字段片段；空内容由本模板中断
- ownership：该子模板负责 ReferenceGrantSpec 全部字段；本 change 不创建该模板，也不定义占位 `define`，未提供时由 Helm 以未定义模板中断渲染

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` 的返回值
- output：字符串 `true` 或 `false`
- ownership：该模板负责解析错误判定；本模板负责在判定为错误时中断

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：三元 `list <key> <value> <渲染模板>`，`key` 为 `metadata` 或 `spec`，`value` 为经 `fromYaml` 恢复的 map，渲染模板为 `base.map`
- output：单个字段 YAML 片段；渲染结果为空时不输出字段
- ownership：该模板负责字段渲染与空输出省略；本模板负责字段生效判断与键名

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：map 值，作为 `base.field` 的渲染模板
- output：缩进后的 map YAML；非 map 输入中断
- ownership：该模板负责最终类型门禁与渲染；本模板不重复 `kindIs` 检查

## 代码边界

### `templates/extensions/gateway-api/PolicySecurity/_ReferenceGrant.tpl`

- access：`write`
- operations：add 命名模板 `gateway-api.policySecurity.referenceGrant` 及其整体契约注释
- writable-scopes：`gateway-api.policySecurity.referenceGrant` 的 define 块与紧邻其上的整体契约注释

## 验证设计

- 最小有效输入：`/tmp/sd-kube-chart/` 最小 application Chart 提供同名 `gateway-api.policySecurity.referenceGrantSpec` fixture 与含 `name` 的上下文，执行 `helm template`；断言输出只含一个 `ReferenceGrant`，顶层字段依次为 `apiVersion: gateway.networking.k8s.io/v1`、`kind: ReferenceGrant`、`metadata`、`spec`，且 fixture 收到顶层 `.` 上下文。
- 较完整有效输入：输入 `name`、`namespace`、`labels`、`annotations`、`status` 与冲突的 `apiVersion`、`kind`、`_pkind`；断言 `metadata` 由真实 `definitions.objectMeta` 渲染并包含对应字段，`apiVersion` 与 `kind` 保持固定值，输出不含 `status` 与内部私有控制键。
- 关键失败输入：fixture 分别返回空内容与非法 YAML，断言渲染中断且错误信息包含 `[gateway-api.policySecurity.referenceGrant] spec`。
- 依赖边界：真实依赖为 `definitions.objectMeta` 与 `base.*`；`gateway-api.policySecurity.referenceGrantSpec` 为 unavailable，验证时由最小 application Chart 的同名 fixture 提供，fixture 只证明本模板的调用、非空校验与失败分支，不代表 ReferenceGrantSpec 集成。
