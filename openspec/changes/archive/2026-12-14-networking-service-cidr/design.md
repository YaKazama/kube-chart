# networking.serviceCIDR 设计

## 技术目标

- capability：`networking.serviceCIDR`
- artifact-type：Helm library Chart 命名模板
- target：`templates/api-resources/Networking/_ServiceCIDR.tpl` 的 `networking.serviceCIDR` 与 `templates/api-resources/Networking/_ServiceCIDRSpec.tpl` 的 `networking.serviceCIDRSpec`

## 设计决策

### Decision: 顶层资源模板固定身份

- requirements：`ServiceCIDR 资源渲染`
- choice：`networking.serviceCIDR` 在 define 内先将 `_rkind`、`_kind` 原地设为 `ServiceCIDR` 并移除 `_pkind`，随后依次渲染固定 `apiVersion`、固定 `kind`、`metadata`、`spec`；`metadata` 委托 `definitions.objectMeta`，`spec` 委托 `networking.serviceCIDRSpec`，二者均透传当前上下文，并在 YAML 解析错误、空输出或 `metadata` 缺少 `name` 时中断。
- rationale：与 `networking.ipAddress`、`networking.networkPolicy` 的既有模式一致；字段顺序取自本地 `kubernetes-api-v1.36.html` 的 ServiceCIDR 字段表。

### Decision: metadata 集群级排除

- requirements：`ServiceCIDR 资源渲染`
- choice：在 `definitions.objectMeta` 的 namespace 排除列表中新增 `ServiceCIDR`，并同步相邻排除说明注释；资源模板仍按上下文透传委托。
- rationale：ServiceCIDR 为集群级资源，必须不输出 `metadata.namespace`；排除列表是该能力的既有收口位置，避免在资源模板内删除键或复制 namespace 逻辑。

### Decision: cidrs 拆分与规范化

- requirements：`cidrs 校验与输出`
- choice：`networking.serviceCIDRSpec` 用 `base.get` 必填读取 `cidrs`，以 `fromYamlArray` 恢复并排除解析错误，逐元素执行 string 门禁；再以 `base.slice.cleanup` 配合 `base.env` 的 `SPLIT.SPACE_COMMA` 完成拆分、trim、去空与原始去重；随后逐项委托 `base.net.cidr` 校验并取得规范化结果，最终对规范化结果执行 `mustUniq`。
- rationale：`base.slice.cleanup` 的 `define` 参数在剔除空片段之前执行，若直接传入 `base.net.cidr`，仅分隔符的片段会先触发 CIDR 校验失败；因此拆分与校验分两步，既复用既有能力又保持去空语义。`base.net.cidr` 已覆盖 IPv4/IPv6 前缀范围与 zone 后缀拒绝。

### Decision: 数量与地址族校验

- requirements：`cidrs 校验与输出`
- choice：在规范化去重后检查列表非空、元素数不超过 2，并以 CIDR 是否包含 `:` 区分 IPv6 与 IPv4，构建族计数 map，同一族出现第二次时中断。
- rationale：本地 API 镜像说明 `cidrs` 最多 2 个且每种 IP 地址族各至多 1 个；规范化后的 CIDR 中仅 IPv6 含 `:`，与 `definitions.ipBlock` 的族判定方式一致。

### Decision: cidrs 渲染

- requirements：`cidrs 校验与输出`
- choice：非空且通过校验的 `cidrs` 交由 `base.field (list "cidrs" $cidrs "base.slice")` 渲染。
- rationale：string array 字段使用既有 `base.slice` 渲染契约，不引入自定义序列化。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list [context, "cidrs", (dict "required" true)]`
- output：YAML 字符串；缺失、空 array 或显式空值中断
- ownership：取值、数据源优先级、别名与必填失败由 `base.get` 负责；`networking.serviceCIDRSpec` 负责 `cidrs` 的字段语义。

### Dependency: `base.isFromYamlArrayError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYamlArray` 的返回值
- output：布尔字符串 `"true"` / `"false"`
- ownership：只识别解析错误形态；调用方负责中断决策。

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` 的返回值
- output：布尔字符串 `"true"` / `"false"`
- ownership：只识别解析错误形态；调用方负责中断决策。

### Dependency: `base.slice.cleanup`

- availability：`existing`
- source：`templates/base/_collection.tpl`
- operation：`consume`
- input：`list [string array, base.env 的 SPLIT.SPACE_COMMA]`
- output：YAML 字符串列表；string 模式保留原文，拆分后 trim、去重并剔除空字符串
- ownership：拆分、trim、去重与去空由 `base.slice.cleanup` 负责；`networking.serviceCIDRSpec` 负责逐项 CIDR 校验与最终数量、地址族判断。

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`consume`
- input：空字符串
- output：包含 `SPLIT.SPACE_COMMA` 的 YAML map
- ownership：正则常量唯一来源；调用方不得内联等价表达式。

### Dependency: `base.net.cidr`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：CIDR 字符串
- output：`address/prefix` 规范化字符串；非 string、缺少或多余 `/`、前缀非无符号十进制、IPv6 zone、非法地址或前缀越界时中断
- ownership：CIDR 合法性与前缀范围由 `base.net.cidr` 负责；调用方负责空片段剔除与去重时机。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list ["cidrs", cidrs, "base.slice"]`
- output：可嵌入 spec 的 YAML 键值对
- ownership：单字段渲染由 `base.field` 负责；字段生效判断由调用方负责。

### Dependency: `base.slice`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：string 列表
- output：YAML 列表字符串；非 slice 输入中断
- ownership：最终类型门禁与序列化由 `base.slice` 负责。

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`update`
- input：可写 map 上下文与 `_kind`、`_rkind` 身份键
- output：可嵌入 metadata 的 YAML 字段片段；namespace 排除列表新增 `ServiceCIDR` 后不再输出 namespace
- ownership：metadata 字段取值、校验与渲染由 `definitions.objectMeta` 负责；`networking.serviceCIDR` 只设置身份键并校验解析错误、空输出与 `name` 存在性。

## 代码边界

### `templates/api-resources/Networking/_ServiceCIDR.tpl`

- access：`write`
- operations：`add`
- writable-scopes：新文件中的 `networking.serviceCIDR` define 及其契约注释

### `templates/api-resources/Networking/_ServiceCIDRSpec.tpl`

- access：`write`
- operations：`add`
- writable-scopes：新文件中的 `networking.serviceCIDRSpec` define 及其契约注释

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`write`
- operations：`update`
- writable-scopes：`definitions.objectMeta` 契约注释中的 namespace 排除列表、namespace 字段注释与 `has $effectiveKind` 排除列表中的 `ServiceCIDR` 条目

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume`

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume`

### `templates/base/_collection.tpl`

- access：`read`
- operations：`consume`

### `templates/base/_env.tpl`

- access：`read`
- operations：`consume`

### `templates/base/_validate.tpl`

- access：`read`
- operations：`consume`

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume`

### `templates/base/_types.tpl`

- access：`read`
- operations：`consume`

## 验证设计

- 最小有效场景：`/tmp/sd-kube-chart/` 最小 application Chart 提供 `name` 与单个 IPv4 CIDR，确认字段顺序为 apiVersion、kind、metadata、spec，且不包含 `status` 与 `metadata.namespace`。
- 较完整有效场景：IPv4 与 IPv6 各一个、单元素内逗号分隔多项、重复项与 `08` 前缀输入，确认规范化、静默去重与输入顺序。
- 关键失败场景：`cidrs` 缺失或空数组、拆分后无有效片段、去重后 3 个 CIDR、同族 2 个 CIDR、非法 CIDR、非 string 元素，确认 `helm template` 失败。
- 真实依赖为仓库当前 `templates/base/` 与 `templates/api-resources/Definitions/_ObjectMeta.tpl`；fixture 仅证明调用方自身分支行为，不替代完整发布检查。
