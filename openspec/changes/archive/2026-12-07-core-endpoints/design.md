# core.endpoints 设计

## 技术目标

- capability：`core.endpoints`
- artifact-type：`named-template`
- target：`core.endpoints`

## 设计决策

### Decision: 顶层资源与 metadata 委托

- requirements：`Endpoints 资源渲染`
- choice：新增 `core.endpoints`，将 `_kind`、`_rkind` 设为 `Endpoints` 并移除 `_pkind`；通过 `base.get` 读取 `subsets`，要求其为数组且元素为 map；metadata 透传顶层 `.`（含 `.Values`、`.Values.global`、`.Context` 以及 labels、annotations）并委托 `definitions.objectMeta`；按 `apiVersion`、`kind`、`metadata`、`subsets` 顺序输出，空 subsets 省略；模板注释记录 `metadata.name` 必须与 Service 同名，不做校验。
- rationale：与现有顶层资源模板入口一致；draft 明确 metadata 透传顶层 `.`，且名称一致性说明只写入注释。

### Decision: subset 字段归一化

- requirements：`抽象字符串与原生结构`
- choice：新增 `definitions.endpointSubset`，通过 `base.get` 读取 `addresses`、`notReadyAddresses`、`ports`，用 `fromYamlArray` 恢复；逐元素按 `kindIs` 分派 map 与 string；string 由本地 `definitions.endpointSubset.normalize` 按 `kind`（address/port）归一化为 map；`addresses` 与 `notReadyAddresses` 使用 `definitions.endpointAddress` 并输出到同名字段，`ports` 使用 `definitions.endpointPort` 并输出到 `ports`；`definitions.endpointSubset` 按 `addresses`、`notReadyAddresses`、`ports` 顺序逐字段调用 `definitions.endpointSubset.array`，每个字段完成取值、恢复、归一化和子模板委托后立即通过 `base.field` 与 `base.slice` 输出，不集中收集三个字段；只清洗下游需要的字段，多余字段继续向下传递。
- rationale：用户明确要求子模板取三字段并清洗，且同一数组允许对象与字符串混排；最小清洗避免丢失后续模板需要的字段。

`definitions.endpointSubset.array` 入参为 `dict "key" ... "define" ... "kind" ... "raw" ...`；`definitions.endpointSubset.normalize` 入参为 `dict "key" ... "kind" ... "value" ...`，返回 YAML map；两者失败消息使用 `[definitions.endpointSubset] <key>` 前缀。

### Decision: 地址字符串与 target

- requirements：`抽象字符串与原生结构`、`targetRef 渲染`
- choice：`definitions.endpointSubset.normalize` 的 address 分支使用 `base.env` 的 `K8S.ENDPOINT_ADDRESS` 全量匹配；捕获 `ip`、`hostname`、`nodeName` 与 7 个 target 位置字段；缺失捕获为空字符串；非空 target 字段组成 `targetRef` map；`definitions.endpointAddress` 按 `hostname`、`ip`、`nodeName`、`targetRef` 顺序输出，校验 IP 并委托 `definitions.objectReference` 渲染 targetRef。
- rationale：用户指定位置捕获、所有 target 字段可选；地址正则以固定 `target` 关键字与分隔符作为分词锚点，常量集中管理。

地址正则常量使用以下捕获顺序：

```text
1 ip
2 hostname
3 nodeName
4 target.name
5 target.namespace
6 target.kind
7 target.apiVersion
8 target.uid
9 target.resourceVersion
10 target.fieldPath
```

`K8S.ENDPOINT_ADDRESS`：

```text
^([^,()\s@]+)(?:,([^,()\s@]+))?(?:@([^,()\s]+))?(?:[\s,]+target[\s,]*\(([^,()\s]*)(?:(?:\s*,\s*|\s+)([^,()\s]*))?(?:(?:\s*,\s*|\s+)([^,()\s]*))?(?:(?:\s*,\s*|\s+)([^,()\s]*))?(?:(?:\s*,\s*|\s+)([^,()\s]*))?(?:(?:\s*,\s*|\s+)([^,()\s]*))?(?:(?:\s*,\s*|\s+)([^,()\s]*))?\))?$
```

### Decision: 端口字符串与校验

- requirements：`抽象字符串与原生结构`、`地址与端口校验`
- choice：`definitions.endpointSubset.normalize` 的 port 分支使用 `K8S.ENDPOINT_PORT` 解析；`definitions.endpointPort` 按 `appProtocol`、`name`、`port`、`protocol` 顺序输出，用 `base.port`、`base.string.enum`、`base.rfc` 与 `K8S.APP_PROTOCOL` 校验；`appProtocol` 含 prefix 时总长不得超过 253 字符；protocol 为空时不输出，由 API 默认 TCP 生效。
- rationale：用户指定端口语法与校验边界；端口正则使用 TCP/UDP/SCTP 枚举作为分词锚点，并与 `definitions.containerPort` 的协议处理一致。

`K8S.ENDPOINT_PORT` 捕获顺序为 port、protocol、name、appProtocol：

```text
^(\d+)(?:/((?i:tcp|udp|sctp)))?(?:#([^@\s]+))?(?:@([^\s]+))?$
```

`K8S.APP_PROTOCOL`：

```text
^(?:[a-z0-9]([-a-z0-9]{0,61}[a-z0-9])?(\.[a-z0-9]([-a-z0-9]{0,61}[a-z0-9])?)*/)?[A-Za-z0-9]([-A-Za-z0-9_.]{0,61}[A-Za-z0-9])?$
```

使用该正则校验后，若值包含 `/` prefix，还需检查 prefix 总长不超过 253 字符；超过时中断。

### Decision: ObjectReference 渲染

- requirements：`targetRef 渲染`
- choice：新增 `definitions.objectReference`，按 `apiVersion`、`fieldPath`、`kind`、`name`、`namespace`、`resourceVersion`、`uid` 顺序输出非空 string；全部字段可选，仅做 string 类型归一化。
- rationale：用户确认字段集合与实际 API 定义一致且全部可选。

### Decision: subsets 收集与去重

- requirements：`subsets 去重去空`
- choice：`core.endpoints` 逐 subset 调用 `definitions.endpointSubset`，解析返回 YAML；使用 `mustCompact` 去空、`mustUniq` 去重；非空时通过 `base.field` 与 `base.slice` 输出。
- rationale：用户要求复用 Helm 集合能力，去重去空只作用于子模板回传内容。

### Decision: 正则与 IP 常量归属

- requirements：`抽象字符串与原生结构`、`地址与端口校验`
- choice：在 `templates/base/_env.tpl` 的 `NET` 与 `K8S` 下新增 IP 限制、地址、端口与 appProtocol 常量；业务模板不内联同一表达式。
- rationale：项目正则契约与现有 `NET`、`K8S` 常量组织。

下列正则均以表达式文本记录；写入 `base.env` 时反斜杠需按 Go template 字符串转义。

`NET` 新增键与语义：

| 键 | 正则 | 语义 |
|---|---|---|
| `IPV4_LOOPBACK` | `^127\.` | IPv4 loopback |
| `IPV4_LINK_LOCAL` | `^169\.254\.` | IPv4 link-local |
| `IPV4_LINK_LOCAL_MULTICAST` | `^224\.0\.0\.` | IPv4 link-local multicast |
| `IPV6_LOOPBACK` | 见下方代码块 | IPv6 loopback（压缩/非压缩、前导零与可选 zone） |
| `IPV6_LINK_LOCAL` | `(?i)^fe[89ab][0-9a-f]:` | IPv6 link-local（fe80::/10） |
| `IPV6_LINK_LOCAL_MULTICAST` | `(?i)^ff02:` | IPv6 link-local multicast（ff02::/16） |

IP 语法继续复用现有 `NET.IPV4` 与 `NET.IPV6`。

`IPV6_LOOPBACK` 精确表达式：

```text
(?i)^(?:(?:(?:0{1,4}:){0,6}0{1,4})?::(?:0{1,4}:){0,6}0{0,3}1|(?:0{1,4}:){7}0{0,3}1)(?:%[0-9A-Za-z._-]+)?$
```

## 依赖契约

本 change 新增的 `definitions.*` 在目标状态记为 `existing`，`operation` 为 `add`，source 为本 change 创建的文件；`base.env` 是既有能力的新增键更新。

### Dependency: `base.get`

- availability：existing
- source：`templates/base/_get.tpl`
- operation：consume
- input：`list <上下文> <点分路径> [(dict "type" ... "required" ... "alias" ... "mergeMode" ...)]`
- output：YAML 字符串；非必填路径全部缺失时为空输出
- ownership：base 负责数据源优先级、别名、合并与类型转换；调用方负责 YAML 恢复、空值与字段生效判断。

### Dependency: `base.field`

- availability：existing
- source：`templates/base/_field.tpl`
- operation：consume
- input：`list <key> <value> [渲染模板] [允许值列表]`
- output：YAML 键值对；值为空时不输出
- ownership：base 负责单字段渲染、引号与枚举；调用方负责字段生效判断。

### Dependency: `base.scalar`

- availability：existing
- source：`templates/base/_scalar.tpl`
- operation：consume
- input：YAML 标量文本
- output：含 `kind` 与 `value` 的 YAML map
- ownership：base 负责标量解码与类型分类；调用方负责目标字段校验。

### Dependency: `base.string.normalize`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：YAML 标量文本
- output：解码后的 string；空输入为空字符串
- ownership：base 负责 YAML 标量解码；调用方负责 trim 与业务格式校验。

### Dependency: `base.string.enum`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`list [待归一化 string, 允许值列表]`
- output：允许值列表中的官方拼写
- ownership：base 负责大小写不敏感归一化；调用方负责 trim 与传入官方枚举。

### Dependency: `base.isFromYamlError` / `base.isFromYamlArrayError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`fromYaml` / `fromYamlArray` 返回值
- output：`true` 或 `false` 字符串
- ownership：base 只识别 Helm 解析错误；调用方负责后续类型与空值判断。

### Dependency: `base.map` / `base.slice` / `base.int`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：map、slice 或整数
- output：YAML 或十进制整数字符串
- ownership：base 负责类型门禁与序列化；调用方通过 `base.field` 选择渲染器。

### Dependency: `base.port`

- availability：existing
- source：`templates/base/_validate.tpl`
- operation：consume
- input：int、int64、无小数 float64 或纯无符号十进制整数字符串
- output：1-65535 的 int
- ownership：base 负责数值形态与范围校验；调用方负责字段取值。

### Dependency: `base.rfc`

- availability：existing
- source：`templates/base/_k8s.tpl`
- operation：consume
- input：string，或 `list [值, 模式]`
- output：校验通过的 string
- ownership：base 负责 RFC 校验；调用方选择 `1123` 模式。

### Dependency: `base.structField`

- availability：existing
- source：`templates/base/_k8s.tpl`
- operation：consume
- input：`dict "owner" ... "key" ... "define" ... "raw" ... "typeError" ...`
- output：子模板输出的 YAML map；无有效内容时为空字符串
- ownership：base 负责原始值解析、空 map 跳过、子模板委托与错误保护；调用方负责最终字段渲染。

### Dependency: `base.env`

- availability：existing
- source：`templates/base/_env.tpl`
- operation：update
- input：任意占位值，不读取内容
- output：可由 `fromYaml` 解析的常量 Map
- ownership：base 负责常量声明；本 change 只新增 `NET` 与 `K8S` 下的键，不修改既有键。

### Dependency: `definitions.objectMeta`

- availability：existing
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：consume
- input：可写 map 上下文，含 metadata 字段、顶层 `.Values`/`.Values.global`/`.Context` 数据源与 `_kind`、`_rkind` 控制键
- output：metadata YAML map；无有效内容时为空输出
- ownership：objectMeta 负责 name、labels、annotations、namespace 与资源身份分支；core.endpoints 只设置 Endpoints 身份并委托。

### Dependency: `definitions.endpointSubset`

- availability：existing
- source：`templates/api-resources/Definitions/_EndpointSubset.tpl`
- operation：add
- input：单个 subset map，含可选 `addresses`、`notReadyAddresses`、`ports`
- output：按 addresses、notReadyAddresses、ports 顺序输出的 YAML map；无有效内容时为空字符串
- ownership：本模板负责三字段读取、数组恢复、元素归一化与子模板委托；core.endpoints 负责回收、去重与去空。

### Dependency: `definitions.endpointAddress`

- availability：existing
- source：`templates/api-resources/Definitions/_EndpointAddress.tpl`
- operation：add
- input：已归一化的 EndpointAddress map；`ip` 必填，`hostname`、`nodeName`、`targetRef` 可选
- output：按 hostname、ip、nodeName、targetRef 顺序输出；成功时至少包含 `ip`；`ip` 缺失、空白或非法，或 `targetRef` 非法时中断
- ownership：本模板负责 IP 校验与字段渲染，并将 targetRef 委托 `definitions.objectReference`。

### Dependency: `definitions.endpointPort`

- availability：existing
- source：`templates/api-resources/Definitions/_EndpointPort.tpl`
- operation：add
- input：已归一化的 EndpointPort map；`port` 必填，`protocol`、`name`、`appProtocol` 可选
- output：按 appProtocol、name、port、protocol 顺序输出；成功时至少包含 `port`；`port` 缺失、非整数或越界，`appProtocol` prefix 超过 253 字符，或其他可选字段非法时中断
- ownership：本模板负责端口、协议、名称与 appProtocol 校验及渲染。

### Dependency: `definitions.objectReference`

- availability：existing
- source：`templates/api-resources/Definitions/_ObjectReference.tpl`
- operation：add
- input：含 `name`、`namespace`、`kind`、`apiVersion`、`uid`、`resourceVersion`、`fieldPath` 的 map
- output：按 apiVersion、fieldPath、kind、name、namespace、resourceVersion、uid 顺序输出的 ObjectReference YAML 字段片段；全部为空时为空字符串
- ownership：本模板负责七个可选字段的 string 归一化与输出。

## 代码边界

### `templates/api-resources/Core/_Endpoints.tpl`

- access：write
- operations：新增 `define "core.endpoints"`
- writable-scopes：`core.endpoints`

### `templates/api-resources/Definitions/_EndpointSubset.tpl`

- access：write
- operations：新增 `definitions.endpointSubset`、`definitions.endpointSubset.array`、`definitions.endpointSubset.normalize`
- writable-scopes：上述三个 define

### `templates/api-resources/Definitions/_EndpointAddress.tpl`

- access：write
- operations：新增 `definitions.endpointAddress`
- writable-scopes：`definitions.endpointAddress`

### `templates/api-resources/Definitions/_EndpointPort.tpl`

- access：write
- operations：新增 `definitions.endpointPort`
- writable-scopes：`definitions.endpointPort`

### `templates/api-resources/Definitions/_ObjectReference.tpl`

- access：write
- operations：新增 `definitions.objectReference`
- writable-scopes：`definitions.objectReference`

### `templates/base/_env.tpl`

- access：write
- operations：在 `NET` 下新增 `IPV4_LOOPBACK`、`IPV4_LINK_LOCAL`、`IPV4_LINK_LOCAL_MULTICAST`、`IPV6_LOOPBACK`、`IPV6_LINK_LOCAL`、`IPV6_LINK_LOCAL_MULTICAST`；在 `K8S` 下新增 `ENDPOINT_ADDRESS`、`ENDPOINT_PORT`、`APP_PROTOCOL`
- writable-scopes：上述新增键；不修改既有键

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：read
- operations：消费 metadata 渲染契约

### `templates/base/_get.tpl`

- access：read
- operations：消费 `base.get`

### `templates/base/_field.tpl`

- access：read
- operations：消费 `base.field`

### `templates/base/_scalar.tpl`

- access：read
- operations：消费 `base.scalar`

### `templates/base/_convert.tpl`

- access：read
- operations：消费 `base.string.normalize`、`base.string.enum`、`base.isFromYamlError`、`base.isFromYamlArrayError`

### `templates/base/_types.tpl`

- access：read
- operations：消费 `base.map`、`base.slice`、`base.int`

### `templates/base/_validate.tpl`

- access：read
- operations：消费 `base.port`

### `templates/base/_k8s.tpl`

- access：read
- operations：消费 `base.rfc`、`base.structField`

## 验证设计

- 最小有效场景：仅提供 metadata，或 `subsets` 缺失、为 null、为空数组，确认渲染 `v1/Endpoints` 且不输出 `subsets`。
- 较完整有效场景：提供原生 `subsets`，覆盖 `addresses`、`notReadyAddresses`、`ports`、原生 `targetRef`、labels 与 annotations。
- 字符串与混排场景：覆盖地址简写、完整与部分 target、端口简写、协议缺省与大小写、端口 name/appProtocol、同一数组内对象与字符串混排。
- 关键失败场景：非法 IP 语法、IPv4/IPv6 loopback、link-local、link-local multicast；端口越界；未知协议；未知分隔符；非法 name 或 appProtocol；字段与简写不匹配；`subsets` 非数组或元素非对象；`addresses`/`notReadyAddresses`/`ports` 非数组。
- 去重去空场景：重复 subset 只保留首次出现，空 subset 不输出。
- 真实依赖边界：在 `/tmp/sd-kube-chart/` 新建最小 application Chart，加载本 change 变更的 library 模板并执行 `helm template`；不使用同名 fixture 替代 `base.env`、`base.*` 或 `definitions.objectMeta`。
