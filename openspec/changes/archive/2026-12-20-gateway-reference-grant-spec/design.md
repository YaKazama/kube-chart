# Gateway API ReferenceGrantSpec 设计

## 技术目标

- capability：`gateway-api.policySecurity.referenceGrantSpec`
- artifact-type：Helm 命名模板（Gateway API 资源 spec 片段）
- target：`templates/extensions/gateway-api/PolicySecurity/_ReferenceGrantSpec.tpl` 中的 `gateway-api.policySecurity.referenceGrantSpec`

- capability：`gateway-api.definitions.referenceGrantFrom`
- artifact-type：Helm 命名模板（Gateway API 结构层）
- target：`templates/extensions/gateway-api/Definitions/_ReferenceGrantFrom.tpl` 中的 `gateway-api.definitions.referenceGrantFrom`

- capability：`gateway-api.definitions.referenceGrantTo`
- artifact-type：Helm 命名模板（Gateway API 结构层）
- target：`templates/extensions/gateway-api/Definitions/_ReferenceGrantTo.tpl` 中的 `gateway-api.definitions.referenceGrantTo`

## 设计决策

### Decision: 分组目录与模板归属

- requirements：`ReferenceGrantSpec 渲染与字段顺序`、`from 子模板字段校验与渲染`、`to 子模板字段校验与渲染`
- choice：`referenceGrantSpec` 位于 `PolicySecurity/`；`ReferenceGrantFrom`、`ReferenceGrantTo` 作为无单一顶级资源分类的共用结构归入 `Definitions/`，命名为 `gateway-api.definitions.referenceGrantFrom`、`gateway-api.definitions.referenceGrantTo`。
- rationale：目录与模板命名遵循 Gateway API 项目分组规则；无单一顶级资源分类的共用结构归入 `Definitions`。

### Decision: 父级归一化与数量边界

- requirements：`from 与 to 输入形态与必填`、`字符串简写归一化`、`归一化去空、去重与数量边界`
- choice：`referenceGrantSpec` 经 `base.get` 必填读取 `from`/`to` 后要求数组，非数组中断；逐项把 string 按 `GATEWAY.REFERENCE_GRANT` 正则归一化为 map 并跳过空项，委托 from/to 子模板；结果经 `mustCompact`、`mustUniq` 去空去重并校验 1～16 项。
- rationale：遵循 draft 的父级归一化职责；与既有 `tcpRouteSpec` 数组字段的收集、去重与数量校验模式一致。

### Decision: 简写正则常量

- requirements：`字符串简写归一化`
- choice：在 `base.env` 的 `GATEWAY.REFERENCE_GRANT` 下新增全量锚定 `FROM`、`TO` 常量；分隔符为无空格 `/`，`FROM` 捕获 group、kind、namespace，`TO` 捕获 group、kind 与可选 name，group 允许空捕获。
- rationale：正则统一归属 `base.env`；捕获组不含分隔符，字段格式校验由 from/to 子模板承担。

### Decision: from 字段校验与渲染

- requirements：`from 子模板字段校验与渲染`
- choice：`group` 必填且允许显式空字符串（输出 `group: ""`），非空按 `GATEWAY.SECTION_NAME` 校验并转小写；`kind` 必填按 `GATEWAY.KIND` 校验并保留拼写；`namespace` 必填按 `GATEWAY.NAMESPACE` 校验并转小写；按官方字段顺序输出。
- rationale：与既有 `gateway-api.definitions.backendRef` 的 Group、Kind、Namespace 校验和归一化基线一致。

### Decision: to 字段校验与渲染

- requirements：`to 子模板字段校验与渲染`
- choice：`group`、`kind` 必填并与 from 使用相同校验及归一化规则；`name` 可选，缺失或 null 省略，提供时校验 1～253 字符并保留原拼写。
- rationale：与 `backendRef` 的 ObjectName 长度校验一致；官方 `ReferenceGrantTo` 仅 `name` 可选。

## 依赖契约

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`update`
- input：任意占位值，不读取内容
- output：可由 `fromYaml` 解析的常量 Map；新增 `GATEWAY.REFERENCE_GRANT.FROM` 与 `GATEWAY.REFERENCE_GRANT.TO`，保留现有常量
- ownership：`base.env` 拥有常量声明；业务模板只读取上述两个键，不复制正则

### Dependency: `gateway-api.definitions.referenceGrantFrom`

- availability：`unavailable`
- source：无
- operation：`add`
- input：归一化后的 `ReferenceGrantFrom` 对象 map，包含 `group`、`kind`、`namespace`
- output：按 `group`、`kind`、`namespace` 顺序的 YAML 字段片段；必填缺失、类型或格式非法时中断
- ownership：该子模板负责字段取值、校验、大小写归一化与输出；本 change 新增实现，父模板负责字符串简写解析、去空去重与数量校验

### Dependency: `gateway-api.definitions.referenceGrantTo`

- availability：`unavailable`
- source：无
- operation：`add`
- input：归一化后的 `ReferenceGrantTo` 对象 map，包含 `group`、`kind` 与可选 `name`
- output：按 `group`、`kind`、`name` 顺序的 YAML 字段片段；必填缺失、类型或格式非法时中断
- ownership：该子模板负责字段取值、校验、大小写归一化与输出；本 change 新增实现，父模板负责字符串简写解析、去空去重与数量校验

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- contract：`openspec/references/core-capabilities.md` 的 `base.get` 调用契约；`from`、`to`、`kind`、`namespace` 使用必填模式，可选字段使用默认模式

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- contract：`openspec/references/core-capabilities.md` 的 `base.field` 调用契约

### Dependency: `base.slice`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- contract：`templates/base/_types.tpl` 的 `base.slice` 契约注释

### Dependency: `base.rawString`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- contract：`templates/base/_convert.tpl` 的 `base.rawString` 契约注释

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- contract：`templates/base/_convert.tpl` 的 `base.string.normalize` 契约注释

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- contract：`templates/base/_convert.tpl` 的 `base.isFromYamlError` 契约注释

### Dependency: `base.isFromYamlArrayError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- contract：`templates/base/_convert.tpl` 的 `base.isFromYamlArrayError` 契约注释

## 代码边界

### `templates/base/_env.tpl`

- access：`write`
- operations：update `GATEWAY` 下新增 `REFERENCE_GRANT.FROM` 与 `REFERENCE_GRANT.TO` 常量
- writable-scopes：`GATEWAY.REFERENCE_GRANT` 常量块

### `templates/extensions/gateway-api/Definitions/_ReferenceGrantFrom.tpl`

- access：`write`
- operations：add 命名模板 `gateway-api.definitions.referenceGrantFrom` 及其整体契约注释
- writable-scopes：`gateway-api.definitions.referenceGrantFrom` 的 define 块与紧邻其上的整体契约注释

### `templates/extensions/gateway-api/Definitions/_ReferenceGrantTo.tpl`

- access：`write`
- operations：add 命名模板 `gateway-api.definitions.referenceGrantTo` 及其整体契约注释
- writable-scopes：`gateway-api.definitions.referenceGrantTo` 的 define 块与紧邻其上的整体契约注释

### `templates/extensions/gateway-api/PolicySecurity/_ReferenceGrantSpec.tpl`

- access：`write`
- operations：add 命名模板 `gateway-api.policySecurity.referenceGrantSpec` 及其整体契约注释
- writable-scopes：`gateway-api.policySecurity.referenceGrantSpec` 的 define 块与紧邻其上的整体契约注释

## 验证设计

- 最小与完整有效输入：`/tmp/sd-kube-chart/gateway-reference-grant-spec/` 最小 application Chart 装载真实 `templates/` 依赖，`helm template` 渲染 object 与 string 混写的数组、空 `group`、`to.name`、大小写归一化、重复去重与空项丢弃输入；断言字段顺序与等价渲染一致，并经顶层 `gateway-api.policySecurity.referenceGrant` 渲染完整资源。
- 关键失败输入：缺失 `from`/`to`、非数组顶层输入与非法元素类型、非法简写、空数组或去空后为空、超过 16 项，以及 from/to 字段缺失与非法 `group`/`kind`/`namespace`/`name`；断言中断且错误包含对应模板前缀或字段路径。
- 简写正则与回归：加载真实 `templates/base/_env.tpl`，覆盖 `GATEWAY.REFERENCE_GRANT.FROM`/`TO` 的典型匹配、空首段、可选 `name` 捕获为空、不匹配与非法输入类型；确认既有 `gateway-api.policySecurity.referenceGrant` 渲染无回归。
- 依赖边界：全部为真实实现，无 fixture；`Definitions/_ReferenceGrantFrom.tpl`、`Definitions/_ReferenceGrantTo.tpl` 与 `PolicySecurity/_ReferenceGrantSpec.tpl` 同属本 change 新增并一起验证。
