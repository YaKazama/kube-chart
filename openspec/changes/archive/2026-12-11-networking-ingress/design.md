# networking.ingress 设计

## 技术目标

- capability：`networking.ingress`
- artifact-type：`Helm 命名模板`
- target：`templates/api-resources/Networking/_Ingress.tpl`，`define "networking.ingress"`

## 设计决策

### Decision: 顶层资源头部与上下文身份

- requirements：`渲染 networking.k8s.io/v1 Ingress`
- choice：在 `define "networking.ingress"` 内先将 `_rkind`、`_kind` 写为 `Ingress` 并移除用户数据中的 `_pkind`，随后按 `apiVersion`、`kind`、`metadata`、`spec` 顺序输出；头部使用字面量 `apiVersion: "networking.k8s.io/v1"` 与 `kind: "Ingress"`；`metadata` 与 `spec` 均以当前上下文 `.` 委托 `definitions.objectMeta` 与 `networking.ingressSpec`，两者用 `fromYaml` 恢复、以 `base.isFromYamlError` 排除解析错误并拒绝空输出，最终以 `base.field` + `base.map` 渲染。
- rationale：顶层资源模板必须固定输出 `apiVersion`/`kind` 并写入身份控制键；字段顺序取自本地 API 镜像 `openspec/references/kubernetes-api-v1.36.html` 的 Ingress 字段表；两个子结构都消费同一上下文，符合“`metadata` 与 `spec` 向下透传上下文 `.`”。

### Decision: IngressSpec 字段顺序与生效条件

- requirements：`渲染 IngressSpec`、`渲染 ingressClassName`
- choice：按 `defaultBackend`、`ingressClassName`、`rules`、`tls` 顺序处理；`defaultBackend` 与 `rules` 的 `base.get` 原始文本均 `trim` 后判空，两者皆空时 `fail`；`ingressClassName` 使用 `base.get` 的 `allowEmpty=false` 读取，缺失或 `null` 时为空输出且不渲染，显式空串或仅空白由 `base.get` 中断，非空时交 `base.string.normalize` 解码（数字、布尔等非字符串标量在此中断）并以 `quote` 渲染；`tls` 原始文本为空时不输出。
- rationale：字段顺序取自 `IngressSpec` 字段表；`base.get` 的 `allowEmpty=false` 已精确表达“缺失不报错、显式空串报错”，与 `core.podSpec`、`batch.jobSpec` 等既有调用一致，无需在本层重复区分缺失与空值。

### Decision: 输入形态判别

- requirements：`Ingress 输入形态判别与优先级`
- choice：`defaultBackend` 取 `base.get` 原始文本后先 `fromYaml`：有解析错误时按字符串简写解析，无解析错误时按原生 map 委托；`rules` 先判原始文本是否为空，为空即未提供；非空时先 `fromYaml`，成功即对象简写形态，失败再 `fromYamlArray`，仍失败时 `fail`；对象形态解析后规则数必须至少为 1，每个 host 值必须为非空数组且元素全为 string，否则 `fail`；原生数组长度必须至少为 1 且元素必须为非空 map，否则 `fail`；`tls` 取原始文本，为空或 `fromYamlArray` 后长度为 0 时视为未提供并不输出该字段，解析失败时 `fail`，其余逐元素以 `kindIs "string"` / `kindIs "map"` 分派，其他类型 `fail`。
- rationale：`fromYaml` 只在文档为 map 时成功，标量与序列一律返回错误 map；`fromYamlArray` 只在文档为序列时成功。两者组合即可在不重复 `kindIs` 的前提下唯一确定形态，符合 YAML 解析保护约定。`fromYaml` 对空输入返回空 map 而非错误，因此必须在形态判别前用原始文本判空，避免把“未提供 `rules`”误判为“提供了空对象”。`base.get` 输出是 YAML 序列化文本，进入字符串简写分支前必须用 `base.string.normalize` 解码，避免把序列化引号带入简写。同一字段在多数据源出现异构值时沿用 `base.get` 的既有优先级，本层不新增冲突检测。

### Decision: 字符串简写解析

- requirements：`Ingress 字符串简写归一化`
- choice：在 `base.env` 的 `K8S` 段新增 `INGRESS_BACKEND`，以 `(?i)` 开头使关键字与 `pathType` 枚举大小写不敏感；单个表达式同时覆盖 `defaultBackend` 与 `rules` 条目，捕获组固定为 1 `path`、2 `pathType`、4 `resource.name`、5 `resource.kind`、6 `resource.apiGroup`、8 `service.name`、9 `service.port`；分隔符统一为 `[,\s]+` 且两端允许收尾分隔符，实现“逗号与空白等价、连续折叠、空段丢弃”；`resource` 与 `service` 分支互斥，多余段无法匹配即整体不匹配。`networking.ingressSpec` 消费该表达式时按用途施加额外约束：`defaultBackend` 要求捕获组 1 与 2 均为空，`rules` 条目要求捕获组 1 非空。
- rationale：项目规则要求固定正则集中在 `base.env`；共用同一表达式避免两处维护同一语法。分支互斥写法使“多余段即报错”由正则自身保证，无需额外的段数判断；路径必填与“`defaultBackend` 不得带前导 path”只需在消费层检查捕获组 1，无需第二条表达式。

### Decision: 简写归一化的产物形状

- requirements：`Ingress 字符串简写归一化`
- choice：`networking.ingressSpec` 负责把简写解析为与原生 map 相同的结构。`networking.ingressSpec.backend` 接收一段简写文本，用 `K8S.INGRESS_BACKEND` 匹配并返回 `{resource: {name, kind[, apiGroup]}}` 或 `{service: {name, port: {name|number}}}` 的 YAML map；`networking.ingressSpec.rule` 接收 `<host>` 与条目文本，返回 `{host, http: {paths: [{path[, pathType], ...后端字段}]}}`，省略 `pathType` 时取 `Prefix`；`networking.ingressSpec.tls` 接收元素文本，用 `base.slice.cleanup` + `SPLIT.SPACE_COMMA` 拆段，第 1 段为 `secretName`，其余为 `hosts`，无 `hosts` 时 `fail`，返回 `{hosts, secretName}` 的 YAML map。`<name|number>` 用 `mustRegexMatch TYPES.POSITIVE_INT` 判定为 `number`。对象形态 `rules` 通过 `range` 遍历 host 键（Helm 对 string 键按字典序迭代）逐条调用 `networking.ingressSpec.rule` 并收集为数组，再交给 `definitions.ingressRule`。
- rationale：父模板负责归一化为 map 后向下传递，子结构模板只需处理单一类型；三个辅助模板各自只被本文件使用，因此保留在同一文件内，不跨层扩散。`base.slice.cleanup` 已实现分隔符折叠、空段丢弃、去重与去空，无需在本层重复实现。端口号保持字符串形态交给 `base.port` 校验，避免在本层重复整数归一化。`range` 的字典序迭代直接满足“对象形态按 host 字典序输出”，无需额外排序调用。

### Decision: 不可复用 base.slice.quote

- requirements：`渲染 IngressTLS`、`渲染 IngressRule 与 HTTPIngressRuleValue`
- choice：`tls.hosts` 与规则内数组统一用 `base.field` + `base.slice` 渲染；`base.slice.quote` 明确不可复用。
- rationale：`base.slice.quote` 已标记弃用，其实现是对序列化文本全局替换单引号为双引号，会把含撇号的值改写为非法内容。`base.slice` 的 `toYamlPretty` 已对 `*.foo.com` 等以 `*` 起始的值自动加引号，满足“不得出现裸 `*` 起始 plain scalar”的要求。

### Decision: IngressServiceBackend 名称与 resource 委托

- requirements：`渲染 IngressServiceBackend`、`渲染 TypedLocalObjectReference`
- choice：`definitions.ingressServiceBackend` 的 `name` 经 `base.string.normalize` + `trim` 后为空即 `fail`，非空交 `base.rfc` 的 `1035` 模式并以 `quote` 渲染；`port` 用 `base.get` 的 `required=true` 取值后 `fromYaml`，解析错误即非对象并 `fail`，空 map 也 `fail`，非空时以 `base.map` 委托 `definitions.serviceBackendPort` 渲染结果恢复后输出。`definitions.ingressBackend` 的 `resource` 字段非空时直接以 `base.map` 形态委托既有 `definitions.typedLocalObjectReference`，本 change 不修改该模板。
- rationale：Service 名称校验与 `old.serviceReference` 保持一致，复用同一 RFC1035 模式即可，不复制正则。`resource` 已由既有模板完整覆盖三方字段的必填、类型与渲染，本层只负责互斥判断与委托；重新实现会违反“不内联同域已提供逻辑”。

### Decision: HTTPIngressPath 的 path 与 backend

- requirements：`渲染 HTTPIngressPath`
- choice：`definitions.httpIngressPath` 的 `backend` 用 `base.get` 的 `required=true` 取值后 `fromYaml`，解析错误即非对象并 `fail`，空 map 也 `fail`，非空时委托 `definitions.ingressBackend`；`pathType` 先解码并按枚举归一化；`path` 用 `base.string.normalize` + `trim`，为空时不输出，非空时以 `hasPrefix "/"` 判定，不满足即 `fail`，通过后以 `quote` 渲染。
- rationale：官方 `HTTPIngressPath.path` 为可选字段，仅在 `pathType` 为 `Exact` 或 `Prefix` 时语义上需要存在；规格只要求提供时以 `/` 开头，因此不做跨字段强制。`hasPrefix` 比正则更直白，且无需新增常量。

### Decision: host 与 secretName 校验

- requirements：`渲染 IngressRule 与 HTTPIngressRuleValue`、`渲染 IngressTLS`
- choice：host 先 `base.string.normalize` + `trim`，为空时 `fail`；含 `*.` 前缀时剥离该前缀后再校验；先以 `mustRegexMatch NET.IPV4` 拒绝 IPv4，再交 `base.rfc` 的 `1123sub` 模式完成分段、字符与 253 长度校验，校验通过后以 `quote` 渲染；`secretName` 直接交 `base.rfc` 的 `1123sub` 并以 `quote` 渲染；端口名复用 `K8S.IANA_SVC_NAME` 与 `K8S.IANA_SVC_NAME_LETTER`，并施加 15 字符上限。各处校验在所属字段内联，不新增跨结构的校验模板。
- rationale：`RFC1123_SUBDOMAIN` 已覆盖“`*` 必须为唯一最左标签”（其余位置不允许字符 `*`）与总长 253；单独 `*` 因无法匹配而失败；IPv4 字面量能通过子域名规则，必须先显式拒绝。两处属于不同字段的独立处理闭环，按规则不合并为跨字段批量处理。

### Decision: pathType 归一化

- requirements：`渲染 HTTPIngressPath`、`Ingress 字符串简写归一化`
- choice：原生与简写两条路径都在 `definitions.httpIngressPath` 收口——用 `base.string.normalize` 解码并 `trim` 后交 `base.string.enum`，允许值列表为 `Exact`、`Prefix`、`ImplementationSpecific`，再以 `base.field` 的允许值列表做大小写敏感终检。
- rationale：`base.string.enum` 已实现大小写不敏感匹配并返回官方拼写，避免在本层重复枚举比较；`base.field` 保留官方拼写终检，符合枚举渲染约定。

### Decision: 互斥与必填的失败口径

- requirements：`渲染 IngressBackend`、`渲染 ServiceBackendPort`
- choice：`definitions.ingressBackend` 先用 `fromYaml` 恢复 `resource` 与 `service`，两者同时非空时 `fail`，两者皆空时 `fail`；非空字段以 `base.map` 委托对应结构模板。`definitions.serviceBackendPort` 以 `base.get` 取 `name`、`number` 原始文本，`name` 经 `base.string.normalize` 解码、`number` 经 `base.scalar` 解码后各自 `trim` 判空，两者同时非空或皆空时 `fail`；`number` 交 `base.port` 校验范围。
- rationale：规格要求互斥与必填均中断，且不按官方字段先后静默取其一；对两个键各自判空即可同时覆盖“非对象”“空对象”“皆缺失”三类边界，无需额外的结构类型分支。`base.get` 输出是 YAML 序列化文本，`name` 与 `number` 分别需要字符串与标量解码，避免把序列化引号当作值内容。

### Decision: 数组去重与去空

- requirements：`渲染 IngressRule 与 HTTPIngressRuleValue`、`渲染 IngressTLS`
- choice：`networking.ingressSpec`、`definitions.httpIngressRuleValue` 与 `definitions.ingressTLS` 在渲染前对已渲染子结构统一执行 `mustUniq` + `mustWithout <list> (dict)`，再用 `base.field` + `base.slice` 输出。`definitions.httpIngressRuleValue` 的 `paths` 用 `base.get` 的 `required=true` 取值后 `fromYamlArray`，解析错误即 `fail`；`required=true` 已覆盖“缺失或空数组均中断”，因此不再重复长度判断。每个元素必须为非空 map，否则 `fail`，非空时委托 `definitions.httpIngressPath`。`definitions.ingressTLS` 的 `hosts` 用 `base.get` 的 `required=true` 取值后 `fromYamlArray`，逐元素校验域名后再去重去空。
- rationale：`base.slice` 只做类型门禁与序列化，不负责业务去重；`mustUniq` 对 map 与标量元素按值比较，`mustWithout (dict)` 剔除子模板空输出产生的空对象，满足“渲染前去重、去空”。`fromYamlArray` 对空输入返回空数组而非错误，因此必填非空判断依赖 `base.get` 的 `required=true` 而非重复的长度判断。

## 依赖契约

### Dependency: `base.get`

- availability：existing
- source：`templates/base/_get.tpl`
- operation：consume
- input：`list [上下文, 点分路径, (dict 选项)]`；`name`、`kind`、`pathType`、`backend`、`host`、`http`、`paths`、`resource`、`service`、`port`、`hosts`、`secretName` 使用 `required=true`；`ingressClassName` 使用 `allowEmpty=false`；其余字段使用默认可选模式。
- output：YAML 字符串；可选路径缺失时为空输出；必填路径缺失或为空时中断。
- ownership：`base.get` 负责多数据源取值、合并、类型转换与必填校验；本层负责形态判别、字段语义与渲染。

### Dependency: `base.field`

- availability：existing
- source：`templates/base/_field.tpl`
- operation：consume
- input：`list [key, value, 渲染模板, (允许值列表)]`；标量字段用 `quote`，`port.number` 用 `base.int`，`pathType` 使用 `base.string` 加允许值列表，map 字段用 `base.map`，数组字段用 `base.slice`。
- output：YAML 键值片段；值为空时不输出。
- ownership：`base.field` 负责单个键值渲染与枚举门禁；本层负责取值、归一化、生效判断与结构恢复。

### Dependency: `base.map`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：map。
- output：序列化 YAML 字符串；非 map 中断。
- ownership：`base.map` 负责 map 类型门禁与序列化；本层负责子模板输出的 YAML 恢复与空输出判断。

### Dependency: `base.slice`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：slice。
- output：序列化 YAML 字符串；非 slice 中断。
- ownership：`base.slice` 负责 slice 类型门禁与序列化；本层负责元素去重、去空与字段生效判断。

### Dependency: `base.string.normalize`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：YAML 标量文本字符串。
- output：解码后的 string；空输入或 null 返回空字符串；非法标量或非 string 中断。
- ownership：`base.string.normalize` 只负责标量解码；本层负责 trim、空值语义与格式校验。

### Dependency: `base.string.enum`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`list [待归一化字符串, 允许值列表]`。
- output：允许值列表中的官方拼写；未命中时中断。
- ownership：`base.string.enum` 负责大小写不敏感归一化；本层负责先解码与 trim，并把结果交给 `base.field` 终检。

### Dependency: `base.scalar` 与 `base.scalar.int`

- availability：existing
- source：`templates/base/_scalar.tpl`
- operation：consume
- input：YAML 标量文本。
- output：含 `kind` 与 `value` 的 map；`base.scalar.int` 输出十进制整数文本或空字符串。
- ownership：`base.scalar` 负责标量解码与类型分类；本层负责端口号字段的类型分派。

### Dependency: `base.port`

- availability：existing
- source：`templates/base/_validate.tpl`
- operation：consume
- input：int、int64、无小数 float64 或纯无符号十进制整数字符串。
- output：1 至 65535 的 int；越界或非整数中断。
- ownership：`base.port` 负责端口范围校验；本层负责必填、互斥与最终渲染。

### Dependency: `base.rfc`

- availability：existing
- source：`templates/base/_k8s.tpl`
- operation：consume
- input：`list [string, 模式]`；Service 名称与 `secretName` 使用 `1123sub`，host 剥离可选 `*.` 前缀后使用 `1123sub`。
- output：校验通过的 string；空值、不匹配或超长时中断。
- ownership：`base.rfc` 负责 RFC 正则与长度校验；本层负责 host 的前缀剥离、IPv4 拦截与非空判断。

### Dependency: `base.slice.cleanup`

- availability：existing
- source：`templates/base/_collection.tpl`
- operation：consume
- input：`list [字符串, 分隔符正则, ...]`；分隔符使用 `SPLIT.SPACE_COMMA`。
- output：去重去空后的 YAML 数组文本。
- ownership：`base.slice.cleanup` 负责拆分、去重与去空；本层负责段位语义（第 1 段为 `secretName`）。

### Dependency: `base.isFromYamlError` 与 `base.isFromYamlArrayError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`fromYaml` / `fromYamlArray` 的返回值。
- output：布尔字符串。
- ownership：二者负责识别 Helm 解析错误形态；本层负责失败消息与形态分派。

### Dependency: `base.env`

- availability：existing
- source：`templates/base/_env.tpl`
- operation：add
- input：`""`；经 `fromYaml` 恢复常量 map。
- output：常量 map；新增键 `K8S.INGRESS_BACKEND`。
- ownership：`base.env` 负责集中常量结构；本层只读取目标键并传给 `mustRegexMatch`/`mustRegexReplaceAll`。

### Dependency: `definitions.objectMeta`

- availability：existing
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：consume
- input：可写 map 上下文，含 metadata 字段与 `_kind`、`_rkind` 控制键。
- output：metadata YAML map；`Ingress` 身份沿用既有名称与 namespace 规则。
- ownership：`definitions.objectMeta` 负责名称、标签、注解与 namespace 渲染；本层只写入身份控制键。

### Dependency: `definitions.typedLocalObjectReference`

- availability：existing
- source：`templates/api-resources/Definitions/_TypedLocalObjectReference.tpl`
- operation：consume
- input：归一化 map，含可选 `apiGroup`、必填 `kind`、必填 `name`。
- output：按 `apiGroup`、`kind`、`name` 顺序输出的 YAML 字段片段。
- ownership：该模板负责三字段的必填、类型与渲染；`definitions.ingressBackend` 负责互斥分派。

### Dependency: `definitions.ingressBackend`

- availability：existing
- source：`templates/api-resources/Definitions/_IngressBackend.tpl`
- operation：add
- input：归一化 map，`resource` 与 `service` 互斥必填。
- output：按 `resource`、`service` 顺序输出的 YAML 字段片段；互斥或皆空时中断。
- ownership：本 change 新增该模板，负责互斥判断与委托；被委托模板负责自身字段。

### Dependency: `definitions.ingressServiceBackend`

- availability：existing
- source：`templates/api-resources/Definitions/_IngressServiceBackend.tpl`
- operation：add
- input：归一化 map，必填 `name` 与必填非空 `port` 对象。
- output：按 `name`、`port` 顺序输出的 YAML 字段片段。
- ownership：本 change 新增该模板，负责 `name` 的 RFC1035 校验与 `port` 的委托。

### Dependency: `definitions.serviceBackendPort`

- availability：existing
- source：`templates/api-resources/Definitions/_ServiceBackendPort.tpl`
- operation：add
- input：归一化 map，`name` 与 `number` 互斥必填。
- output：只含 `name` 或 `number` 的 YAML 字段片段。
- ownership：本 change 新增该模板，负责端口互斥、端口名规则与端口号范围校验。

### Dependency: `definitions.ingressRule`

- availability：existing
- source：`templates/api-resources/Definitions/_IngressRule.tpl`
- operation：add
- input：归一化 map，必填 `host` 与必填非空 `http` 对象。
- output：按 `host`、`http` 顺序输出的 YAML 字段片段。
- ownership：本 change 新增该模板，负责 host 校验与 `http` 委托。

### Dependency: `definitions.httpIngressRuleValue`

- availability：existing
- source：`templates/api-resources/Definitions/_HTTPIngressRuleValue.tpl`
- operation：add
- input：归一化 map，必填非空 `paths` 数组。
- output：只含 `paths` 的 YAML 字段片段。
- ownership：本 change 新增该模板，负责 paths 元素分派、去重去空与渲染。

### Dependency: `definitions.httpIngressPath`

- availability：existing
- source：`templates/api-resources/Definitions/_HTTPIngressPath.tpl`
- operation：add
- input：归一化 map，必填 `pathType`、必填非空 `backend`、可选 `path`。
- output：按 `backend`、`path`、`pathType` 顺序输出的 YAML 字段片段。
- ownership：本 change 新增该模板，负责 pathType 归一化、path 斜杠校验与 backend 委托。

### Dependency: `definitions.ingressTLS`

- availability：existing
- source：`templates/api-resources/Definitions/_IngressTLS.tpl`
- operation：add
- input：归一化 map，必填 `hosts` 数组与必填 `secretName`。
- output：按 `hosts`、`secretName` 顺序输出的 YAML 字段片段。
- ownership：本 change 新增该模板，负责 hosts 元素校验与 secretName 校验。

### Dependency: `networking.ingressSpec`

- availability：existing
- source：`templates/api-resources/Networking/_IngressSpec.tpl`
- operation：add
- input：当前上下文 `.`。
- output：按 `defaultBackend`、`ingressClassName`、`rules`、`tls` 顺序输出的 YAML 字段片段。
- ownership：本 change 新增该模板，负责形态判别、简写归一化、生效条件与数组去重去空。

## 代码边界

### `templates/api-resources/Networking/_Ingress.tpl`

- access：write
- operations：新增 `define "networking.ingress"`。
- writable-scopes：新文件中的 `define "networking.ingress"` 及其字段处理。

### `templates/api-resources/Networking/_IngressSpec.tpl`

- access：write
- operations：新增 `define "networking.ingressSpec"`、`define "networking.ingressSpec.backend"`、`define "networking.ingressSpec.rule"` 与 `define "networking.ingressSpec.tls"`。
- writable-scopes：新文件中的全部 `define` 及其字段处理。

### `templates/api-resources/Definitions/_IngressBackend.tpl`

- access：write
- operations：新增 `define "definitions.ingressBackend"`。
- writable-scopes：新文件中的 `define "definitions.ingressBackend"` 及其字段处理。

### `templates/api-resources/Definitions/_IngressServiceBackend.tpl`

- access：write
- operations：新增 `define "definitions.ingressServiceBackend"`。
- writable-scopes：新文件中的 `define "definitions.ingressServiceBackend"` 及其字段处理。

### `templates/api-resources/Definitions/_ServiceBackendPort.tpl`

- access：write
- operations：新增 `define "definitions.serviceBackendPort"`。
- writable-scopes：新文件中的 `define "definitions.serviceBackendPort"` 及其字段处理。

### `templates/api-resources/Definitions/_IngressRule.tpl`

- access：write
- operations：新增 `define "definitions.ingressRule"`。
- writable-scopes：新文件中的 `define "definitions.ingressRule"` 及其字段处理。

### `templates/api-resources/Definitions/_HTTPIngressRuleValue.tpl`

- access：write
- operations：新增 `define "definitions.httpIngressRuleValue"`。
- writable-scopes：新文件中的 `define "definitions.httpIngressRuleValue"` 及其字段处理。

### `templates/api-resources/Definitions/_HTTPIngressPath.tpl`

- access：write
- operations：新增 `define "definitions.httpIngressPath"`。
- writable-scopes：新文件中的 `define "definitions.httpIngressPath"` 及其字段处理。

### `templates/api-resources/Definitions/_IngressTLS.tpl`

- access：write
- operations：新增 `define "definitions.ingressTLS"`。
- writable-scopes：新文件中的 `define "definitions.ingressTLS"` 及其字段处理。

### `templates/base/_env.tpl`

- access：write
- operations：在 `K8S` 下新增 `INGRESS_BACKEND`。
- writable-scopes：新增键 `K8S.INGRESS_BACKEND`；不修改既有键。

### `templates/base/_get.tpl`

- access：read
- operations：`consume base.get` 的取值、必填、类型与返回边界。

### `templates/base/_field.tpl`

- access：read
- operations：`consume base.field` 的键值渲染与 `quote`、`base.int`、`base.map`、`base.slice` 分派契约。

### `templates/base/_types.tpl`

- access：read
- operations：`consume base.map` 与 `base.slice` 的序列化与类型门禁契约。

### `templates/base/_convert.tpl`

- access：read
- operations：`consume base.string.normalize`、`base.string.enum`、`base.isFromYamlError`、`base.isFromYamlArrayError` 契约。

### `templates/base/_scalar.tpl`

- access：read
- operations：`consume base.scalar` 与 `base.scalar.int` 的解码与类型分类契约。

### `templates/base/_validate.tpl`

- access：read
- operations：`consume base.port` 的端口范围校验契约。

### `templates/base/_k8s.tpl`

- access：read
- operations：`consume base.rfc` 的 `1123sub` 模式契约。

### `templates/base/_collection.tpl`

- access：read
- operations：`consume base.slice.cleanup` 的拆分、去重与去空契约。

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：read
- operations：`consume definitions.objectMeta` 的 `Ingress` 身份渲染契约。

### `templates/api-resources/Definitions/_TypedLocalObjectReference.tpl`

- access：read
- operations：`consume definitions.typedLocalObjectReference` 的字段契约。

## 验证设计

- 最小有效输入：`networking.ingress` 传入 `name` 与 `defaultBackend` 的 `service` 对象形态，验证固定头部、metadata 与 `spec.defaultBackend`。
- 较完整有效输入：`ingressClassName`、原生 `rules`（含 `path`、`pathType`、`resource` 与 `service` 两种 backend）、原生 `tls`，验证字段顺序与嵌套结构。
- 简写形态：`defaultBackend` 为 `service web 80`、`service,web,http`、`resource cfg ConfigMap apps`；`rules` 为对象形式并含 `*.foo.com` 键；`tls` 为 `my-secret, *.foo.com, bar.com` 与原生对象混排。
- 关键失败：`spec` 为空、`rules: []`、`rules` 元素非对象、`paths: []`、`pathType: Regex`、`path` 不以 `/` 开头、`resource` 与 `service` 并存、`port` 的 `name` 与 `number` 并存、`number: 0`、`secretName` 非法、`hosts` 为 `[]`、`hosts` 含 IPv4、`defaultBackend` 带前导 path、简写含多余段、`tls` 元素非 string 非 map。
- `definitions.*` 直接调用：分别覆盖 `ingressBackend`、`ingressServiceBackend`、`serviceBackendPort`、`ingressRule`、`httpIngressRuleValue`、`httpIngressPath`、`ingressTLS` 的最小有效、可选字段省略与关键失败。
- `base.env` 的 `K8S.INGRESS_BACKEND` 必须加载真实实现，不得用同名 fixture 替代。
- 所有场景在 `/tmp/sd-kube-chart/` 新建的最小 application Chart 中执行 `helm template`，加载当前 change 变更的真实模板。
