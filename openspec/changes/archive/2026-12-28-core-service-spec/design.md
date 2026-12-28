# core-service-spec 设计

## 技术目标

- capability：`core.serviceSpec`
- artifact-type：Helm library Chart 命名模板（Kubernetes 资源 Spec 片段）
- target：`core.serviceSpec` → `templates/api-resources/Core/_ServiceSpec.tpl`

- capability：`definitions.servicePort`
- artifact-type：Kubernetes 共享结构命名模板
- target：`definitions.servicePort` → `templates/api-resources/Definitions/_ServicePort.tpl`

- capability：`definitions.sessionAffinityConfig`
- artifact-type：Kubernetes 共享结构命名模板
- target：`definitions.sessionAffinityConfig` → `templates/api-resources/Definitions/_SessionAffinityConfig.tpl`

- capability：`definitions.clientIPConfig`
- artifact-type：Kubernetes 共享结构命名模板
- target：`definitions.clientIPConfig` → `templates/api-resources/Definitions/_ClientIPConfig.tpl`

- capability：`base.env`
- artifact-type：共用正则常量
- target：`K8S.SERVICE_PORT` → `templates/base/_env.tpl`

## 设计决策

### Decision: ServiceSpec 字段顺序与类型分支

- requirements：`ServiceSpec 字段渲染`、`ServiceSpec 字段校验`
- choice：按 API 字段首字母顺序逐字段 `base.get` 取值后渲染；boolean 用 `base.scalar.bool`，枚举用 `base.string.enum`，array 用 `fromYamlArray` 后逐元素归一。
- rationale：与官方字段表及 `toYamlPretty` 顺序一致。

### Decision: ServicePort 统一归一化入口

- requirements：`ports 多类型输入`、`ServicePort 字段渲染与校验`
- choice：`core.serviceSpec` 只校验元素为 map 或 string 并把元素交给 `definitions.servicePort`；子模板在入口用 `K8S.SERVICE_PORT` 解析 string，map 分支对 `targetPort` 做 `int`/`float64`/`string` 标量类型门禁，归一为统一字段后共用校验与渲染。
- rationale：结构归子模板解析，map 与 string 输出一致。

### Decision: sessionAffinityConfig 标量归一

- requirements：`sessionAffinityConfig 与 clientIPConfig`
- choice：`core.serviceSpec` 先区分 map 与标量（`base.scalar` kind 限 `int`/`float64`/`string`，否则中断），再把归一文本交给 `definitions.sessionAffinityConfig`；该子模板把标量包装为 `dict "timeoutSeconds" <scalar>` 后交 `definitions.clientIPConfig`，并在 `clientIP` 下渲染结果。
- rationale：类型门禁在字段拥有者，标量与 map 共用渲染路径。

### Decision: 正则常量归属

- requirements：`ports 多类型输入`
- choice：在 `templates/base/_env.tpl` 的 `K8S` 下新增 `SERVICE_PORT` 常量，全量锚定并内联端口 1-65535 范围与协议枚举。
- rationale：固定正则集中定义于 `base.env`，不内联表达式。

### Decision: 端口与整数范围选择

- requirements：`ServiceSpec 字段校验`、`ServicePort 字段渲染与校验`、`sessionAffinityConfig 与 clientIPConfig`
- choice：端口统一经 `base.port` 校验 1-65535；`timeoutSeconds` 经 `base.int` 与 `base.int.range` 校验 1-86400。
- rationale：用户确认端口统一 1-65535 以兼容自定义范围。

## 依赖契约

### Dependency: `base.get`

- availability：existing
- source：templates/base/_get.tpl
- operation：consume
- input：`core-capabilities.md` 定义 `list [上下文, 点分路径, 选项 dict]`
- output：YAML 字符串
- ownership：base 负责取值来源与别名

### Dependency: `base.field`

- availability：existing
- source：templates/base/_types.tpl
- operation：consume
- input：`core-capabilities.md` 定义 `list [key, value, 渲染模板, 允许值列表]`
- output：YAML 字段片段
- ownership：base 负责输出格式与枚举门禁

### Dependency: `base.scalar`、`base.scalar.bool`

- availability：existing
- source：templates/base/_scalar.tpl
- operation：consume
- input：raw string 或 list [raw, allowQuoted]
- output：含 `kind`、`value` 的 map 或小写布尔文本
- ownership：base 负责 YAML 标量解码与布尔归一化

### Dependency: `base.string.normalize`、`base.string.enum`

- availability：existing
- source：templates/base/_convert.tpl
- operation：consume
- input：字符串；枚举为 list [值, 允许值列表]
- output：归一化字符串；非法枚举给出允许值列表并中断
- ownership：base 负责标量解码与大小写不敏感枚举匹配

### Dependency: `base.port`、`base.int`、`base.int.range`

- availability：existing
- source：templates/base/_validate.tpl、templates/base/_types.tpl
- operation：consume
- input：整数、整数值 float64 或纯数字字符串；范围 list [num, min, max]
- output：校验通过的整数
- ownership：base 负责端口 1-65535 与区间校验

### Dependency: `base.net.cidr`

- availability：existing
- source：templates/base/_validate.tpl
- operation：consume
- input：CIDR 字符串
- output：归一化 `<address>/<prefix>` 字符串
- ownership：base 负责 CIDR 形态与前缀范围校验

### Dependency: `base.rfc`

- availability：existing
- source：templates/base/_k8s.tpl
- operation：consume
- input：list [值, 模式]
- output：校验通过的原值
- ownership：base 负责 RFC 格式校验

### Dependency: `base.map`、`base.slice`

- availability：existing
- source：templates/base/_types.tpl
- operation：consume
- input：解析后的 map 或 slice
- output：YAML 文本
- ownership：base 负责类型门禁与序列化

### Dependency: `base.isFromYamlError`、`base.isFromYamlArrayError`

- availability：existing
- source：templates/base/_convert.tpl
- operation：consume
- input：`fromYaml`/`fromYamlArray` 返回值
- output：布尔字符串
- ownership：base 负责解析错误识别

### Dependency: `base.env`

- availability：existing
- source：templates/base/_env.tpl
- operation：update
- input：占位值
- output：含 `K8S.SERVICE_PORT` 的常量 Map
- ownership：base 负责常量声明；本 change 只新增 `K8S.SERVICE_PORT`，业务模板读取该新增键及既有 `K8S`、`NET`、`TYPES` 常量

### Dependency: `definitions.servicePort`

- availability：unavailable
- source：无
- operation：add
- input：ServicePort map 或 string 简写 `<port>[:nodePort][=targetPort][/protocol][@appProtocol][#name]`
- output：ServicePort YAML 字段片段；格式或字段非法时中断
- ownership：本 change 创建，负责 string 简写解析与 ServicePort 字段渲染

### Dependency: `definitions.sessionAffinityConfig`

- availability：unavailable
- source：无
- operation：add
- input：SessionAffinityConfig map（含 `clientIP`）或 timeoutSeconds 整数/纯数字 string
- output：SessionAffinityConfig YAML 字段片段；非 map/整数类型或 `clientIP` 输出非法 YAML 时中断
- ownership：本 change 创建，负责 `clientIP` 取值、标量包装与 `clientIP` 委托渲染

### Dependency: `definitions.clientIPConfig`

- availability：unavailable
- source：无
- operation：add
- input：ClientIPConfig map 或 timeoutSeconds 标量
- output：ClientIPConfig YAML 字段片段；越界或非整数时中断
- ownership：本 change 创建，负责 `timeoutSeconds` 校验与渲染

## 代码边界

### `templates/base/_env.tpl`

- access：write
- operations：在 `K8S` 下新增 `SERVICE_PORT` 常量
- writable-scopes：`K8S.SERVICE_PORT`

### `templates/api-resources/Core/_ServiceSpec.tpl`

- access：write
- operations：新增 `core.serviceSpec`
- writable-scopes：整文件（新建）

### `templates/api-resources/Definitions/_ServicePort.tpl`

- access：write
- operations：新增 `definitions.servicePort`
- writable-scopes：整文件（新建）

### `templates/api-resources/Definitions/_SessionAffinityConfig.tpl`

- access：write
- operations：新增 `definitions.sessionAffinityConfig`
- writable-scopes：整文件（新建）

### `templates/api-resources/Definitions/_ClientIPConfig.tpl`

- access：write
- operations：新增 `definitions.clientIPConfig`
- writable-scopes：整文件（新建）

## 验证设计

- 典型：完整 ServiceSpec 字段顺序、ports map/string/混排、sessionAffinityConfig map 与整数/纯数字 string。
- 边界：`80`、`80:30080`、`80=8080`、`80:30080=8080/tcp@kubernetes.io/h2c#http`、`53/UDP`、`targetPort` 端口名 `80=http`；`timeoutSeconds` 1 与 86400。
- 失败：`ports` 格式不匹配（`80/icmp`、缺 port、越界 70000/0、含空白分隔符）、`protocol` 非枚举、`name`/`appProtocol` 格式非法、未知枚举 `type`、`timeoutSeconds` 0/86401/非整数、非法输入类型（ports 非数组、元素非 map/string、sessionAffinityConfig 非 map/标量）。
- 真实依赖：`base.*` 与 `core.serviceSpec` 使用仓库真实实现；`definitions.*` 使用本 change 新建实现。
