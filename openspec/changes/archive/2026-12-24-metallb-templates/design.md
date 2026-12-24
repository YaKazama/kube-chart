# MetalLB 模板支持设计

## 技术目标

- capability：`metallb`
- artifact-type：Helm library Chart 模板（扩展项目）
- target：`templates/extensions/metallb/`

## 设计决策

### Decision: 目录归属与模板命名

- requirements：`MetalLB 资源通用渲染`
- choice：`Pools/` 放 IPAddressPool 与 Spec，`L2/` 放 L2Advertisement 与 Spec，`BGP/` 放其余 4 组资源与 Spec，共享结构放 `Definitions/`；模板名以 `metallb.` 开头。
- rationale：遵循 extensions 分层规则与本次目录约定，资源目录仅保留顶层与 `*Spec`。

### Decision: 资源头部与 metadata 委托

- requirements：`MetalLB 资源通用渲染`
- choice：顶层模板固定 `apiVersion`、`kind` 头部，并将 `_kind` 设为资源 kind 后委托 `definitions.objectMeta`；`spec` 仅在 CRD 中可省略且渲染结果为空时省略。
- rationale：复用 `definitions.objectMeta` 的名称校验与标签规则，避免重复实现。

### Decision: LabelSelector 复用

- requirements：`IPAddressPool 资源渲染`、`L2Advertisement 资源渲染`、`BGPAdvertisement 资源渲染`、`BGPPeer 资源渲染`
- choice：所有 `LabelSelector` 字段逐项委托 `definitions.labelSelector`，以 `fromYaml` 恢复并排除错误后聚合成 list，再经 `base.field` 以 `base.slice` 输出。
- rationale：Kubernetes 标准选择器语义与 MetalLB schema 一致，直接复用现有定义。

### Decision: 标量归一化与范围校验

- requirements：`IPAddressPool 资源渲染`、`BGPAdvertisement 资源渲染`、`BGPPeer 资源渲染`、`BFDProfile 资源渲染`、`PreferredNodeSelector 结构渲染`
- choice：boolean 经 `base.scalar.bool`；integer 经 `base.scalar.int` 后以 `base.signedInt` 归一，再用 `base.int.range` 校验闭区间；枚举经 `base.string.enum` 大小写不敏感归一。
- rationale：复用现有 `base.*` 能力，统一失败前缀与范围校验行为。

### Decision: Duration 与 connectTime 校验

- requirements：`BGPPeer 资源渲染`
- choice：`holdTime`/`keepaliveTime`/`connectTime` 经 `base.time` 归一；`connectTime` 再以新增常量 `METALLB.BGP.CONNECT_TIME` 校验为整数秒形式并计算总秒数落在 `1-65535`。
- rationale：`base.time` 只校验格式不做业务范围；connectTime 需整数秒与范围约束，正则常量须归 `base.env`。

### Decision: 互斥约束校验

- requirements：`BGPPeer 资源渲染`、`BGPAdvertisement 资源渲染`
- choice：在 Spec 模板内读取归一化后的字段值做互斥判断，冲突以 `[metallb.*]` 前缀中断；`serviceSelectors` 非空时仅允许默认聚合长度。
- rationale：CRD CEL 约束无法由 Helm 自动执行，须在渲染前显式失败。

### Decision: 可选集合与空 spec 省略

- requirements：`MetalLB 资源通用渲染`、`L2Advertisement 资源渲染`、`BGPAdvertisement 资源渲染`、`BFDProfile 资源渲染`、`Community 资源渲染`
- choice：可选集合缺失/空/`null` 省略；顶层资源 Spec 渲染结果为空时省略 `spec`。
- rationale：与 `base.get` 空值语义及 CRD `spec` 可选性一致。

### Decision: 文档参考更新

- requirements：`扩展项目文档参考`
- choice：在 `templates/extensions/README.md` 追加 MetalLB 小节，记录 API 参考链接。
- rationale：用户明确要求记录扩展项目 API 参考入口。

## 依赖契约

### 已有能力（existing + consume）

- `definitions.objectMeta`：`templates/api-resources/Definitions/_ObjectMeta.tpl`，消费 `metadata` 渲染；调用方传入 `_kind`。
- `definitions.labelSelector`：`templates/api-resources/Definitions/_LabelSelector.tpl`，消费 `LabelSelector` 渲染。
- `definitions.secretReference`：`templates/api-resources/Definitions/_SecretReference.tpl`，消费 `passwordSecret`；`name` 必填、`namespace` 可选。
- `base.get`、`base.field`、`base.map`、`base.slice`、`base.rawString`：见 `openspec/references/core-capabilities.md`，用于取值、渲染与集合输出。
- `base.string.normalize`、`base.string.enum`、`base.bool`、`base.scalar.bool`、`base.scalar.int`、`base.int`、`base.signedInt`：见核心能力契约与 `templates/base/` 现有实现，用于标量归一化与枚举校验。
- `base.int.range`：`templates/base/_validate.tpl`，消费范围校验（`list [number, min, max]`），仅接受数值类型。
- `base.time`：`templates/base/_k8s.tpl`，消费 Go duration 归一化。
- `base.isFromYamlError`、`base.isFromYamlArrayError`：`templates/base/_convert.tpl`，消费 YAML 解析错误保护。
- `base.env`：`templates/base/_env.tpl`，本变更新增常量键 `METALLB.BGP.CONNECT_TIME`（existing + update）。

### Dependency: `METALLB.BGP.CONNECT_TIME`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`update`
- input：无模板入参；常量值用于匹配 `connectTime` 的整数秒 duration 文本。
- output：正则字符串，捕获 `h`、`m`、`s` 三段数值。
- ownership：`base.env` 只提供常量；解析与范围计算归 `metallb.bgp.bgpPeerSpec`。

### Dependency: `metallb.pools.ipAddressPoolSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：IPAddressPoolSpec 字段上下文 map
- output：IPAddressPoolSpec YAML 字段片段；非法入参中断
- ownership：仅渲染 pool spec 字段并委托 `metallb.definitions.serviceAllocation`。

### Dependency: `metallb.l2.l2AdvertisementSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：L2AdvertisementSpec 字段上下文 map
- output：L2AdvertisementSpec YAML 字段片段；非法入参中断
- ownership：仅渲染 L2 spec 字段并委托 `metallb.definitions.preferredNodeSelector`。

### Dependency: `metallb.bgp.bgpAdvertisementSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：BGPAdvertisementSpec 字段上下文 map
- output：BGPAdvertisementSpec YAML 字段片段；非法入参中断
- ownership：渲染字段、范围与 `serviceSelectors` 互斥校验。

### Dependency: `metallb.bgp.bgpPeerSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：BGPPeerSpec 字段上下文 map
- output：BGPPeerSpec YAML 字段片段；非法入参中断
- ownership：渲染字段、二选一互斥、范围与 `connectTime` 校验。

### Dependency: `metallb.bgp.bfdProfileSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：BFDProfileSpec 字段上下文 map
- output：BFDProfileSpec YAML 字段片段；非法入参中断
- ownership：渲染字段并校验整数范围。

### Dependency: `metallb.bgp.communitySpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：CommunitySpec 字段上下文 map
- output：CommunitySpec YAML 字段片段；非法入参中断
- ownership：渲染 `communities` 并委托 `metallb.definitions.communityAlias`。

### Dependency: `metallb.definitions.serviceAllocation`

- availability：`unavailable`
- source：无
- operation：`add`
- input：ServiceAllocation 字段上下文 map
- output：ServiceAllocation YAML 字段片段；非法入参中断
- ownership：排除可选字段并委托 `definitions.labelSelector`。

### Dependency: `metallb.definitions.preferredNodeSelector`

- availability：`unavailable`
- source：无
- operation：`add`
- input：PreferredNodeSelector 项 map（`preference`、`weight`）
- output：PreferredNodeSelector YAML 字段片段；缺失或越界中断
- ownership：校验 `weight` 范围并委托 `definitions.labelSelector`。

### Dependency: `metallb.definitions.communityAlias`

- availability：`unavailable`
- source：无
- operation：`add`
- input：CommunityAlias 项 map（`name`、`value`）
- output：CommunityAlias YAML 字段片段；非法入参中断
- ownership：仅输出非空 `name`/`value`。

## 代码边界

### `templates/base/_env.tpl`

- access：`write`
- operations：`update` 新增 `METALLB.BGP.CONNECT_TIME` 常量
- writable-scopes：`base.env` 返回 Map 的 `METALLB.BGP.CONNECT_TIME` 键

### `templates/extensions/README.md`

- access：`write`
- operations：`update` 追加 MetalLB 小节
- writable-scopes：文档末尾新增 MetalLB 小节

### `templates/extensions/metallb/Pools/_IPAddressPool.tpl`

- access：`write`
- operations：`add` `metallb.pools.ipAddressPool`
- writable-scopes：整文件（新建）

### `templates/extensions/metallb/Pools/_IPAddressPoolSpec.tpl`

- access：`write`
- operations：`add` `metallb.pools.ipAddressPoolSpec`
- writable-scopes：整文件（新建）

### `templates/extensions/metallb/L2/_L2Advertisement.tpl`

- access：`write`
- operations：`add` `metallb.l2.l2Advertisement`
- writable-scopes：整文件（新建）

### `templates/extensions/metallb/L2/_L2AdvertisementSpec.tpl`

- access：`write`
- operations：`add` `metallb.l2.l2AdvertisementSpec`
- writable-scopes：整文件（新建）

### `templates/extensions/metallb/BGP/_BGPAdvertisement.tpl`

- access：`write`
- operations：`add` `metallb.bgp.bgpAdvertisement`
- writable-scopes：整文件（新建）

### `templates/extensions/metallb/BGP/_BGPAdvertisementSpec.tpl`

- access：`write`
- operations：`add` `metallb.bgp.bgpAdvertisementSpec`
- writable-scopes：整文件（新建）

### `templates/extensions/metallb/BGP/_BGPPeer.tpl`

- access：`write`
- operations：`add` `metallb.bgp.bgpPeer`
- writable-scopes：整文件（新建）

### `templates/extensions/metallb/BGP/_BGPPeerSpec.tpl`

- access：`write`
- operations：`add` `metallb.bgp.bgpPeerSpec`
- writable-scopes：整文件（新建）

### `templates/extensions/metallb/BGP/_BFDProfile.tpl`

- access：`write`
- operations：`add` `metallb.bgp.bfdProfile`
- writable-scopes：整文件（新建）

### `templates/extensions/metallb/BGP/_BFDProfileSpec.tpl`

- access：`write`
- operations：`add` `metallb.bgp.bfdProfileSpec`
- writable-scopes：整文件（新建）

### `templates/extensions/metallb/BGP/_Community.tpl`

- access：`write`
- operations：`add` `metallb.bgp.community`
- writable-scopes：整文件（新建）

### `templates/extensions/metallb/BGP/_CommunitySpec.tpl`

- access：`write`
- operations：`add` `metallb.bgp.communitySpec`
- writable-scopes：整文件（新建）

### `templates/extensions/metallb/Definitions/_ServiceAllocation.tpl`

- access：`write`
- operations：`add` `metallb.definitions.serviceAllocation`
- writable-scopes：整文件（新建）

### `templates/extensions/metallb/Definitions/_PreferredNodeSelector.tpl`

- access：`write`
- operations：`add` `metallb.definitions.preferredNodeSelector`
- writable-scopes：整文件（新建）

### `templates/extensions/metallb/Definitions/_CommunityAlias.tpl`

- access：`write`
- operations：`add` `metallb.definitions.communityAlias`
- writable-scopes：整文件（新建）

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`read`
- operations：`consume` `definitions.objectMeta`

### `templates/api-resources/Definitions/_LabelSelector.tpl`

- access：`read`
- operations：`consume` `definitions.labelSelector`

### `templates/api-resources/Definitions/_SecretReference.tpl`

- access：`read`
- operations：`consume` `definitions.secretReference`

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume` `base.get`

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume` `base.field`

### `templates/base/_types.tpl`

- access：`read`
- operations：`consume` `base.map`、`base.slice`、`base.int`、`base.signedInt`、`base.bool`

### `templates/base/_validate.tpl`

- access：`read`
- operations：`consume` `base.int.range`

### `templates/base/_scalar.tpl`

- access：`read`
- operations：`consume` `base.scalar.bool`、`base.scalar.int`

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume` `base.string.normalize`、`base.string.enum`、`base.rawString`、`base.isFromYamlError`、`base.isFromYamlArrayError`

### `templates/base/_k8s.tpl`

- access：`read`
- operations：`consume` `base.time`

## 验证设计

- 最小有效场景：在最小 application Chart 中分别渲染 6 个资源的最小合法输入，预期成功且 `apiVersion`/`kind`/`metadata`/`spec` 正确。
- 范围与枚举场景：覆盖 IPAddressPool `addresses` 必填、L2 `weight` 1-100、BGPAdvertisement `aggregationLength`/`asPathPrepend`、BGPPeer ASN/端口/`connectTime`/`dynamicASN`、BFDProfile 各整数范围，预期越界中断、合法通过。
- 互斥与失败边界：BGPPeer 两组二选一与 BGPAdvertisement `serviceSelectors` 冲突场景，预期以 `[metallb.*]` 前缀中断。
- 文档事实：检查 `templates/extensions/README.md` 存在 MetalLB 链接。
- 真实依赖：所有验证加载当前正式模板与 `base`、`api-resources/Definitions` 真实实现，不使用同名 fixture 替代；证据保存在 `/tmp/sd-kube-chart/metallb-templates/evidence/`。
