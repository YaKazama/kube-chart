# discovery.endpointSlice 设计

## 技术目标

- capability：`discovery.endpointSlice`
- artifact-type：`Helm 命名模板`
- target：`templates/api-resources/Discovery/_EndpointSlice.tpl`，`define "discovery.endpointSlice"`

## 设计决策

### Decision: 资源头部与上下文身份

- requirements：`资源身份与 metadata`
- choice：在 `define "discovery.endpointSlice"` 内先将 `_rkind`、`_kind` 写为 `EndpointSlice` 并移除 `_pkind`（身份控制键不进入输出），随后按 `apiVersion`、`kind`、`addressType`、`endpoints`、`metadata`、`ports` 顺序渲染；固定头部使用字面量 `apiVersion: "discovery.k8s.io/v1"` 与 `kind: "EndpointSlice"`；`metadata` 以同一上下文委托 `definitions.objectMeta`，用 `fromYaml` 恢复并以 `base.isFromYamlError` 排除解析错误，空输出时中断，再以 `base.field` + `base.map` 渲染。
- rationale：顶层资源模板必须固定输出 `apiVersion`/`kind` 并写入身份控制键；`apiVersion`/`kind` 固定前置，其余字段按本地 API 镜像 `openspec/references/kubernetes-api-v1.36.html` 中 EndpointSlice 的字段顺序处理。`definitions.objectMeta` 通过 `_kind`/`_rkind` 识别资源身份。

### Decision: addressType 归一化

- requirements：`addressType`
- choice：使用 `base.get` 以 `required=true` 读取顶层 `addressType`，经 `base.string.normalize` 解码并 `trim`，再交给 `base.string.enum` 在 `IPv4`、`IPv6`、`FQDN` 中做大小写不敏感归一化；最终通过 `base.field` 携带官方允许值列表渲染。
- rationale：必填字段必须使用 `base.get` 的必填模式；`base.string.enum` 返回官方拼写，`base.field` 的允许值列表保持大小写敏感校验。

### Decision: endpoints 回收

- requirements：`endpoints`
- choice：使用 `base.get` 读取可选 `endpoints`；`fromYamlArray` 恢复并以 `base.isFromYamlArrayError` 排除解析错误；逐元素要求 map，调用 `definitions.endpoint`，用 `fromYaml` + `base.isFromYamlError` 恢复，跳过空结果；结果经 `mustCompact | mustUniq` 去空、按完整对象去重；数量超过 1000 时 `fail`。结果非空时用 `base.field` + `base.slice` 渲染，空时输出字面量 `endpoints: []`。
- rationale：与 `core.endpoints` 的回收方式一致；`mustUniq` 对完整对象去重并保留首次出现顺序；显式空列表满足 `endpoints: []` 输出要求。

### Decision: ports 回收

- requirements：`ports`
- choice：使用 `base.get` 读取可选 `ports`；`fromYamlArray` 恢复并以 `base.isFromYamlArrayError` 排除解析错误；逐元素处理：string 先经 `definitions.endpointSubset.normalize`（`dict "key" "ports" "kind" "port" "value" <string>`）解析为 YAML map，再以 `fromYaml` + `base.isFromYamlError` 恢复；map 直接使用；其他类型 `fail`。然后调用 `old.endpointPort`，用 `fromYaml` + `base.isFromYamlError` 恢复，跳过空结果；结果经 `mustCompact | mustUniq` 去空、按完整对象去重；数量超过 100 时 `fail`；非空时用 `base.field` + `base.slice` 渲染，空时省略 `ports`。
- rationale：`definitions.endpointSubset.normalize` 已提供 `K8S.ENDPOINT_PORT` 解析且能力足够，按规则优先复用；`old.endpointPort` 已提供 EndpointPort 字段校验与 protocol 归一化。string 与 map 归一化后再去重，满足完整对象去重的可观察行为。

### Decision: 依赖 fixture 边界

- requirements：`endpoints`
- choice：`definitions.endpoint` 未实现，验证时仅在 `/tmp/sd-kube-chart/<change-id>-*` 的 application Chart 中定义同名 stub；library 中不创建占位 `define`。
- rationale：`definitions.endpoint` 的 availability 为 unavailable；fixture 只证明 `discovery.endpointSlice` 的调用、去空、去重与数量边界，不证明真实依赖实现。

## 依赖契约

### Dependency: `base.get`

- availability：existing
- source：`templates/base/_get.tpl`
- operation：consume
- input：`list [上下文, 点分路径, (dict 选项)]`；`addressType` 使用 `required=true`，`endpoints` 与 `ports` 使用默认可选模式。
- output：YAML 字符串；可选路径缺失时为空；必填路径缺失或为空时中断。
- ownership：`base.get` 负责多数据源取值、合并、类型转换与必填校验；`discovery.endpointSlice` 负责字段语义、归一化、类型分支与渲染。

### Dependency: `base.string.normalize`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：YAML 标量文本字符串。
- output：解码后的 string；空输入或 null 返回空字符串；非法标量或非 string 中断。
- ownership：`base.string.normalize` 只负责标量解码；`discovery.endpointSlice` 负责 trim、枚举与渲染。

### Dependency: `base.string.enum`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`list [string, string slice]`，允许值列表为 `IPv4`、`IPv6`、`FQDN`。
- output：允许值列表中的官方拼写；未命中或参数非法时中断。
- ownership：`base.string.enum` 负责大小写不敏感匹配；调用方负责先 trim 并保证输入为 string。

### Dependency: `base.field`

- availability：existing
- source：`templates/base/_field.tpl`
- operation：consume
- input：`list [key, value, 渲染模板, (允许值列表)]`；`metadata` 使用 `base.map`，`endpoints`/`ports` 使用 `base.slice`，`addressType` 使用 `base.string` 与允许值列表。
- output：YAML 键值片段；值为空时不输出；map/slice 使用换行缩进。
- ownership：`base.field` 负责单个键值渲染与枚举门禁；调用方负责取值、结构恢复、空值与生效判断。

### Dependency: `base.string`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：非空 string。
- output：trim 后的字符串；非法输入或 trim 后为空时中断。
- ownership：`base.string` 负责字符串标量渲染与 trim；`base.field` 在 `addressType` 分支调用它，`discovery.endpointSlice` 只选择该渲染模板。

### Dependency: `base.map`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：map。
- output：YAML 字符串；非 map 中断。
- ownership：`base.map` 负责 map 类型门禁与序列化；调用方负责 `metadata` 的 YAML 恢复与空输出判断。

### Dependency: `base.slice`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：slice。
- output：YAML 字符串；非 slice 中断。
- ownership：`base.slice` 负责 slice 类型门禁与序列化；调用方负责集合生效判断。

### Dependency: `base.isFromYamlError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：任意 `fromYaml` 返回值。
- output：布尔字符串；仅识别 map 且含 `Error` 键。
- ownership：`base.isFromYamlError` 负责识别 Helm `fromYaml` 错误形态；调用方负责失败消息与中断。

### Dependency: `base.isFromYamlArrayError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：任意 `fromYamlArray` 返回值。
- output：布尔字符串；仅识别以 Helm 错误前缀开头的首元素。
- ownership：`base.isFromYamlArrayError` 负责识别 Helm `fromYamlArray` 错误形态；调用方负责失败消息与中断。

### Dependency: `definitions.objectMeta`

- availability：existing
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：consume
- input：顶层资源上下文 map；`discovery.endpointSlice` 在写入 `_rkind`/`_kind` 并移除 `_pkind` 后透传。
- output：ObjectMeta YAML 字段片段；名称、标签、注解、namespace 的校验失败时中断；空输出时中断。
- ownership：`definitions.objectMeta` 负责 metadata 字段、名称校验、标签与注解；`discovery.endpointSlice` 负责资源身份键与 `metadata` 外层渲染。

### Dependency: `definitions.endpoint`

- availability：unavailable
- source：无
- operation：consume
- input：单个 `endpoints` 元素 map。
- output：端点字段 YAML map；空输出丢弃；非法 YAML 中断；本 change 假设其业务字段正确。
- ownership：`definitions.endpoint` 负责端点字段与内部校验；本 change 不实现该模板，只负责调用、YAML 恢复、去空、去重与数量上限。
- gap：当前仓库未定义 `definitions.endpoint`，由本 change 的验证 fixture 提供同名最小 stub。

### Dependency: `old.endpointPort`

- availability：existing
- source：`templates/api-resources/Old/_EndpointPort.tpl`
- operation：consume
- input：EndpointPort map；`port` 必填，`name`、`protocol`、`appProtocol` 可选。
- output：EndpointPort 字段 YAML 片段；`port` 缺失、非整数或越界、协议/名称/appProtocol 非法时中断。
- ownership：`old.endpointPort` 负责 EndpointPort 字段校验、protocol 归一化与渲染；本 change 负责收集、去空、去重与数量上限。

### Dependency: `definitions.endpointSubset.normalize`

- availability：existing
- source：`templates/api-resources/Definitions/_EndpointSubset.tpl`
- operation：consume
- input：`dict "key" "ports" "kind" "port" "value" <string>`。
- output：EndpointPort 字段 map 的 YAML 字符串；格式不匹配时中断。
- ownership：`definitions.endpointSubset.normalize` 负责 string 端口语法解析与 `K8S.ENDPOINT_PORT` 正则；本 change 只负责选择 string 分支并把结果交给 `old.endpointPort`。

### Dependency: `base.env`

- availability：existing
- source：`templates/base/_env.tpl`
- operation：consume
- input：`include "base.env" ""`。
- output：包含 `K8S.ENDPOINT_PORT` 的常量 YAML map。
- ownership：`definitions.endpointSubset.normalize` 负责读取 `K8S.ENDPOINT_PORT` 并解析；`discovery.endpointSlice` 不直接读取 `base.env`。

## 代码边界

### `templates/api-resources/Discovery/_EndpointSlice.tpl`

- access：write
- operations：`add` 文件并新增 `define "discovery.endpointSlice"`，实现固定头部、addressType、endpoints、metadata、ports 处理。
- writable-scopes：新文件中的 `define "discovery.endpointSlice"` 及其字段处理；不新增其他 `define`。

### `templates/base/_get.tpl`

- access：read
- operations：`consume base.get 的取值、必填、类型与返回边界`

### `templates/base/_convert.tpl`

- access：read
- operations：`consume base.string.normalize、base.string.enum、base.isFromYamlError、base.isFromYamlArrayError 契约`

### `templates/base/_field.tpl`

- access：read
- operations：`consume base.field 的键值渲染与枚举门禁契约`

### `templates/base/_types.tpl`

- access：read
- operations：`consume base.string、base.map 与 base.slice 的序列化契约`

### `templates/base/_env.tpl`

- access：read
- operations：`consume K8S.ENDPOINT_PORT 常量，经 definitions.endpointSubset.normalize 间接使用`

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：read
- operations：`consume definitions.objectMeta 的 metadata 渲染与失败边界`

### `templates/api-resources/Definitions/_EndpointSubset.tpl`

- access：read
- operations：`consume definitions.endpointSubset.normalize 的 string 端口解析契约`

### `templates/api-resources/Old/_EndpointPort.tpl`

- access：read
- operations：`consume old.endpointPort 的 EndpointPort 字段校验与渲染契约`

## 验证设计

- 最小有效输入：`addressType=IPv4`、`name=demo`、`endpoints` 缺失或空列表、`ports` 缺失；期望字段顺序为 `apiVersion`、`kind`、`addressType`、`endpoints`、`metadata`，固定 `apiVersion`/`kind`、`metadata.name`、`addressType: IPv4`、`endpoints: []`，且无 `ports`。
- 较完整有效输入：`addressType=ipv6`，`metadata.name` 与 `labels`；`endpoints` 包含重复完整对象和一个 stub 返回空内容的元素；`ports` 混用 map 与 string，string 覆盖 `80/TCP#http` 与 `80`（可选捕获为空），并包含归一化后相同的对象；期望字段顺序为 `apiVersion`、`kind`、`addressType`、`endpoints`、`metadata`、`ports`，`addressType: IPv6`、endpoints 去重/去空、ports 去重/去空、`old.endpointPort` 输出。
- 边界输入：`endpoints` 去重后 1000 个、`ports` 去重后 100 个时通过；1001 个 endpoints 或 101 个 ports 时中断。
- 关键失败输入：`addressType` 缺失、为空或非法；`endpoints` 非列表或元素非 map；`ports` 非列表、string 不匹配 `<port>[/protocol][#name][@appProtocol]`，或元素非 map/string。
- 真实依赖与 fixture 边界：`definitions.endpoint` 在 `/tmp/sd-kube-chart/<change-id>-*` 的 application Chart 中以同名 stub 提供，fixture 只证明本模板的调用、去空、去重与数量边界；其余依赖加载真实 library 模板。`base.env` 与 `K8S.ENDPOINT_PORT` 使用真实实现，不使用同名 fixture。
