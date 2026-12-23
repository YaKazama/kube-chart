# 腾讯云 TKE TkeServiceConfig 模板支持设计

## 技术目标

- capability：`tencent.tke.serviceConfig.tkeServiceConfig`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/tencent/Tke/ServiceConfig/_TkeServiceConfig.tpl`（define `tencent.tke.serviceConfig.tkeServiceConfig`）
- capability：`tencent.tke.serviceConfig.tkeServiceConfigSpec`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/tencent/Tke/ServiceConfig/_TkeServiceConfigSpec.tpl`（define `tencent.tke.serviceConfig.tkeServiceConfigSpec`）
- capability：`tencent.tke.definitions.loadBalancer`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/tencent/Tke/Definitions/_LoadBalancer.tpl`（define `tencent.tke.definitions.loadBalancer`）
- capability：`tencent.tke.definitions.l7Listener`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/tencent/Tke/Definitions/_L7Listener.tpl`（define `tencent.tke.definitions.l7Listener`）
- capability：`tencent.tke.definitions.l4Listener`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/tencent/Tke/Definitions/_L4Listener.tpl`（define `tencent.tke.definitions.l4Listener`）
- capability：`tencent.tke.definitions.domain`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/tencent/Tke/Definitions/_Domain.tpl`（define `tencent.tke.definitions.domain`）
- capability：`tencent.tke.definitions.domainRule`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/tencent/Tke/Definitions/_DomainRule.tpl`（define `tencent.tke.definitions.domainRule`）
- capability：`tencent.tke.definitions.session`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/tencent/Tke/Definitions/_Session.tpl`（define `tencent.tke.definitions.session`）
- capability：`tencent.tke.definitions.l7HealthCheck`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/tencent/Tke/Definitions/_L7HealthCheck.tpl`（define `tencent.tke.definitions.l7HealthCheck`）
- capability：`tencent.tke.definitions.l4HealthCheck`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/tencent/Tke/Definitions/_L4HealthCheck.tpl`（define `tencent.tke.definitions.l4HealthCheck`）
- capability：`tencent.tke.definitions.proxyProtocol`
- artifact-type：Helm library Chart 命名模板
- target：`templates/cloud/tencent/Tke/Definitions/_ProxyProtocol.tpl`（define `tencent.tke.definitions.proxyProtocol`）

## 设计决策

### Decision: 模板目录与命名归属

- requirements：`TkeServiceConfig 资源渲染`、`TkeServiceConfigSpec 字段渲染`、`LoadBalancer 字段渲染`、`L7Listener 字段渲染`、`L4Listener 字段渲染`、`Domain 字段渲染`、`DomainRule 字段渲染`、`Session 字段渲染`、`L7HealthCheck 字段渲染`、`L4HealthCheck 字段渲染`、`ProxyProtocol 字段渲染`
- choice：资源与 Spec 放 `Tke/ServiceConfig`，模板名 `tencent.tke.serviceConfig.<能力>`；其余结构放 `Tke/Definitions`，模板名 `tencent.tke.definitions.<能力>`。
- rationale：用户确认的目录划分与命名；继承 `cloud/<Provider>` 的小写厂商段规则。

### Decision: 顶层资源与扁平输入

- requirements：`TkeServiceConfig 资源渲染`
- choice：固定输出 `cloud.tencent.com/v1alpha1` 与 `TkeServiceConfig`；设置资源身份并移除 `_pkind`，委托 `definitions.objectMeta` 与 `tencent.tke.serviceConfig.tkeServiceConfigSpec`；`metadata` 与 `l7Listeners`/`l4Listeners` 同层，不读取 `metadata`/`spec`/`loadBalancer` 包装键。
- rationale：遵循仓库顶层资源模板的扁平上下文与身份键约定；`TkeServiceConfig` 为命名空间级资源。

### Decision: Spec 透传与 loadBalancer 展平

- requirements：`TkeServiceConfigSpec 字段渲染`
- choice：`tkeServiceConfigSpec` 将当前上下文直接透传委托 `tencent.tke.definitions.loadBalancer`，不读取 `loadBalancer` 包装键；输出仍以 `loadBalancer` 字段包裹 `l7Listeners`/`l4Listeners`。
- rationale：规格要求 `l7Listeners` 与 `l4Listeners` 与 `metadata` 同层输入，输出保持 `spec.loadBalancer` 结构。

### Decision: 原生格式约束

- requirements：`原生格式约束`
- choice：对象字段只接受原生 map 并拒绝字符串简写，数组字段只接受对象元素并拒绝字符串、`null`、空对象；唯一例外是 `domain` 的显式空字符串，按 `Domain 字段渲染` 渲染为 `domain: ""`。
- rationale：draft 只接受原生格式，并明确要求 `domain` 显式空值必须渲染。

### Decision: L7 与 L4 结构拆分

- requirements：`L7Listener 字段渲染`、`L4Listener 字段渲染`、`Session 字段渲染`、`L7HealthCheck 字段渲染`、`L4HealthCheck 字段渲染`
- choice：L7 与 L4 监听器各自独立模板；`l7HealthCheck` 与 `l4HealthCheck` 因 `checkType` 枚举、`httpVersion` 与字段顺序不同拆分为两个模板；`session` 结构一致共用。
- rationale：两套健康检查字段集合与枚举不一致，共用会引入条件分支；session 无差异可复用。

### Decision: 枚举与数值归一化

- requirements：`L7Listener 字段渲染`、`L4Listener 字段渲染`、`DomainRule 字段渲染`、`L7HealthCheck 字段渲染`、`L4HealthCheck 字段渲染`
- choice：枚举字段先 `base.string.normalize` 解码再交 `base.string.enum` 做大小写不敏感归一化，最终由 `base.field` 的大小写敏感允许值列表终检；整数字段经 `base.scalar.int` 后按字段范围用 `base.port`、`base.int.range` 或 `base.int` 校验，不接受小数。
- rationale：复用既有枚举归一化与整数校验能力，避免在业务模板重复实现。

### Decision: 空值与布尔输出

- requirements：`L7Listener 字段渲染`、`Domain 字段渲染`、`ProxyProtocol 字段渲染`
- choice：可选字符串缺失、为 `null` 或空白时省略；`boolean` 字段经 `base.scalar.bool` 归一化，显式 `true`/`false` 必须输出，缺失或空白省略。
- rationale：遵循仓库统一的 boolean 与可选字符串输出规则。

### Decision: 跨字段约束

- requirements：`L7Listener 字段渲染`、`L4Listener 字段渲染`、`DomainRule 字段渲染`、`L7HealthCheck 字段渲染`、`L4HealthCheck 字段渲染`
- choice：`keepaliveEnable=1` 时 `snatEnable` 不能为 `false`；`intervalTime` 必须大于 `timeout`；`idleConnectTimeout` 仅 `TCP`/`UDP` 允许；`forwardType` 为 `HTTPS`/`GRPC` 时限制 `checkType`；`checkType=HTTP` 时 `httpVersion` 必填；违反约束时 `fail`。
- rationale：规格要求互斥与约束冲突必须中断，不做静默取舍。

## 依赖契约

### Dependency: `definitions.objectMeta`

- availability：existing
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：consume
- 契约引用：整体契约；调用前写入 `_kind`/`_rkind` 为 `TkeServiceConfig` 并移除 `_pkind`，输出命名空间级资源元数据。

### Dependency: `base.get`

- availability：existing
- source：`templates/base/_get.tpl`
- operation：consume
- 契约引用：`openspec/references/core-capabilities.md` 的 `base.get` 契约；必填字段传 `required=true`，可选字段使用默认模式。

### Dependency: `base.field`

- availability：existing
- source：`templates/base/_field.tpl`
- operation：consume
- 契约引用：`openspec/references/core-capabilities.md` 的 `base.field` 契约；按字段类型选择 `base.rawString`、`base.map`、`base.slice`、`base.int`、`base.bool`。

### Dependency: `base.string.normalize` 与 `base.string.enum`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- 契约引用：`openspec/references/core-capabilities.md` 的 YAML 标量归一化与枚举归一化；用于字符串解码、trim 与枚举官方拼写。

### Dependency: `base.scalar.int`、`base.scalar.bool`、`base.int`、`base.bool`

- availability：existing
- source：`templates/base/_scalar.tpl`、`templates/base/_types.tpl`
- operation：consume
- 契约引用：对应模板契约；用于整数与布尔字段的归一化、非法类型中断与最终渲染。

### Dependency: `base.port` 与 `base.int.range`

- availability：existing
- source：`templates/base/_validate.tpl`
- operation：consume
- 契约引用：对应模板契约；用于端口 `1～65535` 与整数字段闭区间校验。

### Dependency: `base.map`、`base.slice`、`base.rawString`

- availability：existing
- source：`templates/base/_types.tpl`、`templates/base/_convert.tpl`
- operation：consume
- 契约引用：对应模板契约；作为 `base.field` 的渲染模板输出 map、array 与字符串。

### Dependency: `base.isFromYamlError` 与 `base.isFromYamlArrayError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- 契约引用：`openspec/references/core-capabilities.md` 的 YAML 解析保护；校验子模板输出与数组恢复。

### Dependency: `tencent.tke.definitions.loadBalancer`

- availability：unavailable
- source：无
- operation：add
- input：与 `metadata` 字段同层的上下文 map，可包含 `l7Listeners`、`l4Listeners`，至少一个非空。
- output：按 `l7Listeners`、`l4Listeners` 顺序的 YAML 字段片段；两者均缺失或为空、元素非对象时中断。
- ownership：本 change 负责监听器数组边界与顺序，并委托 `l7Listener`、`l4Listener`。

### Dependency: `tencent.tke.definitions.l7Listener`

- availability：unavailable
- source：无
- operation：add
- input：原生 L7 Listener 对象 map，含 `protocol`、`port`、可选字段与 `domains`。
- output：按官方字段顺序的 YAML 字段片段；必填、枚举、范围或跨字段约束非法时中断。
- ownership：本 change 负责 L7 监听器字段校验并委托 `domain`。

### Dependency: `tencent.tke.definitions.l4Listener`

- availability：unavailable
- source：无
- operation：add
- input：原生 L4 Listener 对象 map，含 `protocol`、`port`、可选 `session`、`healthCheck`、`proxyProtocol` 等。
- output：按官方字段顺序的 YAML 字段片段；必填、枚举、范围或协议约束非法时中断。
- ownership：本 change 负责 L4 监听器字段校验并委托 `session`、`l4HealthCheck`、`proxyProtocol`。

### Dependency: `tencent.tke.definitions.domain`

- availability：unavailable
- source：无
- operation：add
- input：原生 Domain 对象 map，含必填 `domain`、可选 `http2` 与必填 `rules`。
- output：按 `domain`、`http2`、`rules` 顺序的 YAML 字段片段；`domain` 显式空字符串输出 `domain: ""`。
- ownership：本 change 负责 `domain` 空值渲染与 `rules` 数组边界，并委托 `domainRule`。

### Dependency: `tencent.tke.definitions.domainRule`

- availability：unavailable
- source：无
- operation：add
- input：原生 DomainRule 对象 map，含必填 `url` 与可选 `forwardType`、`session`、`scheduler`、`healthCheck`。
- output：按官方字段顺序的 YAML 字段片段；枚举或 `forwardType`/`checkType` 冲突时中断。
- ownership：本 change 负责规则字段校验并委托 `session`、`l7HealthCheck`。

### Dependency: `tencent.tke.definitions.session`

- availability：unavailable
- source：无
- operation：add
- input：原生 Session 对象 map，含必填 `enable` 与可选 `sessionExpireTime`。
- output：按 `enable`、`sessionExpireTime` 顺序的 YAML 字段片段；`enable` 缺失、范围非法时中断。
- ownership：本 change 负责 Session 字段校验与渲染，不依赖其他结构模板。

### Dependency: `tencent.tke.definitions.l7HealthCheck`

- availability：unavailable
- source：无
- operation：add
- input：原生 L7 健康检查对象 map，含必填 `enable` 与 L7 可选字段。
- output：按官方字段顺序的 YAML 字段片段；`intervalTime`/`timeout` 关系或字段非法时中断。
- ownership：本 change 负责 L7 健康检查字段校验与渲染。

### Dependency: `tencent.tke.definitions.l4HealthCheck`

- availability：unavailable
- source：无
- operation：add
- input：原生 L4 健康检查对象 map，含必填 `enable`、可选 `checkType`、`httpVersion` 等。
- output：按官方字段顺序的 YAML 字段片段；`checkType=HTTP` 缺少 `httpVersion`、范围或枚举非法时中断。
- ownership：本 change 负责 L4 健康检查字段校验与渲染。

### Dependency: `tencent.tke.definitions.proxyProtocol`

- availability：unavailable
- source：无
- operation：add
- input：原生 ProxyProtocol 对象 map，可选 `enable`。
- output：显式 `enable` 的 YAML 字段片段；缺失时为空输出。
- ownership：本 change 负责 `enable` 布尔字段渲染。

### Dependency: `tencent.tke.serviceConfig.tkeServiceConfigSpec`

- availability：unavailable
- source：无
- operation：add
- input：与 ObjectMeta 字段同层的 map，可包含 `l7Listeners`、`l4Listeners`，至少一个非空。
- output：只含 `loadBalancer` 的 YAML 字段片段；`l7Listeners` 与 `l4Listeners` 均缺失、为空或非法时中断。
- ownership：本 change 负责透传上下文、`spec` 字段边界并委托 `loadBalancer`，不读取 `loadBalancer` 包装键。

### Dependency: `tencent.tke.serviceConfig.tkeServiceConfig`

- availability：unavailable
- source：无
- operation：add
- input：可写 map 上下文，含 ObjectMeta 字段与 `l7Listeners`/`l4Listeners`。
- output：包含 `apiVersion`、`kind`、`metadata`、`spec` 的 `TkeServiceConfig` YAML 字符串。
- ownership：本 change 负责固定资源身份、字段顺序与 `status` 排除。

## 代码边界

### `templates/cloud/tencent/Tke/ServiceConfig/_TkeServiceConfig.tpl`

- access：write
- operations：`add` `tencent.tke.serviceConfig.tkeServiceConfig`
- writable-scopes：整文件（新建）

### `templates/cloud/tencent/Tke/ServiceConfig/_TkeServiceConfigSpec.tpl`

- access：write
- operations：`add` `tencent.tke.serviceConfig.tkeServiceConfigSpec`
- writable-scopes：整文件（新建）

### `templates/cloud/tencent/Tke/Definitions/_LoadBalancer.tpl`

- access：write
- operations：`add` `tencent.tke.definitions.loadBalancer`
- writable-scopes：整文件（新建）

### `templates/cloud/tencent/Tke/Definitions/_L7Listener.tpl`

- access：write
- operations：`add` `tencent.tke.definitions.l7Listener`
- writable-scopes：整文件（新建）

### `templates/cloud/tencent/Tke/Definitions/_L4Listener.tpl`

- access：write
- operations：`add` `tencent.tke.definitions.l4Listener`
- writable-scopes：整文件（新建）

### `templates/cloud/tencent/Tke/Definitions/_Domain.tpl`

- access：write
- operations：`add` `tencent.tke.definitions.domain`
- writable-scopes：整文件（新建）

### `templates/cloud/tencent/Tke/Definitions/_DomainRule.tpl`

- access：write
- operations：`add` `tencent.tke.definitions.domainRule`
- writable-scopes：整文件（新建）

### `templates/cloud/tencent/Tke/Definitions/_Session.tpl`

- access：write
- operations：`add` `tencent.tke.definitions.session`
- writable-scopes：整文件（新建）

### `templates/cloud/tencent/Tke/Definitions/_L7HealthCheck.tpl`

- access：write
- operations：`add` `tencent.tke.definitions.l7HealthCheck`
- writable-scopes：整文件（新建）

### `templates/cloud/tencent/Tke/Definitions/_L4HealthCheck.tpl`

- access：write
- operations：`add` `tencent.tke.definitions.l4HealthCheck`
- writable-scopes：整文件（新建）

### `templates/cloud/tencent/Tke/Definitions/_ProxyProtocol.tpl`

- access：write
- operations：`add` `tencent.tke.definitions.proxyProtocol`
- writable-scopes：整文件（新建）

## 验证设计

- 真实依赖：复用本 Chart 现有 `definitions.objectMeta` 与 `base.*` 正式模板；在 `/tmp/sd-kube-chart/cloud-tencent-tke-servcie-config` 的最小 application Chart 中装载本 library Chart 与 values，不创建模板替身。
- 最小有效场景：`helm template` 渲染含合法名称与顶层 `l7Listeners`（仅必填字段）的 TkeServiceConfig，断言输出字段顺序为 `apiVersion`、`kind`、`metadata`、`spec`，不补全默认值且不含 `status`。
- 较完整有效场景：覆盖顶层 L7/L4 监听器全部字段、`domain: ""` 显式空字符串、嵌套 `session`/`healthCheck`/`proxyProtocol`、枚举大小写归一化与数值边界。
- 关键失败场景：覆盖必填缺失、对象字段字符串简写、数组元素非对象、枚举/范围非法、`keepaliveEnable`/`snatEnable` 冲突、`intervalTime`/`timeout` 冲突、`forwardType`/`checkType` 冲突、`checkType=HTTP` 缺少 `httpVersion`、`httpCheckDomain` 为空、仅以 `loadBalancer` 包装键提供监听器与顶层 `l7Listeners`/`l4Listeners` 均缺失或为空；断言非零退出且错误指向对应字段。
