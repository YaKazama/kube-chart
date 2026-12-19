# Gateway API v1.7 UDPRoute 设计

## 技术目标

- capability：`gateway-udp-route`
- artifact-type：Helm library Chart 命名模板与共用正则常量
- target：`gateway-api.routing.udpRoute`（`gateway.networking.k8s.io/v1` 的单个 UDPRoute）

## 设计决策

### Decision: 扩展目录及入口身份

- requirements：`资源入口与字段顺序`
- choice：命名空间从 `gateway-api` 起，逐级保留小写目录段。Routing 下的资源和规格使用 `gateway-api.routing`，Definitions 下的共享引用使用 `gateway-api.definitions`。能力名保留小驼峰，不增设别名。入口向局部 `.` 写入 UDPRoute 的 `_kind`、`_rkind`，向规格透传同一上下文。元数据委托使用剔除 `_pkind` 的上下文视图。
- rationale：遵循 [draft 的命名约束](draft.md#约束)和[资源身份边界](../../rules/helm-resources.md)，避免与 Kubernetes 的 `definitions.parentReference` 重名。

### Decision: 由字段所有者收敛输入类型

- requirements：`规则及后端集合`、`父引用与默认网关`、`引用字段与后缀`
- choice：规格模板拥有 spec 与唯一规则，负责规则头、后端分隔和数组约束。多类型字段用单键 YAML 包装恢复并检查真实类型，原生规则只接受对象后端。引用模板各自接收单项，负责简写与对象归一化。独立元素通过局部包装传递资源身份，仅读取传入数据。规则名和后端名相互隔离。
- rationale：数组与字符串共享字段处理，父层无需了解引用内部的捕获细节。Kubernetes 的 `definitions.parentReference` 要求 resource 字段，契约不同。

### Decision: 全量捕获与数字校验

- requirements：`规则及后端集合`、`父引用与默认网关`、`引用字段与后缀`、`端口和权重`
- choice：按[正则契约](../../rules/helm-regex.md)集中保存大小写不敏感、首尾锚定的表达式。枚举、端口和权重的合法范围直接进入对应表达式，允许十进制前导零。先用 mustRegexMatch 判定，再用 mustRegexReplaceAll 提取并 trim。对象与简写使用相同的标量约束，数字经过十进制归一化再输出。
- rationale：合法的空捕获须与不匹配分开。避免数字截断、八进制解释、只匹配部分输入或用空值掩盖错误。

### Decision: 保留字段存在性

- requirements：`引用字段与后缀`、`端口和权重`、`父引用与默认网关`
- choice：对引用对象先按常规别名规则取值。仅当 group 未命中时，检查该对象的字面 group 键是否确为零长字符串。简写以第二个斜杠识别显式组。零权重按数值字段是否存在判断。有效组、类型及路由命名空间只用于条件必填和父引用去重，不填回输出。
- rationale：现有 base.get 跳过空字符串，base.string 拒绝空字符串。空组、缺省组和零权重的含义不能合并。

### Decision: 结构渲染与字段顺序

- requirements：`资源入口与字段顺序`、`规则及后端集合`、`父引用与默认网关`、`引用字段与后缀`、`端口和权重`
- choice：按字段表顺序生成片段。字符串用带引号的 YAML 标量交 base.rawString，包括显式空组。结构片段恢复后经错误保护，由 base.field 与 base.map 或 base.slice 生成字段。对有序结构保留字段头，正文按原有序子片段与列表缩进排版，保证重新解析与结构渲染结果相等。元数据内部沿用 ObjectMeta 契约。
- rationale：集合渲染器使用 toYamlPretty，重新序列化会改变键序。复用已验证的子片段保留顺序，无需修改核心渲染器。

## 依赖契约

### Dependency: `gateway-api.routing.udpRoute`

- availability：`unavailable`
- source：无
- operation：`add`
- input：父 Chart 的可写局部 map，含 ObjectMeta 上下文字段和必填 `spec` 对象。
- output：一个完整且非空的资源 YAML，无文档分隔符。元数据或规格错误向上传播。
- ownership：固定头部、资源身份、元数据与规格委托。业务字段由下级结构负责。

### Dependency: `gateway-api.routing.udpRouteSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：入口透传的 `.`，按路径读取 `spec` 及其 `parentRefs`、`useDefaultGateways`、`rules`，规则内部读取 `name`、`backendRefs`。
- output：不含外层 spec 键的非空 YAML map 片段。规格、规则、数量、类型、枚举、重复父引用或下级错误均中断。
- ownership：规格层与规则层校验、分隔和排版。按有效身份四元组记录父引用的选择字段集合及值元组，省略命名空间按路由命名空间比较。

### Dependency: `gateway-api.definitions.parentReference`

- availability：`unavailable`
- source：无
- operation：`add`
- input：局部 map，`ref` 为单个父引用对象或字符串，`_rkind` 为入口身份。
- output：非空 ParentReference YAML map 片段，无列表标记。无效类型、语法、字段或端口中断。
- ownership：归一化父引用六字段及 sectionName，父资源组合约束留给规格模板。

### Dependency: `gateway-api.definitions.backendRef`

- availability：`unavailable`
- source：无
- operation：`add`
- input：局部 map，`ref` 为一个后端对象或从规则字符串拆出的单个后端，`_rkind` 为入口身份。
- output：非空 BackendRef YAML map 片段，无列表标记。无效类型、语法、字段、端口或权重中断。
- ownership：归一化后端六字段，按有效组和类型判定 Service 端口必填。规则分隔与数量归上层。

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`update`
- input：空字符串占位，仍不读取业务上下文。
- output：可由 fromYaml 恢复的非空常量 map，保留既有键和类型。新增键均为正则字符串。
- ownership：仅为 draft 要求的正则补充常量。表达式消费、错误处理与归一化归下表各模板。按[正则实现](../../references/template-snippets.md#正则实现)读取真实常量，禁止业务模板拼接表达式。

| 精确键路径 | 消费者与用途 |
| --- | --- |
| `GATEWAY.UDP_ROUTE.RULE` | `gateway-api.routing.udpRouteSpec` 捕获 1 规则名、2 后端串。无名称时首捕获为空 |
| `SPLIT.COMMA`（已有，只读） | `gateway-api.routing.udpRouteSpec` 用 mustRegexSplit 保留空项以便报错 |
| `GATEWAY.UDP_ROUTE.DEFAULT_GATEWAYS` | `gateway-api.routing.udpRouteSpec` 捕获 1 为 All 或 None，再按官方拼写归一化 |
| `GATEWAY.PARENT_REFERENCE` | `gateway-api.definitions.parentReference` 捕获 1～7 依次为 name、namespace、port、sectionName、kind、第二个斜杠、group |
| `GATEWAY.BACKEND_REF` | `gateway-api.definitions.backendRef` 捕获同上，第 4 项改为 weight |
| `GATEWAY.SECTION_NAME` | `gateway-api.routing.udpRouteSpec` 和 `gateway-api.definitions.parentReference` 校验规则及分区名，两种引用共用其非空组的点分标签约束 |
| `GATEWAY.KIND`、`GATEWAY.NAMESPACE` | 两种引用共用类型与命名空间格式校验 |
| `GATEWAY.PORT`、`GATEWAY.WEIGHT` | 两种引用校验端口，后端另校验权重。单值匹配与引用整体匹配均覆盖完整范围 |

引用捕获 2～5 缺失时省略，6 为空时省略组，6 非空且 7 为空时输出空组。仅有一个斜杠时 5 必须非空。正则内部用于范围和可选分支的括号不占用业务捕获编号。

### 只读依赖（existing + consume）

下表绑定实际 define、来源和契约。未列出的行为沿用[核心调用契约](../../references/core-capabilities.md)及各模板同名契约注释。

| define | source | 本次调用边界 |
| --- | --- | --- |
| `definitions.objectMeta` | `templates/api-resources/Definitions/_ObjectMeta.tpl` | 移除私有父身份后的资源上下文，输出 metadata 内层 YAML，名称、标签和命名空间错误透传 |
| `base.namespace` | `templates/base/_k8s.tpl` | 同一路由上下文得到用于父引用比较的有效命名空间，与元数据取值一致 |
| `base.get` | `templates/base/_get.tpl` | 上下文、路径与选项，返回 YAML 文本。必填字段启用 required，整数字段禁显式空串，私有身份禁别名 |
| `base.string.normalize`、`base.string.enum` | `templates/base/_convert.tpl` | 字符串标量解码，枚举用规范列表归一化，失败中断 |
| `base.isFromYamlError`、`base.isFromYamlArrayError` | `templates/base/_convert.tpl` | 对应 map 或数组恢复错误标志为文本 true 时中断 |
| `base.rawString` | `templates/base/_convert.tpl` | 传已经 quote 的单行标量，保持原样 |
| `base.scalar.int` | `templates/base/_scalar.tpl` | 数值字段原始 YAML 标量转十进制文本，非法类型中断 |
| `base.int`、`base.map`、`base.slice` | `templates/base/_types.tpl` | 渲染整数、已恢复的对象与数组，类型错误中断 |
| `base.field` | `templates/base/_field.tpl` | 字段名、已归一化值、渲染器，枚举另传官方允许列表。只对生效字段生成 YAML |

## 代码边界

### `templates/base/_env.tpl`

- access：`write`
- operations：`update base.env`
- writable-scopes：仅新增上表 `GATEWAY` 下的 9 个正则键和对应注释，不修改既有常量。

### `templates/extensions/gateway-api/Definitions/_ParentReference.tpl`

- access：`write`
- operations：`add gateway-api.definitions.parentReference`
- writable-scopes：整文件（新建），仅此主模板及契约注释。

### `templates/extensions/gateway-api/Definitions/_BackendRef.tpl`

- access：`write`
- operations：`add gateway-api.definitions.backendRef`
- writable-scopes：整文件（新建），仅此主模板及契约注释。

### `templates/extensions/gateway-api/Routing/_UDPRouteSpec.tpl`

- access：`write`
- operations：`add gateway-api.routing.udpRouteSpec`
- writable-scopes：整文件（新建），仅此主模板及契约注释。

### `templates/extensions/gateway-api/Routing/_UDPRoute.tpl`

- access：`write`
- operations：`add gateway-api.routing.udpRoute`
- writable-scopes：整文件（新建），仅此主模板及契约注释。

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`read`
- operations：`consume definitions.objectMeta`

### `templates/base/_k8s.tpl`

- access：`read`
- operations：`consume base.namespace`

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume base.get`

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume base.string.normalize, base.string.enum, base.isFromYamlError, base.isFromYamlArrayError, base.rawString`

### `templates/base/_scalar.tpl`

- access：`read`
- operations：`consume base.scalar.int`

### `templates/base/_types.tpl`

- access：`read`
- operations：`consume base.int, base.map, base.slice`

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume base.field`

## 验证设计

使用最小 application Chart，父级入口只构造局部上下文。装载四个真实模板、真实 base.env、ObjectMeta 和实际传递依赖，不使用同名 fixture。用 helm template 比较原始输出顺序与解析后的类型、值和键存在性。失败场景逐个执行，检查非零退出与对应原因。

| 组 | 场景与断言 |
| --- | --- |
| A 资源 | 最小资源、完整资源、冲突头部、私有键、未知字段、状态及连续渲染两份资源。以 `gateway-api.routing.udpRoute` 为入口，检查四个完整模板名的解析、身份、根上下文透传、隔离和所有层级字段顺序。缺失命名来源、缺失或错误 spec 分别失败 |
| B 集合 | 比较具名双后端与匿名单后端的字符串及原生数组。覆盖 1、16 个后端，空规则、两条规则、0 或 17 个后端、错误元素类型、空项、重复箭头、键值参数及未匹配尾部均失败 |
| C 父资源 | 省略、空数组、混合 32 项及第 33 项，默认身份与显式身份指向同一对象时比较选择字段集合和组合。合法组合成功，重复、不一致及类型错误失败。枚举大小写变体输出 All、None，其他值和错误类型失败 |
| D 捕获 | 两类引用逐一对照六种后缀、原生对象与字段缺失，检查空组和零值不丢失。验证大小写、长度上界及超长，缺名、错序、额外斜杠、空分隔值、非法标量分别失败 |
| E 数字 | 两种输入验证端口 1、65535，权重 0、1000000，前导零、缺权重和扩展后端缺端口。默认及显式核心组 Service 缺端口、端口 0 或 65536、负数、权重 1000001、符号、空字符串、小数、布尔与集合均按字段失败 |
