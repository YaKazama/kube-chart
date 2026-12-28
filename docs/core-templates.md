# 核心模板与公共能力

本 Chart 除资源模板外还提供公共 `base.*` 能力与 `chart.render` 入口。用户通常不需要直接调用 `base.*`，但需要了解它们定义的取值、类型与渲染约定；在自定义模板或排查渲染失败时可直接使用。

## `chart.render`

按目标模板名称调用命名模板，并在调用前把值原样注入 `.Context`。

- 入参：`list [目标模板名称, 上下文, 值]`，2 或 3 项。
- 目标模板名称必须为非空 string；上下文必须为 map；值任意类型，可省略。
- 值存在且非 `nil` 时写入 `.Context`，保留原生类型，`false`、`0`、空字符串与空集合也会写入；值省略或为 `nil` 时不写入。
- 不拷贝上下文，直接作用于传入的上下文。
- 参数非法时以 `[chart.render]` 前缀中断渲染。

```gotemplate
{{- include "chart.render" (list "apps.deployment" . .Values.Deployment) -}}
```

## 取值：`base.get`

调用格式：

```gotemplate
{{- $raw := include "base.get" (list $ctx "replicas" (dict "type" "int" "required" true "allowEmpty" false)) -}}
```

- 入参：`list [上下文, 点分路径, (dict 选项)]`；前两项必填，选项 dict 可省略。
- 选项键严格区分大小写，只允许 `type`、`allowEmpty`、`required`、`alias`、`mergeMode`、`debug`。
- 数据源优先级：上下文自身 > `.Context` > `.Values` > `.Values.global`。
- 同一数据源内优先级：`_alias` 映射表项 > 非空同级 `<叶子>Alias` > 规范键。
- `type`：空字符串或 `int`、`int64`、`float64`、`atoi`、`toString`、`toStrings`、`toDecimal`、`quote`、`squote`。
- `allowEmpty`（默认 `true`）：为 `false` 时，去除首尾空白后为空的 string 叶子值按未命中处理并记录；若最终没有其他非空值，则中断并报显式空字符串不允许。
- `required`（默认 `false`）：路径缺失或为空时中断。
- `alias`（默认 `true`）：为 `false` 时关闭 `_alias` 与同级 `<叶子>Alias`。
- `mergeMode`：map 支持 `left`（默认，保留高优先级值）与 `right`（低优先级覆盖高优先级）；list 支持 `concat`（默认，按来源顺序拼接去重）与 `replace`（后命中的非空 list 替换）。
- `base.get` 的这些集合合并模式属于现有公共契约。通用对象覆盖和 Kubernetes array patch merge 规则用于调用方显式合并，不能把 `base.get` 的默认 `concat` 解释为自动 patch merge。改变 `base.get` 默认行为需要单独的兼容性变更。
- `debug`（默认 `false`）：输出取值过程调试信息。
- 返回值是可由 `fromYaml` 解析的 YAML 字符串；整数值 float64 在 basic 分支输出十进制整数文本，避免科学计数法。
- 参数数量、选项键、选项类型、路径为空、非法类型或合并模式不匹配时以 `[base.get]` 前缀中断。

## 渲染：`base.field`

调用格式：

```gotemplate
{{- include "base.field" (list "replicas" $replicas "base.int") -}}
```

- 入参：`list [键名, 原始值, 渲染模板, 允许值列表]`，前两项必填，后两项可选。
- 默认渲染模板 `base.string`；`quote` 强制单行双引号；`containers.env` 路由到容器环境变量专用处理（内部存在但当前无业务调用方）。
- 指定允许值列表时强制使用 `base.string`，并在输出前校验枚举（大小写敏感，应传入官方拼写）。
- 渲染结果为空时不输出字段；map、list 与容器环境变量使用换行缩进；多行字符串使用 `|-` 块标量；其他值使用单行键值对。

## YAML 标量解码

- `base.scalar`：将 YAML 标量文本解码为 `{kind, value}` map。空输入、`null`、`~` 返回 `kind: invalid`；字符串保留字面值；bool 输出 `true`/`false`；整数输出十进制；整数值 float64 输出十进制整数；map/list 与非法标量中断。
- `base.scalar.bool`：`null`、空字符串、仅空白返回空字符串（未设置）；其余经 `base.scalar` 解码后交 `base.bool`。
- `base.bool`：接受原生 bool 或任意大小写 `true`/`false` 字符串，输出小写文本；其他输入中断。
- `base.scalar.int`：空值返回空字符串；其余解码后交 `base.int`；第二项 `allowQuoted=false` 时带引号整数字符串保持中断。
- `base.int`：接受 int/int64、无小数 float64、去空白后全为数字的无符号十进制整数字符串（折叠前导零），输出十进制文本；小数、符号字符串与越界中断。
- `base.signedInt`：接受 int/int64、无小数 float64 或带符号十进制字符串（`[+-]?[0-9]+`），按 int64 闭区间校验并归一化。
- `base.int.positive`：非负整数；委托 `base.int` 后确认 `>= 0`。
- `base.scalar.rollingUpdate`：解码并 trim IntOrString 文本，不做形态判定。
- `base.string.normalize`：按 YAML 标量语义解码；空字符串与 `null` 返回空字符串，仅接受 string，其他类型中断。

## 类型功能与序列化

- `base.map`：校验 map 并用 `toYamlPretty` 输出；空 map 输出 `{}`。
- `base.slice`：校验 slice 并用 `toYamlPretty` 输出；空 slice 输出 `[]`。
- `base.normalize.numbers`：对 `dict "v" <value>` 原地递归归一化，将整数值 float64（int64 范围内）替换为 int64；不修改其他类型。
- `base.string`：非空字符串，trim 后折叠连续前导零（如 `0000` -> `0`），`0x`/`0o` 前缀原样返回。
- `base.int.range`：数值区间校验，`list [num]` / `[num, min]` / `[num, min, max]`（`min` 或 `max` 可为 `nil` 表示省略一侧）。
- `base.port`：校验 1–65535 端口并归一化为 int。
- `base.fileMode`：校验八进制 0000–0777（或对应十进制 0–511）文件模式，返回十进制 int。
- `base.ftoi`：仅接受 float64 并截断为 int（公共工具，当前资源模板未直接使用）。
- `base.btoa`：仅接受 bool，输出 `"true"`/`"false"` 字符串（公共工具，当前资源模板未直接使用）。

## 字符串与枚举

- `base.string.normalize`：按 YAML 标量语义解码，空字符串与 `null` 返回空字符串，仅接受 string。
- `base.string.enum`：`list [值, 允许值列表]`，按大小写不敏感匹配并返回允许值列表中的官方拼写；不负责 trim。
- `base.string.verify`：`list [字符串, 正则]`，先 trim 再匹配，失败中断。
- `base.string.empty`、`base.isMultiLine`、`base.rawString`：字符串辅助工具（`rawString` 保留原值，`isMultiLine` 判断是否含换行，`empty` 对空白输出 `""`）。
- `base.labelKey`：校验 Kubernetes 标签键语法（可选 `<prefix>/<name>`），返回 trim 后的键。
- `base.failed`：统一错误上报，`fail` 并输出 `[模板名] invalid value ...`（可选行号）。

## YAML 解析保护

- `base.isFromYamlError`：判断 `fromYaml` 返回值是否为 Helm 错误 map（含 `Error` 键时返回 `"true"`）。
- `base.isFromYamlArrayError`：判断 `fromYamlArray` 返回值是否为 Helm 错误（首项为 string 且以 `error unmarshaling JSON` 或 `error converting YAML to JSON` 开头，忽略大小写）。

## Kubernetes 命名与标签

- `base.name`：解析并校验 Kubernetes 名称。上下文为 map 时按 `fullname` > `name` 取值；也可直接传字符串，或 `list [上下文/字符串, 模式]`。
  - 默认模式标准化为小写、去空白、去尾部 `-`，按 RFC1035 标签校验（≤ 63）。
  - `rbac`：保留大小写，仅去空白，允许字母、数字、`.`、`_`、`:`、`-`，≤ 253。
  - `clustertrustbundle`：保持原值，冒号分隔的 RFC1123 子域名序列，≤ 253。
  - `apiservice`：至少包含一个点号，校验 `<version>.<group>` 或 `v1.` 形态，每段 ≤ 63，总长 ≤ 253。
  - `ip`：IPv4 或 IPv6 字面量（拒绝 `%zone`），去首尾空白并转小写。
  - `label`：标签值规则（≤ 63，首尾为字母或数字，中间允许 `-`、`_`、`.`）；不匹配时返回空串而不中断。
- `base.namespace`：从 map 的 `namespace` 取值或直接传字符串；缺失用 `default`；标准化为小写、去空白、去尾 `-`，按 RFC1123 DNS Label 校验（≤ 63）。
- `base.rfc`：按模式校验字符串：`1035`（RFC1035 Label）、`1123`（RFC1123 Label）、`1123sub`（RFC1123 Subdomain，≤ 253）、`rbac`。
- `base.chart`：由 `.Chart.Name` 与 `.Chart.Version` 生成 `name-version` 形式的 chart 名称（`+` 替换为 `_`，截断 63，去尾 `-`）；缺少 Chart 信息时生成 `chart-<8 位随机小写字母>`。
- `base.helmLabels`：输出 `helm.sh/chart` 与 `app.kubernetes.io/managed-by` 两个标准标签。
- `base.labels`：按优先级合并：`justNameLabel=true` 只输出名称派生标签；提供 `labels` 时合并自定义标签并可选追加 Helm 标准标签；最终标签集合为空时尝试从名称派生 `name` 标签（不合法时省略，不中断）。

## Quantity 与时间

- `base.quantity`：`list [value, category]`，按类别分派：
  - `cpu`：非负整数或 `<整数>m`；归一化并折叠前导零。
  - `memory`：`<整数><单位>`，单位为 `Ki`、`Mi`、`Gi`、`Ti`、`Pi`、`Ei`、`k`、`M`、`G`、`T`、`P`、`E`；零值 `0` 允许。
  - `storage`：与 `memory` 同格式。
  - `extended`：非负整数。
  - `generic`：按 Kubernetes 官方 Quantity 语法（`<signedNumber><suffix>`，含小数、指数、binarySI/decimalSI）校验并保留去首尾空白后的原文本。
- `base.quantity.ge`：`list [left, right]`，比较两个存储类 Quantity；`left >= right` 返回 `"true"`。
- `base.time`：同时支持时间点与时长。
  - 数字或纯整数字符串：按秒数转为 Go duration 文本（如 `300` -> `5m0s`）。
  - Go duration 字符串（`ns`/`us`/`µs`/`ms`/`s`/`m`/`h`）：原样返回。
  - RFC3339 时间戳：原样返回。
  - 非整数、非法格式与其他类型中断。

## Kubernetes 版本选择

- `base.kubeVersion`：接受 `.Capabilities`，返回去除 `v` 前缀与 `-` 后供应商后缀的 Kubernetes 版本（例如 `v1.37.0-eks-...` -> `1.37.0`）；缺失或格式非法中断。
- `base.kubeVersionCompare`：`list [Capabilities, semver 约束]`，返回 `"true"`/`"false"`。
- `base.apiVersion`：`list [Capabilities, 映射]`，映射为“最低 Kubernetes 版本 -> API 版本段”，返回不高于当前版本的最高匹配 API 版本段。

以下资源模板按 Kubernetes 版本输出 `apiVersion`：

- `certificates.clusterTrustBundle`、`certificates.podCertificateRequest`：Kubernetes `>= 1.37` 输出 `certificates.k8s.io/v1`，否则 `certificates.k8s.io/v1beta1`。
- `storagemigration.storageVersionMigration`：Kubernetes `>= 1.37` 输出 `storagemigration.k8s.io/v1`，否则 `storagemigration.k8s.io/v1beta1`。

## FileRefs：`base.fileRefs`

从 Chart 内文件读取数据并与原生字段合并，是 `*FileRefs` 的唯一对外入口。

- 入参 dict：`files`（Helm `.Files`）、`fileRefs`（`<key>FileRefs` 原始文本）、`native`（原生字段文本）、`type`（`map`/`slice`/`string`）、`owner`、`key`。
- `fileRefs` 非空时读取文件，`files` 必填。
- 合并语义：string 原生非空优先；slice 原生条目在前并去重；map 递归合并且原生键优先。
- 类型不一致、读取失败、合并冲突、任一层级 `null` 或参数非法时中断。

## 网络与路径

- `base.net`：`list [值, 模式]`；`ip`（IPv4，可带 CIDR）、`domain`（域名）、`dns`（严格 IPv4/IPv6/域名）。
- `base.net.hostPort`：`list [值, 默认端口, strict]`；接受 IPv4/IPv6 host:port，IPv6 输出带方括号；`strict=false` 时非法返回空字符串。
- `base.net.cidr`：校验 `<address>/<prefix>`，标准 IPv4（前缀 0–32）或 IPv6（前缀 0–128，不接受 `%zone`），返回 `address/<十进制前缀>`。
- `base.net.cidr.contains`：`list [cidr, value]`，判断 IPv4 CIDR 是否包含另一 IPv4 CIDR，返回 `"true"`/`"false"`。
- `base.path`：`list [路径, 模式, 保留尾部斜杠]`；`abs` 绝对路径、`rel` 相对路径、`uri` 绝对路径并可保留尾部斜杠。只做字符串归一化（trim 与 clean），不访问文件系统。

## 常量与调度辅助

- `base.env`：输出公共正则与分隔符常量集合（供模板内部复用；用户无需直接调用）。
- `base.fieldsV1`：校验 Kubernetes FieldsV1 格式（`.`、`f:fieldName`、`i:index`、`v:value`、`k:key`）。
- `base.rollingUpdate`：校验 IntOrString 形式的 RollingUpdate 值（整数、纯数字字符串或百分比字符串）。
- 调度辅助：`base.schedulingValue`（短/长键互斥取值）、`base.arrayField`（调度术语数组）、`base.weightField`（权重 1–100）、`base.termField`（单个术语）、`base.structField`（委托结构字段）；这些模板供 `definitions.*` 调度结构内部使用。

## 集合与转换辅助

当前无资源模板调用但按决策保留的 `base.*` 模板（`base.failed`、`base.map.merge`、`base.map.verify`、`base.slice.allows`、`base.slice.ips`、`base.fieldsV1`、`base.kubeVersionCompare`、`base.btoa`、`base.ftoi`、`base.isMultiLine`、`base.process.containers.env`、`base.slice.quote`）见 [保留的未调用公共能力](base-reserved-templates.md)。

- `base.map.dig`：按点分路径安全取值，不存在时返回默认值。
- `base.map.b64enc`：对 map 的标量值做 Base64 编码（供 `core.secret`、`core.configMap` 等在内部使用）。
- `base.map.verify`：按正则逐项校验 map。
- `base.map.merge`：按指定字段把多个 map 构建为索引 map。
- `base.slice.ips`：校验 IP 列表并去重。
- `base.slice.allows` / `base.slice.excludes`：按允许/禁止列表过滤或校验。
- `base.slice.ascending`：校验数值列表升序（支持严格模式）。
- `base.slice.cleanup`：递归清洗混合类型数据（字符串拆分、去重、可选数值模式与自定义处理模板）。
- `base.slice.quote`：将 YAML 单引号替换为双引号（供历史辅助使用）。
