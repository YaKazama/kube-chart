# core.namespace 设计

## 技术目标

- capability：`core.namespace`
- artifact-type：Helm 命名模板
- target：`templates/api-resources/Core/_Namespace.tpl`（`core.namespace`），并更新 `templates/api-resources/Definitions/_ObjectMeta.tpl`（`definitions.objectMeta`）

## 设计决策

### Decision: 名称解析与上下文隔离

- requirements：`Namespace 名称解析`
- choice：使用 `base.get` 分别读取 `namespace`、`fullname`、`name`，经 `base.string.normalize` 与 `trim` 后按 `namespace` > `fullname` > `name` 取首个非空值；对 `.` 使用 `omit` 复制出 objectMeta 上下文，移除三个名称键、对应 `*Alias` 与 `_pkind`，再设置 `_kind`、`_rkind` 为 `Namespace`，将选定值同时写入 `name` 与 `fullname`，其余字段保持不变。
- rationale：`fullname` 与 `name` 同值可遮蔽 `.Values`、`.Context` 中的同名来源，避免 `definitions.objectMeta` 的 `fullname` > `name` 规则覆盖已选名称；同时满足不向 objectMeta 传 `namespace`、其他字段原样透传。

### Decision: 名称校验与保留名称

- requirements：`Namespace 名称校验`
- choice：将解析值交给 `base.rfc` 的 `1123` 模式完成 RFC 1123 DNS Label 与 63 字符校验，再用 `eq` 拒绝 `default`、用 `hasPrefix` 拒绝 `kube-` 前缀。
- rationale：`base.rfc` 已实现 RFC 1123 正则与长度校验，并且不改变输入内容；保留名称策略属于 `core.namespace`。

### Decision: ObjectMeta Namespace 名称渲染

- requirements：`Namespace 名称校验`
- choice：`definitions.objectMeta` 在资源类型为 Namespace 时，以 `trim` 后的 `coalesce(fullname, name)` 作为名称值，交由 `base.rfc` 的 `1123` 模式渲染；其他资源继续使用 `base.name`。
- rationale：`base.name` 默认 RFC1035 模式要求首字符为字母，会拒绝 RFC 1123 允许的数字开头名称；`base.rfc` 的 `1123` 模式提供对应校验。

### Decision: ObjectMeta namespace 排除

- requirements：`Namespace 资源的 ObjectMeta 边界`
- choice：在 `definitions.objectMeta` 的 namespace 渲染排除列表中增加 `Namespace`。
- rationale：Namespace 是集群级资源，`metadata.namespace` 非法；该排除仅命中 Namespace，其他资源保持原行为；`.Values` 等数据源中的 `namespace` 也不会被渲染。

### Decision: 输出结构

- requirements：`Namespace 输出结构`
- choice：`core.namespace` 固定输出 `apiVersion: "v1"`、`kind: "Namespace"`，委托 `definitions.objectMeta` 渲染 metadata；用 `base.isFromYamlError` 排除解析错误并校验非空后，通过 `base.field` 输出 metadata；不渲染 `spec` 与 `status`。
- rationale：与 `core.configMap`、`core.secret` 的 apiVersion/kind/metadata 顺序和委托方式一致。

### Decision: 控制键

- requirements：`Namespace 输出结构`
- choice：传入 objectMeta 的上下文固定 `_kind`、`_rkind` 为 `Namespace`，并排除 `_pkind`；控制键不进入输出。
- rationale：`definitions.objectMeta` 以 `_kind` 判定资源身份并选择排除规则；`_pkind` 是既有兼容控制键。

## 依赖契约

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`update`
- input：metadata map；Namespace 场景包含 `_kind`、`_rkind` 与已解析并校验的 `name`、`fullname`（同值），不包含 `namespace`
- output：ObjectMeta YAML 字段片段；非法 YAML 或空输出由调用方处理
- ownership：objectMeta 负责 annotations、labels、name 渲染与 Namespace 的 namespace 排除；`core.namespace` 负责名称解析、保留名称策略、apiVersion/kind 与最终输出

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list [上下文, 点分路径, 选项]`
- output：YAML 字符串；路径缺失返回空输出，非法参数中断
- ownership：`base.get` 负责数据源、别名与类型处理；`core.namespace` 负责三字段优先级

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：YAML 标量文本
- output：解码后的 string；空字符串与 `null` 返回空字符串，非法标量或非 string 中断
- ownership：`base.string.normalize` 负责标量解码；`core.namespace` 负责 trim 与空值判定

### Dependency: `base.name`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：map 上下文，或 `list [上下文, 模式]`
- output：标准化并校验后的名称；缺失或不合法时中断
- ownership：非 Namespace 资源的名称渲染保持不变；Namespace 的 `metadata.name` 分支不使用该能力，labels 派生路径不变

### Dependency: `base.labels`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：map 上下文
- output：labels YAML；无标签时按既有规则派生 name 标签
- ownership：objectMeta 的 labels 渲染保持不变

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list [键名, 值, 渲染模板, 允许值列表]`
- output：YAML 键值对；空值不输出，非法参数中断
- ownership：`base.field` 负责字段渲染；`core.namespace` 负责 metadata 非空校验

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：map
- output：YAML 字符串；非 map 中断
- ownership：最终 map 类型门禁与序列化

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` 返回值
- output：布尔字符串
- ownership：只识别 YAML 解析错误形态

### Dependency: `base.rfc`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：string，或 `list [值, 模式]`
- output：校验通过的字符串；空值或不合法时中断
- ownership：`1123` 模式用于 Namespace 名称与 objectMeta 的 Namespace metadata.name 校验；generateName 的 `1035` 校验保持不变

## 代码边界

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`write`
- operations：在 namespace 排除列表中加入 `Namespace`；为 Namespace 增加读取 `fullname` 并委托 `base.rfc` 的名称渲染分支；同步模板行为说明
- writable-scopes：`definitions.objectMeta` 中 `_fullname` 读取、`$name` 渲染分支、namespace 排除条件，以及对应注释

### `templates/api-resources/Core/_Namespace.tpl`

- access：`write`
- operations：新增 `core.namespace`，完成名称解析、保留名称校验、objectMeta 上下文隔离、apiVersion/kind/metadata 输出
- writable-scopes：整个新文件

## 验证设计

- `/tmp/sd-kube-chart/` 最小 application Chart 通过真实 library Chart 依赖调用 `core.namespace`；分别只提供 `name`、`fullname`、`namespace`，验证优先级、`apiVersion: v1`、`kind: Namespace`、metadata 输出，以及无 `spec`、`status`、`metadata.namespace`。
- 同一 fixture 验证 `labels`、`annotations` 透传；验证 `123-demo` 成功，`default`、`kube-system`、`My-NS`、`bad_name` 和三个名称字段全空均渲染失败。
- 同一 fixture 调用 `core.configMap` 等非 Namespace 资源，验证 `metadata.namespace` 仍按原行为输出。
