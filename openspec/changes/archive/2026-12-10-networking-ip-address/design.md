# networking.ipAddress 设计

## 技术目标

- capability：`networking.ipAddress`
- artifact-type：`Helm 命名模板`
- target：`templates/api-resources/Networking/_IPAddress.tpl`，`define "networking.ipAddress"`

## 设计决策

### Decision: 顶层资源头部与上下文身份

- requirements：`渲染 networking.k8s.io/v1 IPAddress`
- choice：在 `define "networking.ipAddress"` 内先将 `_rkind`、`_kind` 写为 `IPAddress` 并移除用户数据中的 `_pkind`（身份控制键不进入输出），随后按 `apiVersion`、`kind`、`metadata`、`spec` 顺序渲染；头部使用字面量 `apiVersion: "networking.k8s.io/v1"` 与 `kind: "IPAddress"`；`metadata` 以同一上下文委托 `definitions.objectMeta`，`spec` 以同一上下文委托 `networking.ipAddressSpec`，两者均用 `fromYaml` 恢复、以 `base.isFromYamlError` 排除解析错误、空输出时中断；`metadata` 额外用 `hasKey` 确认恢复结果含 `name` 键，再以 `base.field` + `base.map` 渲染。
- rationale：顶层资源模板必须固定输出 `apiVersion`/`kind` 并写入身份控制键；字段顺序取自本地 API 镜像 `openspec/references/kubernetes-api-v1.36.html` 中 IPAddress 的字段表；`spec` 被抽象掉，子模板直接消费 `.`，符合上下文透传要求。

### Decision: base.name 的 ip 模式

- requirements：`名称校验的 ip 模式`
- choice：在 `define "base.name"` 的标准化分支中为 `ip` 增加 `trim | lower`（不使用 `nospace` 与 `trimSuffix "-"`）；在校验分支中先以 `contains "%"` 拒绝 zone 后缀，再以 `mustRegexMatch` 分别匹配 `$const.NET.IPV4` 与 `$const.NET.IPV6`，任一命中即通过，均不命中时 `fail`；`$maxLen` 对 `ip` 保持 0；未知模式的失败消息允许集合中加入 `ip`；同步更新整体契约注释。
- rationale：`base.string.normalize` 已完成 YAML 标量解码，IP 只允许去除首尾空白与小写归一；`nospace` 会把段内空白拼成合法 IP，因此不适用。`NET.IPV4`、`NET.IPV6` 已存在且覆盖标准字面量，`NET.IPV6` 自带可选 zone 捕获，必须在模式内显式拒绝 `%`。

### Decision: definitions.objectMeta 的 IPAddress 身份

- requirements：`definitions.objectMeta 对 IPAddress 的 namespace 与名称校验`
- choice：在名称模式选择中为 `IPAddress` 设置 `$nameMode = "ip"`，调用 `base.name (list . $nameMode)`；在 namespace 排除列表中增加 `IPAddress`；同步更新整体契约注释中的模式与排除范围说明。
- rationale：`definitions.objectMeta` 已按资源身份选择名称模式并排除集群级对象的 namespace，扩展同一列表即可，不复制名称取值与校验逻辑。

### Decision: IPAddressSpec 的 parentRef 形态分派

- requirements：`渲染 IPAddressSpec`、`parentRef 字符串简写归一化`
- choice：以 `base.get` 的 `required=true` 读取顶层 `parentRef`，`trim` 后为空时 `fail`；用 `fromYaml` 恢复：返回解析错误时进入字符串简写分支，先以 `base.string.normalize` 解码、`trim`，再以 `mustRegexMatch` 匹配 `$const.K8S.PARENT_REFERENCE`，不匹配时 `fail`，随后以 `mustRegexReplaceAll` 按 `$1`–`$4` 取得 `group`、`resource`、`namespace`、`name` 并逐项 `trim`，仅把非空的 `group`、`namespace` 写入归一化 dict；无解析错误时直接委托 `definitions.parentReference`；子模板输出以 `fromYaml` 恢复、排除解析错误与空输出后，以 `base.field` + `base.map` 渲染。
- rationale：`parentRef` 是规格声明的多类型字段，必须先排除解析错误再选择分支；Helm 的 `fromYaml` 仅接受 map 文档，标量与序列一律返回错误 map，因此解析错误即非对象形态的唯一判据，`null`、数字、布尔、字符串与数组都会进入字符串分支并由 `base.string.normalize` 中断。正则分段与捕获组由 `base.env` 集中承载，归一化只重建必要键，空段不写入以符合省略语义。

### Decision: definitions.parentReference 字段渲染

- requirements：`渲染 ParentReference`
- choice：按 `group`、`name`、`namespace`、`resource` 顺序处理；每个字段以 `base.get` 取值、`base.string.normalize` 解码并 `trim`，非字符串标量由 `base.string.normalize` 中断；`name`、`resource` 使用 `required=true` 且 `trim` 后为空时 `fail`；`name` 非空时交 `base.rfc` 的 `1035` 模式，`namespace` 非空时交 `base.rfc` 的 `1123` 模式；最终以 `base.field` + `quote` 渲染，空值不输出。
- rationale：`definitions.parentReference` 与 `definitions.objectReference` 同为纯字符串结构，沿用相同的归一化与渲染模式；名称校验复用既有 `base.rfc` 规则，避免复制正则。

### Decision: 正则常量归属

- requirements：`parentRef 字符串简写归一化`
- choice：在 `base.env` 的 `K8S` 段新增 `PARENT_REFERENCE: "^([^/\\s]*)/([^/\\s]+)/([^/\\s]*)/([^/\\s]+)$"`，仅由 `networking.ipAddressSpec` 读取并传给 `mustRegexMatch` 与 `mustRegexReplaceAll`。
- rationale：固定用于解析的表达式必须集中在 `base.env`；该表达式以 `^`/`$` 锚定，四个捕获组依次对应 `group`、`resource`、`namespace`、`name`，非空段排除 `/` 与空白，从而与规格的分段、空段和必填段语义一一对应。

## 依赖契约

### Dependency: `base.get`

- availability：existing
- source：`templates/base/_get.tpl`
- operation：consume
- input：`list [上下文, 点分路径, (dict 选项)]`；`parentRef`、`name`、`resource` 使用 `required=true`，`group`、`namespace` 使用默认可选模式。
- output：YAML 字符串；可选路径缺失时为空输出；必填路径缺失或为空时中断。
- ownership：`base.get` 负责多数据源取值、合并、类型转换与必填校验；本层负责字段语义、形态分派、归一化、校验与渲染。

### Dependency: `base.field`

- availability：existing
- source：`templates/base/_field.tpl`
- operation：consume
- input：`list [key, value, 渲染模板]`；`metadata`、`spec`、`parentRef` 使用 `base.map`，`definitions.parentReference` 的字符串字段使用 `quote`。
- output：YAML 键值片段；值为空时不输出；map 使用换行缩进。
- ownership：`base.field` 负责单个键值渲染与枚举门禁；本层负责取值、结构恢复、空值与生效判断。

### Dependency: `base.string.normalize`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：YAML 标量文本字符串。
- output：解码后的 string；空输入或 null 返回空字符串；非法标量或非 string 中断。
- ownership：`base.string.normalize` 只负责标量解码；本层负责 trim、分段、长度与格式校验。

### Dependency: `base.isFromYamlError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：任意 `fromYaml` 返回值。
- output：布尔字符串；仅识别 map 且含 `Error` 键。
- ownership：`base.isFromYamlError` 负责识别 Helm `fromYaml` 错误形态；本层负责失败消息与中断。

### Dependency: `base.map`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：map。
- output：序列化 YAML 字符串；非 map 中断。
- ownership：`base.map` 负责 map 类型门禁与序列化；本层负责 `metadata`、`spec`、`parentRef` 的 YAML 恢复与空输出判断。

### Dependency: `base.env`

- availability：existing
- source：`templates/base/_env.tpl`
- operation：add
- input：`""`；经 `fromYaml` 恢复常量 map。
- output：常量 map；新增键 `K8S.PARENT_REFERENCE`。
- ownership：`base.env` 负责集中常量结构与类型；本层只读取目标键并传给 `mustRegexMatch`/`mustRegexReplaceAll`，不重复构造正则。

### Dependency: `base.name`

- availability：existing
- source：`templates/base/_k8s.tpl`
- operation：add
- input：`list [上下文, "ip"]`；上下文为含 `name`/`fullname` 的 map。
- output：校验通过的小写 IP 字符串；不匹配、含 `%` 或缺失名称时中断。
- ownership：`base.name` 负责名称取值、标准化、`ip` 模式校验与失败消息；本层只选择模式。

### Dependency: `base.rfc`

- availability：existing
- source：`templates/base/_k8s.tpl`
- operation：consume
- input：`list [string, 模式]`；`name` 使用 `1035`，`namespace` 使用 `1123`。
- output：校验通过的 string；空值、不匹配或超长时中断。
- ownership：`base.rfc` 负责 RFC1035/RFC1123 正则与长度校验；`definitions.parentReference` 负责非空判断与调用时机。

### Dependency: `definitions.objectMeta`

- availability：existing
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：update
- input：可写 map 上下文，含 metadata 字段与 `_kind`、`_rkind` 控制键。
- output：metadata YAML map；无有效内容时为空输出；`IPAddress` 身份下不输出 `namespace`。
- ownership：`definitions.objectMeta` 负责名称模式选择、标签、注解与 namespace 分支；本 change 只新增 `IPAddress` 身份映射。

### Dependency: `definitions.parentReference`

- availability：existing
- source：`templates/api-resources/Definitions/_ParentReference.tpl`
- operation：add
- input：归一化后的 map，含可选 `group`、必填 `name`、可选 `namespace`、必填 `resource`。
- output：按 `group`、`name`、`namespace`、`resource` 顺序输出的 YAML 字段片段；成功时至少包含 `name` 与 `resource`。
- ownership：本模板负责四个字段的归一化、必填判断、RFC 校验与渲染；`networking.ipAddressSpec` 负责形态分派与归一化对象构造。

## 代码边界

### `templates/api-resources/Networking/_IPAddress.tpl`

- access：write
- operations：新增 `define "networking.ipAddress"`。
- writable-scopes：新文件中的 `define "networking.ipAddress"` 及其字段处理。

### `templates/api-resources/Networking/_IPAddressSpec.tpl`

- access：write
- operations：新增 `define "networking.ipAddressSpec"`。
- writable-scopes：新文件中的 `define "networking.ipAddressSpec"` 及其字段处理。

### `templates/api-resources/Definitions/_ParentReference.tpl`

- access：write
- operations：新增 `define "definitions.parentReference"`。
- writable-scopes：新文件中的 `define "definitions.parentReference"` 及其字段处理。

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：write
- operations：在名称模式选择中新增 `IPAddress` → `ip` 分支，在 namespace 排除列表中新增 `IPAddress`，并同步更新整体契约注释。
- writable-scopes：`define "definitions.objectMeta"` 内的名称模式选择、namespace 排除条件与该模板整体契约注释；不修改其他资源身份分支。

### `templates/base/_k8s.tpl`

- access：write
- operations：在 `define "base.name"` 中新增 `ip` 标准化与校验分支，扩展未知模式允许集合消息，并同步更新整体契约注释。
- writable-scopes：`define "base.name"` 内 `ip` 相关分支与未知模式消息、该模板整体契约注释；不修改其他模式行为。

### `templates/base/_env.tpl`

- access：write
- operations：在 `K8S` 下新增 `PARENT_REFERENCE`。
- writable-scopes：新增键 `K8S.PARENT_REFERENCE`；不修改既有键。

### `templates/base/_get.tpl`

- access：read
- operations：`consume base.get` 的取值、必填、类型与返回边界。

### `templates/base/_field.tpl`

- access：read
- operations：`consume base.field` 的键值渲染与 `base.map`/`quote` 分派契约。

### `templates/base/_convert.tpl`

- access：read
- operations：`consume base.string.normalize` 与 `base.isFromYamlError` 契约。

### `templates/base/_types.tpl`

- access：read
- operations：`consume base.map` 的序列化与类型门禁契约。

## 验证设计

- 最小有效输入：`networking.ipAddress` 传入 IPv4 名称与两段式 `parentRef`（省略 `group`、`namespace`），验证固定头部、`metadata` 无 `namespace`、`spec.parentRef` 只含 `name` 与 `resource`。
- 较完整有效输入：完整四段 `parentRef`、`group` 与 `namespace` 非空、`metadata` 带 `labels` 与 `annotations`，验证字段顺序与 `namespace` 省略。
- `parentRef` 字符简写边界：`/services//web`、`/services/default/web`、`apps/statefulsets/default/db`、带首尾空白的简写。
- `parentRef` 关键失败：段数不为 4、必填段为空、段内含空白、非对象非字符串类型、缺失与纯空白。
- `base.name` 的 `ip` 模式：省略 group 的范围内验证 `192.0.2.10`、`2001:DB8::1`、首尾空白、`192.0.2.256`、`192.0.02.1`、`demo-app`、`fe80::1%eth0`、空字符串，并回归 `name`、`rbac`、`apiservice`、`clustertrustbundle`、`label` 的既有代表性取值。
- `definitions.objectMeta` 的 IPAddress 身份：验证 `name: 2001:DB8::1` 输出小写且无 `namespace`、非法 IP 名称中断、`Deployment` 身份行为不变。
- `definitions.parentReference` 直接调用：验证四个字段顺序、可选字段省略、必填字段缺失、`name` 非 RFC1035、`namespace` 非 RFC1123、非字符串标量中断、对象或数组字段中断、未知键忽略。
- 所有场景在 `/tmp/sd-kube-chart/` 新建的最小 application Chart 中执行 `helm template`，加载当前 change 变更的真实模板；不使用同名 fixture 替代被修改的 `base.name`、`base.env` 与 `definitions.objectMeta`。
