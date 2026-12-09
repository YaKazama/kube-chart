# fix-discovery-endpoint-slice 设计

## 技术目标

- capability：`discovery.endpointSlice`
- artifact-type：`Helm 命名模板`
- target：`templates/api-resources/Discovery/_EndpointSlice.tpl`，`define "discovery.endpointSlice"`

## 设计决策

### Decision: array 解析与 endpoints 处理

- requirements：`endpoints`、`ports`
- choice：移除 `endpoints` 与 `ports` 外围的 `if` 空值守卫，直接对 `base.get` 输出执行 `fromYamlArray`，并用 `base.isFromYamlArrayError` 检查错误；`endpoints` 保留逐元素校验 map、`definitions.endpoint`、`fromYaml`、跳过空结果、`mustCompact | mustUniq` 和 1000 上限，并将空值分支简化为无条件 `base.field` + `base.slice`；`ports` 保留现有 map/string 处理、`old.endpointPort`、去重、去空和 100 上限。
- rationale：`fromYamlArray` 能处理空输入，空值守卫属于错用；endpoints 的逐元素处理和上限按用户确认保留，空值分支简化减少重复判断；ports 的既有语义保留。

### Decision: 写入范围

- requirements：`endpoints`、`ports`
- choice：只写入整体契约注释中 endpoints/ports 相关描述、endpoints 处理块和 ports 的 array 读取部分；不修改 `base.*`、`definitions.*` 或 `old.*` 公共模板。
- rationale：用户确认仅修改 `discovery.endpointSlice`，且本次问题限定在 `fromYamlArray` 与 endpoints 处理。

## 依赖契约

### Dependency: `base.get`

- availability：existing
- source：`templates/base/_get.tpl`
- operation：consume
- input：`list [上下文, 点分路径, (dict 选项)]`；`addressType` 使用 `required=true`，`endpoints` 与 `ports` 使用默认可选模式。
- output：YAML 字符串；可选路径缺失时为空；必填路径缺失或为空时中断。
- ownership：`base.get` 负责多数据源取值、合并、类型转换与必填校验；`discovery.endpointSlice` 负责字段语义、array 解析与渲染。

### Dependency: `base.isFromYamlArrayError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：任意 `fromYamlArray` 返回值。
- output：布尔字符串；仅识别以 Helm 错误前缀开头的首元素。
- ownership：`base.isFromYamlArrayError` 负责识别 `fromYamlArray` 错误形态；调用方负责失败消息与中断。

### Dependency: `base.field`

- availability：existing
- source：`templates/base/_field.tpl`
- operation：consume
- input：`list [key, value, 渲染模板, (允许值列表)]`；`metadata` 使用 `base.map`，`endpoints`/`ports` 使用 `base.slice`，`addressType` 使用 `base.string` 与允许值列表。
- output：YAML 键值片段；值为空时不输出；map/slice 使用换行缩进。
- ownership：`base.field` 负责单个键值渲染与枚举门禁；调用方负责取值、结构恢复、空值与生效判断。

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

### Dependency: `base.string`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：非空 string。
- output：trim 后的字符串；非法输入或 trim 后为空时中断。
- ownership：`base.string` 负责字符串标量渲染与 trim；`base.field` 在 `addressType` 分支调用它。

### Dependency: `base.map`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：map。
- output：YAML 字符串；非 map 中断。
- ownership：`base.map` 负责 map 类型门禁与序列化；调用方负责 `metadata` 的 YAML 恢复与空输出判断。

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
- ownership：`definitions.endpoint` 负责端点字段与内部校验；本 change 负责调用、YAML 恢复、去空、去重与数量上限。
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
- operations：`update` 整体契约注释的 endpoints/ports 描述、endpoints 处理块和 ports 的 array 读取部分，移除 `if` 空值守卫，直接使用 `fromYamlArray`；endpoints 保留逐元素处理与 1000 上限，并将空值分支简化为无条件 `base.field` + `base.slice`。
- writable-scopes：整体契约注释中 endpoints/ports 相关描述；`endpoints` 处理块；`ports` 的 array 读取部分。

### `templates/base/_get.tpl`

- access：read
- operations：`consume base.get 的取值、必填、类型与返回边界`

### `templates/base/_convert.tpl`

- access：read
- operations：`consume base.isFromYamlArrayError、base.isFromYamlError、base.string.normalize、base.string.enum 契约`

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

- 最小有效输入：`endpoints` 与 `ports` 缺失或为空 array；期望 `endpoints:` 后换行缩进的 `[]`，无 `ports`，不中断。
- endpoints 原有处理：map 元素经 `definitions.endpoint` 渲染，重复对象去重、空结果去空；去重、去空后 1000 个通过、1001 个中断；非 array 或元素非 map 时中断。
- ports 行为：map/string 混用、重复对象和空结果；期望按既有规则归一化、去重、去空，100 个通过、101 个中断；非 array、非法 string 或元素非 map/string 时中断。
- 真实依赖与 fixture 边界：`definitions.endpoint` 由 `/tmp/sd-kube-chart/<change-id>-*` 的 application Chart 提供同名 stub，fixture 只证明本模板调用行为；其余依赖加载真实 library 模板。
