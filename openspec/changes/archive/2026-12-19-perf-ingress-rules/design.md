# 重构 Ingress rules 字符串简写设计

## 技术目标

- capability：`networking.ingressSpec`、`networking.ingressSpec.rule`
- artifact-type：`Helm library template`
- target：`templates/api-resources/Networking/_IngressSpec.tpl`

- capability：`base.env`
- artifact-type：`Helm library template`
- target：`templates/base/_env.tpl`

- capability：`networking.ingress`
- artifact-type：`stable example`
- target：`examples/Ingress.yaml`

- capability：`networking.ingress`
- artifact-type：`stable example documentation`
- target：`examples/README.md`

## 设计决策

### Decision: rules 条目专用正则

- requirements：`rules 抽象条目格式`
- choice：`K8S.INGRESS_RULE` 锚定完整条目，忽略大小写。捕获组 1 至 7 依次为 `pathType`、`path`、`resource.apiGroup`、`resource.kind`、`resource.name`、`service.name`、`service.port` 字符串。排除字段分隔符，保留路径自身的斜杠。
- rationale：固定正则集中 `base.env`；`K8S.INGRESS_BACKEND` 留给非目标的 `defaultBackend`，避免影响其解析。

### Decision: 条目解析与归一化边界

- requirements：`rules 抽象条目格式`
- choice：`networking.ingressSpec.rule` 按捕获值构造路径元素，保留 `path` 和 `resource.kind` 的原始拼写。仅对非空 `apiGroup`、资源名、服务名和端口名调用 `lower`。省略组名时不写入该键。纯数字端口写入 `port.number`。显式 `pathType` 由 `base.string.enum` 归一，省略时写入 `Prefix`。
- rationale：复用既有枚举归一与验证链，归一化边界保持在规则解析与聚合层，下游结构无需改动。

### Decision: 既有规则形态与下游委托保持

- requirements：`rules 既有形态保持`
- choice：`networking.ingressSpec` 的原生数组与对象 host 遍历逻辑保持，对象形态聚合时 host 保持原样；`networking.ingressSpec.rule` 继续输出 `{host, http: {paths: [...]}}` 交由 `definitions.ingressRule` 渲染；`defaultBackend`、`tls` 及相关模板不修改。
- rationale：draft 非目标明确不改 rules 之外字段与下游结构；保留现有形态判别与委托即可满足新条目格式。

### Decision: 示例与说明更新

- requirements：`示例与说明同步`
- choice：在 `examples/Ingress.yaml` 的对象简写示例和 `examples/README.md` 的 Ingress 说明中展示两种新格式与分字段归一化规则，明确 `kind`、`path`、`host` 原样保留。移除旧 rules 条目语法，保留 `defaultBackend` 的关键字说明。
- rationale：验收要求 examples 与相关文档同步，静态说明必须与实现一致。

## 依赖契约

### Dependency: `base.env`

- availability：existing
- source：`templates/base/_env.tpl`
- operation：consume
- input：任意占位值，不读取内容
- output：静态 YAML map，含 `K8S.INGRESS_RULE` 与 `TYPES.POSITIVE_INT` 两个非空正则字符串
- ownership：复用 `base.env` 的返回契约和数字正则。本 change 仅在常量表新增 rules 专用键与注释，消费方负责匹配、捕获和报错

### Dependency: `networking.ingressSpec.rule`

- availability：existing
- source：`templates/api-resources/Networking/_IngressSpec.tpl`
- operation：update
- input：`dict`，含字符串 `host` 和已解码的单条简写字符串 `entry`
- output：可由 `fromYaml` 恢复的 `{host, http: {paths: [{path, pathType, backend}]}}`，空白或格式不匹配的入参中断
- ownership：本模板负责单条语法和字段归一化。父模板校验条目类型、聚合同一 host 的路径并委托结构渲染

### Dependency: `base.string.enum`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`list [string, 允许值列表]`；`pathType` 使用 `Exact`、`Prefix`、`ImplementationSpecific`
- output：官方拼写字符串；未命中时中断
- ownership：`base.string.enum` 负责大小写不敏感枚举归一；规则解析层负责省略默认值与传入时机

### Dependency: `base.get`

- availability：existing
- source：`templates/base/_get.tpl`
- operation：consume
- input：`list [上下文, "rules"]`
- output：YAML 字符串；缺失时为空输出
- ownership：`base.get` 负责取值与多数据源合并；本层负责形态判别与规则解析

### Dependency: `base.isFromYamlError` 与 `base.isFromYamlArrayError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`fromYaml` / `fromYamlArray` 返回值
- output：分别返回 `"true"` 或 `"false"`，表示对应解析结果是否为 Helm 错误。数组检查的入参必须为 slice
- ownership：二者负责识别解析错误；本层负责错误消息与分支选择

### Dependency: `base.field`

- availability：existing
- source：`templates/base/_field.tpl`
- operation：consume
- input：`list [key, value, 渲染模板]`；`rules` 使用 `base.slice`
- output：非空规则列表的 YAML 字段片段，非法参数或渲染失败时中断
- ownership：`base.field` 负责字段渲染；本层负责规则收集、去重、去空与生效判断

### Dependency: `base.slice`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：规则列表 slice
- output：序列化 YAML 字符串，空列表返回 `[]`，非 slice 时中断
- ownership：`base.slice` 负责 slice 类型门禁与序列化；本层负责元素内容归一化

### Dependency: `definitions.ingressRule`

- availability：existing
- source：`templates/api-resources/Definitions/_IngressRule.tpl`
- operation：consume
- input：归一化后的 `{host, http: {paths: [{backend, path, pathType}]}}` map
- output：IngressRule YAML 字段片段；非法入参中断
- ownership：`definitions.ingressRule` 负责 host 与 http 结构校验渲染；本层负责构造归一化规则对象

## 代码边界

### `templates/base/_env.tpl`

- access：write
- operations：`consume base.env`，本次变更相对版本库的写入仅含 `add K8S.INGRESS_RULE`，不重复添加已有键
- writable-scopes：`K8S.INGRESS_RULE` 常量及其注释

### `templates/api-resources/Networking/_IngressSpec.tpl`

- access：write
- operations：`update networking.ingressSpec.rule` 与 `networking.ingressSpec` 的对象形态 rules 聚合
- writable-scopes：`networking.ingressSpec.rule` 的契约注释与定义块（新正则匹配、归一化与路径元素构造）；`networking.ingressSpec` 对象形态 rules 聚合块

### `templates/base/_convert.tpl`

- access：read
- operations：`consume base.string.enum`、`consume base.isFromYamlError`、`consume base.isFromYamlArrayError`

### `templates/base/_get.tpl`

- access：read
- operations：`consume base.get`

### `templates/base/_field.tpl`

- access：read
- operations：`consume base.field`

### `templates/base/_types.tpl`

- access：read
- operations：`consume base.slice`

### `templates/api-resources/Definitions/_IngressRule.tpl`

- access：read
- operations：`consume definitions.ingressRule`

### `examples/Ingress.yaml`

- access：write
- operations：`update` Ingress 的 `rules` 对象简写示例
- writable-scopes：`rules` 注释中的对象写法说明与示例

### `examples/README.md`

- access：write
- operations：`update` Ingress 的 `rules` 简写说明
- writable-scopes：`networking.ingress` 注意事项中 `rules` 条目简写与大小写说明

## 验证设计

在 `/tmp/sd-kube-chart/perf-ingress-rules/` 的最小 application Chart 中执行 `helm template`，加载真实 `_IngressSpec.tpl`、`base.env` 及必要依赖，不以同名 fixture 替代。

- 最小有效输入用 `/API -> /ConfigMap/CFG` 检查两个可选捕获均为空时，输出显式 `Prefix`、原始路径和类型、小写资源名，省略 `apiGroup`。
- 较完整输入用 `eXaCt:/API -> EXAMPLE.COM/HTTPBackend/MAIN` 区分枚举归一、原样保留与小写转换。覆盖三种枚举、同一 host 多路径、数字与命名端口、箭头两侧有无空白、原生数组及 `defaultBackend`、`tls` 回归。
- 关键失败输入覆盖旧格式、缺少分隔符或字段、多余段、非法路径或枚举、分隔符两侧违规空白、空规则、host 值非数组、非字符串元素，以及保留大写 host 后的 RFC1123 校验失败。各场景均应中断并报错。
