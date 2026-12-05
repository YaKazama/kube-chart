# core.configMap 设计

## 技术目标

- capability：`core.configMap`
- artifact-type：Kubernetes 资源模板与共享正则常量
- target：`templates/api-resources/Core/_ConfigMap.tpl` 中的 `core.configMap`

## 设计决策

### Decision: 资源标识与 metadata

- requirements：`资源标识与 metadata`
- choice：固定输出 `apiVersion: "v1"` 与 `kind: "ConfigMap"`；在根上下文原地设置 `_kind`、`_rkind` 为 `ConfigMap`，移除 `_pkind`；不单独读取或校验 name，直接将根上下文委托 `definitions.objectMeta`，由该共享能力处理 `name` / `fullname` / `generateName`、`labels`、`annotations`、`namespace` 与默认值；最终用 `base.field` + `base.map` 输出 metadata，并将 metadata 放在字段末尾。
- rationale：用户要求 name 由 `definitions.objectMeta` 处理；项目规则要求 Kubernetes 名称与标签使用共享 ObjectMeta 入口；共享入口负责 metadata 格式、名称规则、默认值和失败边界。

### Decision: data 与 binaryData 条目解析

- requirements：`data 与 binaryData`、`文件引用`
- choice：在 `_ConfigMap.tpl` 新增 `core.configMap.entries`，入参为 `dict "ctx" <上下文> "field" <data|binaryData> "fileRefs" <dataFileRefs|binaryDataFileRefs>`。先读取 `*FileRefs` 并调用 `base.fileRefs`；输出非空时使用，否则回退内联字段。用 `fromYaml` 和 `base.isFromYamlError` 恢复为对象，逐项校验键为 string 且匹配 `K8S.CONFIG_MAP_KEY`、值为 string。返回对象的 `toYamlPretty` 输出；无来源返回空字符串，空对象返回 `"{}"`。
- rationale：`data` 与 `binaryData` 的解析闭环同构，收敛为一处；`base.fileRefs` 已实现 containers 的 `filePath` / `fieldPaths`、路径边界、顺序合并和失败行为；不引入配置级 `key`。

### Decision: Base64 编码

- requirements：`data 与 binaryData`、`文件引用`
- choice：`core.configMap.entries` 只校验 `binaryData` 的输入值为 string；主模板对最终 `binaryData` 对象调用 `base.map.b64enc`，用 `fromYaml` 恢复编码后的对象，再通过 `base.field` + `base.map` 输出。内联值与 `binaryDataFileRefs` 解析值共用该路径。
- rationale：draft 要求统一在 `binaryData` 最终渲染时编码并优先复用公共模板；`base.map.b64enc` 已提供 map 值 Base64 编码，调用前已保证值为 string。

### Decision: 键校验常量

- requirements：`键校验`
- choice：在 `base.env` 的 `K8S` 下新增 `CONFIG_MAP_KEY`，值为 `"^(?:\\.?[-_a-zA-Z0-9][-._a-zA-Z0-9]*|\\.)$"`；该表达式无捕获组；`core.configMap.entries` 对 `data` 与 `binaryData` 的每个键使用 `mustRegexMatch` 校验。
- rationale：项目正则契约要求固定正则集中在 `base.env`；测试确认现有 `K8S.DATA_KEY` 只覆盖字符集、不能拒绝 `..` 前缀；候选新正则已在 Helm 中覆盖 `.`、`..` 前缀、空键、非法字符与合法边界用例。

### Decision: immutable 与输出

- requirements：`immutable`、`资源标识与 metadata`
- choice：`immutable` 用 `base.get` 取值、`base.scalar.bool` 归一化、`base.field` + `base.bool` 输出；字段顺序为 `apiVersion`、`kind`、`binaryData`、`data`、`immutable`、`metadata`；空 `data` / `binaryData` 不输出；不输出 `status` 或文档分隔符。
- rationale：复用既有布尔归一化与渲染能力；按 API 表顺序（apiVersion/kind 固定在前）输出，metadata 最后委托；空对象按未提供处理。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list [上下文, 点分路径, 可选选项 dict]`；`data`、`binaryData`、`dataFileRefs`、`binaryDataFileRefs` 与 `immutable` 按该调用契约读取；metadata 字段由 `definitions.objectMeta` 内部读取。
- output：YAML 字符串；非必填路径缺失时为空输出，必填路径缺失或为空时中断。
- ownership：`base.get` 负责来源优先级、别名、合并、必填与类型转换；`core.configMap` 负责本层字段语义。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list [键名, 值, 渲染模板, 可选允许值列表]`；用于 `metadata`、`immutable`、`data`、`binaryData`。
- output：YAML 键值片段；空渲染结果不输出字段。
- ownership：`base.field` 负责单字段渲染；`core.configMap` 负责字段生效判断和值类型门禁。

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：map。
- output：YAML 字符串；非 map 输入时中断。
- ownership：`base.map` 负责 map 类型门禁与序列化；`core.configMap` 传入已校验的对象。

### Dependency: `base.map.b64enc`

- availability：`existing`
- source：`templates/base/_collection.tpl`
- operation：`consume`
- input：值为标量的 map。
- output：键保持不变、值为 Base64 文本的 YAML 字符串。
- ownership：`base.map.b64enc` 负责 Base64 编码；`core.configMap` 在调用前保证值均为 string。

### Dependency: `base.fileRefs`

- availability：`existing`
- source：`templates/base/_fileRefs.tpl`
- operation：`consume`
- input：`list [上下文, 原始 YAML 字符串]`；原始字符串可解析为数组或 map。
- output：合并后的 YAML 字符串；无有效项时为空输出；非法路径、文件、字段或内容时中断。
- ownership：`base.fileRefs` 负责 `filePath` / `fieldPaths`、路径边界、文件读取与合并；`core.configMap` 负责来源优先级和目标对象类型校验。

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：任意值。
- output：`"true"` 或 `"false"`。
- ownership：`base.isFromYamlError` 负责解析错误判定；`core.configMap` 在恢复 map 后先排除错误。

### Dependency: `base.scalar.bool` 与 `base.bool`

- availability：`existing`
- source：`templates/base/_scalar.tpl`、`templates/base/_types.tpl`
- operation：`consume`
- input：`base.scalar.bool` 接受原始字符串或 `list [raw, insensitive]`；`base.bool` 接受 bool 或 `true`/`false` 字符串。
- output：`true` / `false` 文本或空字符串；非法输入中断。
- ownership：`base.scalar.bool` 负责布尔归一化，`base.bool` 负责最终类型门禁；`core.configMap` 负责 `immutable` 字段的生效判断。

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`add`
- input：无。
- output：常量 Map；新增 `K8S.CONFIG_MAP_KEY`，供 `core.configMap.entries` 读取。
- ownership：`base.env` 负责声明固定正则常量；`core.configMap` 负责读取并解释 ConfigMap 键语义。

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`consume`
- input：根上下文 map，包含 `_kind`、`_rkind`、`name` / `fullname` / `generateName`、可选 `annotations`、`labels`、`namespace`。
- output：metadata YAML 字段片段；名称无法生成或字段非法时中断。
- ownership：`definitions.objectMeta` 负责 metadata 全部字段格式、名称规则、默认标签与 namespace 规则；`core.configMap` 负责固定资源身份、移除 `_pkind` 和委托时机，不重复校验 name。

## 代码边界

### `templates/base/_env.tpl`

- access：`write`
- operations：`add K8S.CONFIG_MAP_KEY`
- writable-scopes：`K8S.CONFIG_MAP_KEY` 常量及其紧邻注释。

### `templates/api-resources/Core/_ConfigMap.tpl`

- access：`write`
- operations：`add core.configMap`、`add core.configMap.entries`
- writable-scopes：`core.configMap` 主模板、`core.configMap.entries` 辅助模板及其契约注释。

## 验证设计

- 在 `/tmp/sd-kube-chart/` 新建最小 application Chart，加载当前 Chart 的真实 `base.*`、`definitions.objectMeta` 和新增 `core.configMap`，不使用同名 fixture 替代被修改实现。
- 最小有效输入：仅 `name`，校验 `apiVersion: "v1"`、`kind: "ConfigMap"`、metadata 输出和共享 ObjectMeta 默认值。
- 字段顺序：同时提供 `binaryData`、`data`、`immutable` 与 metadata 字段时，校验输出顺序为 `apiVersion`、`kind`、`binaryData`、`data`、`immutable`、`metadata`。
- 较完整有效输入：根上下文的 labels、annotations、namespace，`immutable: false`，非空 `data` 与 `binaryData`，校验布尔输出、data 原样、binaryData Base64。
- 名称规则：校验 `name` / `fullname` / `generateName` 由 `definitions.objectMeta` 处理；`generateName` 加非空 labels 时输出 `metadata.generateName`；无可用名称来源时中断。
- 文件引用：在最小 Chart 中放置 fixture 文件，覆盖 `dataFileRefs` / `binaryDataFileRefs` 的优先、空对象、回退、路径逃逸、文件缺失、字段未命中和解析结果非对象；文件引用值同样参与 binaryData Base64。
- 键边界：加载真实 `base.env`，覆盖 `.`、`foo..bar`、`..foo`、`..`、`...`、空键、非法字符。
- 关键失败：无 `name` / `fullname` / `generateName`、metadata 字段类型非法、data/binaryData 非对象或值非 string、immutable 非布尔，均按预期中断。
