# networking.networkPolicy 设计

## 技术目标

- capability：`networking.networkPolicy`
- artifact-type：library Chart 命名模板集合（1 个顶层资源 + 1 个 spec + 5 个 Definitions 结构 + 2 个 base 能力扩展）
- target：`networking.networkPolicy`（`templates/api-resources/Networking/_NetworkPolicy.tpl`）

## 设计决策

### Decision: 顶层资源身份与透传

- requirements：`顶层 NetworkPolicy 资源`
- choice：`networking.networkPolicy` 先 `set . "_rkind" "NetworkPolicy"`、`set . "_kind" "NetworkPolicy"`、`unset . "_pkind"`，再固定输出 `apiVersion`、`kind`，然后以当前上下文委托 `definitions.objectMeta` 与 `networking.networkPolicySpec`；两者分别 `fromYaml` 后检查解析错误，`metadata` 再校验必填空输出，`spec` 仅在非空时交给 `base.field`。
- rationale：与 `networking.ingress`、`networking.ipAddress` 的既有身份写入与透传模式一致；`NetworkPolicy` 为 namespaced 资源，`definitions.objectMeta` 按 `_kind` 自动输出 `namespace`。

### Decision: spec 字段顺序与空值省略

- requirements：`NetworkPolicySpec 字段与顺序`、`policyTypes`、`规则与端口的字段顺序`
- choice：按 `egress`、`ingress`、`podSelector`、`policyTypes` 顺序逐字段完成「取值 → 归一化 → 渲染」；`egress`、`ingress`、`policyTypes` 解析后为空列表时省略，`podSelector` 解析后为空 map 时同样省略。
- rationale：源码顺序即输出顺序是项目既定排版契约；`toYamlPretty` 对 map 键按字典序输出，只有逐字段 `base.field` 才能保证官方字段顺序。

### Decision: selector 委托与空 map 处理

- requirements：`podSelector 与 namespaceSelector`
- choice：用 `base.get`（默认别名）读取原始 YAML 字符串后直接 `fromYaml` 恢复为 map，解析错误或非 map 时 `fail`。`networkPolicySpec` 对空 map 省略字段；`networkPolicyPeer` 对空 map 以 `base.field ... "base.map"` 渲染 `{}`。非空 map 委托 `definitions.labelSelector`，其输出再 `fromYaml`、检查错误与空值后以 `base.map` 渲染。`namespaceSelector` 缺失时省略。
- rationale：`definitions.labelSelector` 强制 `matchLabels` 必填，空 map 会中断；该语义由既有能力规格锁定且本 change 非目标，故只能在本层短路。`fromYaml` 把缺失、`null` 与空 map 统一恢复为空 map，`NetworkPolicySpec` 省略空值与 API 默认空选择器等价；peer 的空 map selector 必须保留 `{}` 语义。

### Decision: 数组元素形态判别

- requirements：`规则数组的输入形态判别`、`抽象行语法`、`抽象端口`
- choice：`networking.networkPolicySpec` 拥有 `egress` / `ingress` 的归一化边界。逐元素用 `kindOf` 判别：`string` 走抽象行解析，`map` 直接作为原生命名，其他类型 `fail`。抽象行先用 `splitList "->"` 按字面箭头拆分并对两段各自 `trim`，拆分结果必须恰好 2 段，否则 `fail`。原生 map 元素若既无 `ports` 也无 `to` / `from`，在规则模板中 `fail`。
- rationale：只有拥有归一化边界的模板才解析自身字符串简写（正则契约）。`kindOf` 判断的是未经 YAML 恢复的原始数组元素，符合允许使用 `kindIs` 的例外。原生空规则对象在 K8s 中表示「允许全部」，静默丢弃会反转为「拒绝全部」，因此必须显式失败。

### Decision: 抽象行到原生结构的归一化

- requirements：`抽象行语法`
- choice：左侧按 `SPLIT.SPACE_COMMA` 清洗后，首项为 `cidr`、其余为 `except`；右侧同样清洗后逐项按端口正则解析。归一化结果为与原生输入同形的 map（`to` / `from` 与 `ports`），再交给与原生 map 相同的规则模板渲染。
- rationale：两种输入形态共用一条渲染与校验路径，避免端口、peer 校验重复实现；`SPLIT.SPACE_COMMA` 已含逗号与空白，满足「逗号或空格」。

### Decision: 两条抽象规则边界

- requirements：`抽象行语法`
- choice：抽象行两侧皆空（拆分后两段清洗结果均为空）时直接丢弃该元素，不参与后续去重与渲染；若全部元素被丢弃或数组本身为空，则不输出 `egress` / `ingress`。
- rationale：抽象行是简写，省略等价于「无约束」而非「允许全部」；原生空规则对象会 `fail`，两条路径的失败语义差异由 draft 明确锁定。

### Decision: 原生空对象拒绝

- requirements：`原生规则空值`、`规则数组的输入形态判别`
- choice：`definitions.networkPolicyPeer`、`definitions.networkPolicyEgressRule` / `definitions.networkPolicyIngressRule`、`definitions.networkPolicyPort` 在字段全部缺失时 `fail`，不渲染 `{}`、不静默丢弃。
- rationale：三种空对象在 K8s 中都表示「不约束」，与 draft 锁定的「空值省略」取向相反；静默丢弃会把「允许全部」反转为「拒绝全部」。放在各自结构模板内实现，可被原生与抽象两条路径共用。

### Decision: 端口归一化

- requirements：`抽象端口`、`原生端口规则`、`规则与端口的字段顺序`
- choice：抽象端口用常量正则 `K8S.NETWORK_POLICY.PORT` 一次性捕获 `port`、`endPort`、`protocol` 三个槽位，捕获到的数字槽位经 `int` 转为整数后放入 `dict "port" ... "endPort" ... "protocol" ...`，再与原生 map 一样委托 `definitions.networkPolicyPort`。`definitions.networkPolicyPort` 用 `base.scalar` 解码 `port`，`kind` 为 `int`/`float64` 或解码值匹配 `TYPES.POSITIVE_INT` 时按数字端口走 `base.port`，其余按命名端口走 `K8S.IANA_SVC_NAME` 与 15 字符上限；`endPort >= port`、`endPort` 与 `port` 共存性的校验只在此模板实现一次。
- rationale：抽象正则已保证端口段是纯数字，把它转成整数后与原生数字端口共用同一分支；原生 `port: "80"` 的 `base.scalar` 结果为 `kind: string`，再由 `TYPES.POSITIVE_INT` 识别并归一化为整数，符合 draft 已确认的「纯数字字符串归一化为 int」。`base.scalar` 实测对 `80` 返回 `kind: float64`、对 `"80"` 返回 `kind: string`、对 `"http"` 返回 `kind: string`。

### Decision: 协议归一化

- requirements：`抽象端口`、`原生端口规则`
- choice：`definitions.networkPolicyPort` 用 `base.string.enum` 把 `protocol` 大小写不敏感归一为 `SCTP` / `TCP` / `UDP`，归一化结果以 `quote` 渲染；未输入 `protocol` 时不输出该键。
- rationale：与 `definitions.containerPort` 的枚举处理一致；省略 `protocol` 时交给 API 默认 `TCP`，符合 draft 已确认的「省略」。

### Decision: CIDR 能力拆分

- requirements：`CIDR 校验`、`IPBlock`、`规则与端口的字段顺序`
- choice：新增 `base.net.cidr`（入参 CIDR 字符串，按最后一个 `/` 拆分地址与前缀，地址复用既有 `NET.IPV4` / `NET.IPV6`，前缀以 `TYPES.POSITIVE_INT` 加数值上限校验，拒绝 `%zone`，返回 `addr/prefix`）与 `base.net.cidr.contains`（入参 `list [cidr, value]`，仅 IPv4，返回 `"true"` / `"false"`）。
- rationale：`NET.IPV6` 常量长达 774 字符，为其另建 CIDR 版本等于正则拷贝，违反正则契约；按斜杠拆分后复用既有地址常量，零新增正则、零拷贝，`%zone` 也能显式拒绝。IPv4 归属校验用 `printf "%032b"` + `substr` 比较网络前缀，实测 `4294967295` 精度正确。
- bounds：`base.net.cidr.contains` 只接受 IPv4 CIDR；跨地址族在 `definitions.ipBlock` 中直接 `fail`，因为跨族 `except` 不可能落在 `cidr` 内。

### Decision: except 归属校验

- requirements：`CIDR 校验`
- choice：`definitions.ipBlock` 先对 `cidr` 与每个 `except` 调用 `base.net.cidr`；随后仅当 `cidr` 与 `except` 都不含 `:` 时调用 `base.net.cidr.contains`，返回 `"false"` 即 `fail`；`cidr` 为 IPv6 时跳过归属校验；两者地址族不同时 `fail`。
- rationale：spec 明确 IPv6 归属不校验、IPv4 精确校验；地址族判别用 `contains ":"` 即可，无需引入新常量。
- except 拆分的归属：`except` 原始数组先按 `SPLIT.SPACE_COMMA` 清洗，允许单个元素内写多个 CIDR；拆分后逐项调用 `base.net.cidr` 与归属校验。

### Decision: peer 互斥与空值

- requirements：`NetworkPolicyPeer`、`规则数组的输入形态判别`、`规则与端口的字段顺序`
- choice：`definitions.networkPolicyPeer` 用 `base.get` 分别读取 `ipBlock`、`namespaceSelector`、`podSelector` 的原始字符串；三者皆空时 `fail`；`ipBlock` 与任一 selector 同时非空时 `fail`；按 `ipBlock`、`namespaceSelector`、`podSelector` 顺序渲染。
- rationale：以「原始取值是否为空」判定存在性，可自动兼容 `base.get` 的别名机制，避免手写 `hasKey` 与别名分支。

### Decision: 数组清洗

- requirements：`数组字段清洗`、`规则与端口的字段顺序`
- choice：`egress`、`ingress` 规则用 `mustUniq` 去重（以归一化后的 map 全等比较，实测结构相同的嵌套 map 可正确判等）；`to`、`from`、`ports`、`except`、`policyTypes` 先去空字符串再 `mustUniq`；`policyTypes` 逐项归一化为 `Ingress` / `Egress` 后按固定顺序重建。
- rationale：全部使用 Helm/Sprig 内置函数，不引入自定义比较。

### Decision: 常量归属

- requirements：`抽象端口`
- choice：在 `templates/base/_env.tpl` 的 `K8S.NETWORK_POLICY` 下新增唯一常量 `PORT`，值为 `^(\d+)(?:-(\d+))?(?:/([^/]+))?$`；其余改用既有 `SPLIT.SPACE_COMMA`、`TYPES.POSITIVE_INT`、`K8S.IANA_SVC_NAME`、`K8S.IANA_SVC_NAME_LETTER`。
- rationale：正则契约要求解析用正则集中在 `base.env`；该键为纯新增，不修改任何既有键。抽象行的 `->` 是固定字面量，用 `splitList` 而非正则拆分，因此不产生第二个业务正则常量。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list [上下文, 点分路径, (dict 选项)]`；仅使用默认别名与默认合并模式，`podSelector` 使用默认可选模式。
- output：YAML 字符串；全部缺失时为空输出，空 map 输出 `"{}"`。
- ownership：`base.get` 负责多源取值、别名与必填；本层负责空 map 在 spec 与 peer 中的不同渲染语义。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list [key, value, (渲染模板), (允许值列表)]`；使用 `base.map`、`base.slice`、`base.int`、`base.string` 与 `quote`。
- output：单个 YAML 键值片段；渲染结果为空时不输出。
- ownership：`base.field` 只做渲染与枚举终检；字段生效条件由本层判断。

### Dependency: `base.slice.cleanup`

- availability：`existing`
- source：`templates/base/_collection.tpl`
- operation：`consume`
- input：`list [数据, 拆分正则]`，拆分正则使用 `SPLIT.SPACE_COMMA`。
- output：去重去空后的 YAML 列表。
- ownership：本层只传入字符串或数组，不含自定义处理模板。

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：YAML 标量原文。
- output：解码后的 string；空输入为空字符串。
- ownership：本层负责先判断来源类型，只对 string 分支调用。

### Dependency: `base.string.enum`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`list [待归一化值, 允许值列表]`。
- output：允许值列表中的官方拼写；未命中时中断。
- ownership：本层提供 `protocol` 的允许值列表；`policyTypes` 由 `networking.networkPolicySpec` 自行归一化以携带本层字段前缀。

### Dependency: `base.scalar`

- availability：`existing`
- source：`templates/base/_scalar.tpl`
- operation：`consume`
- input：`base.get` 返回的原始标量文本。
- output：含 `kind` 与 `value` 的 map；空输入返回 `kind: invalid`。
- ownership：本层依据 `kind` 区分命名端口与数字端口，再分别校验。

### Dependency: `base.port`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：数值或纯数字字符串。
- output：`1-65535` 内的 int 文本。
- ownership：范围校验完全由 `base.port` 承担。

### Dependency: `base.net.cidr`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`add`
- input：单个 CIDR 字符串，形如 `<address>/<prefix>`；允许首尾空白。
- output：去除空白后的 `<address>/<prefix>` 字符串；缺少斜杠、多斜杠、地址非法、含 `%zone`、前缀非数字或超上限时中断。
- ownership：本模板只做形态与范围校验，不做网络地址归零、不做归属比较。

### Dependency: `base.net.cidr.contains`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`add`
- input：`list [cidr, value]`，两者都必须是 IPv4 CIDR。
- output：`"true"` 或 `"false"`；入参非 IPv4 CIDR 时中断。
- ownership：只回答「value 是否为 cidr 的子集」，即 `value` 前缀长度不小于 `cidr` 前缀长度、且两者前 `cidr` 前缀位相同；网络位比较用 `printf "%032b"` 与 `substr`。跨地址族判定由调用方负责。

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`update`
- input：任意占位值。
- output：常量 Map。
- ownership：本 change 只在 `K8S` 下新增 `NETWORK_POLICY.PORT` 一个键，不修改任何既有键。

### Dependency: `base.isFromYamlError` / `base.isFromYamlArrayError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` / `fromYamlArray` 的返回值。
- output：`"true"` / `"false"`。
- ownership：本层在所有子模板输出恢复后调用。

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`consume`
- input：含 `name`、`namespace`、`labels` 等的资源上下文。
- output：`metadata` 字段片段。
- ownership：`objectMeta` 负责名称与标签；本层只校验输出非空并含 `name`。

### Dependency: `definitions.ipBlock`

- availability：`existing`
- source：`templates/api-resources/Definitions/_IPBlock.tpl`
- operation：`add`
- input：含 `cidr`（必填）与 `except`（可选 string array）的 map。
- output：按 `cidr`、`except` 顺序输出的 `IPBlock` 字段片段；`cidr` 缺失、CIDR 非法或 `except` 越界时中断。
- ownership：本模板负责字段读取、数组清洗与归属校验；CIDR 形态由 `base.net.cidr` 承担。

### Dependency: `definitions.networkPolicyPort`

- availability：`existing`
- source：`templates/api-resources/Definitions/_NetworkPolicyPort.tpl`
- operation：`add`
- input：含 `endPort`、`port`、`protocol` 的 map；三字段均可缺失，但不可全缺。
- output：按 `endPort`、`port`、`protocol` 顺序输出的 `NetworkPolicyPort` 字段片段；端口越界、`endPort < port`、`endPort` 独立存在、命名端口带 `endPort`、协议非法或三字段全缺时中断。
- ownership：本模板是端口校验的唯一入口，抽象与原生两条路径共用。

### Dependency: `definitions.networkPolicyPeer`

- availability：`existing`
- source：`templates/api-resources/Definitions/_NetworkPolicyPeer.tpl`
- operation：`add`
- input：含 `ipBlock`、`namespaceSelector`、`podSelector` 的 map。
- output：按 `ipBlock`、`namespaceSelector`、`podSelector` 顺序输出的 `NetworkPolicyPeer` 字段片段；三者全缺或 `ipBlock` 与 selector 并存时中断。
- ownership：本模板负责互斥与 selector 空 map 短路；`ipBlock` 与 `labelSelector` 结构由被委托模板收口。

### Dependency: `definitions.networkPolicyEgressRule` / `definitions.networkPolicyIngressRule`

- availability：`existing`
- source：`templates/api-resources/Definitions/_NetworkPolicyEgressRule.tpl`、`templates/api-resources/Definitions/_NetworkPolicyIngressRule.tpl`
- operation：`add`
- input：含 `ports`、`to`（egress）或 `from`、`ports`（ingress）的 map。
- output：按官方顺序输出的规则字段片段；`ports`、`to`、`from` 为空列表时省略对应键；规则对象既无 `ports` 也无 `to` / `from` 时中断。
- ownership：本模板负责数组恢复、元素委托与去重去空；`to` / `from` 在空列表时不输出。

### Dependency: `networking.networkPolicySpec`

- availability：`existing`
- source：`templates/api-resources/Networking/_NetworkPolicySpec.tpl`
- operation：`add`
- input：`NetworkPolicy` 上下文，含 `egress`、`ingress`、`podSelector`、`policyTypes`。
- output：按 `egress`、`ingress`、`podSelector`、`policyTypes` 顺序输出的 `NetworkPolicySpec` 字段片段；四字段皆空时为空字符串。
- ownership：本模板负责抽象行与端口归一化、`policyTypes` 归一化以及规则级去重；字段结构由 `definitions.*` 收口。

### Dependency: `definitions.labelSelector`

- availability：`existing`
- source：`templates/api-resources/Definitions/_LabelSelector.tpl`
- operation：`consume`
- input：含 `matchLabels`、`matchExpressions` 的 map。
- output：`matchExpressions`、`matchLabels` 字段片段。
- ownership：结构校验与枚举由 `labelSelector` 承担；本层只负责空 map 短路。

## 代码边界

### `templates/base/_env.tpl`

- access：`write`
- operations：在 `K8S` 下新增 `NETWORK_POLICY` 区块与 `PORT` 常量。

### `templates/base/_validate.tpl`

- access：`write`
- operations：新增 `base.net.cidr` 与 `base.net.cidr.contains` 两个命名模板。
- writable-scopes：`base.net.cidr`、`base.net.cidr.contains` 的 `define` 块及其契约注释。

### `templates/api-resources/Definitions/_IPBlock.tpl`

- access：`write`
- operations：新建 `definitions.ipBlock`。

### `templates/api-resources/Definitions/_NetworkPolicyPeer.tpl`

- access：`write`
- operations：新建 `definitions.networkPolicyPeer`。

### `templates/api-resources/Definitions/_NetworkPolicyPort.tpl`

- access：`write`
- operations：新建 `definitions.networkPolicyPort`。

### `templates/api-resources/Definitions/_NetworkPolicyEgressRule.tpl`

- access：`write`
- operations：新建 `definitions.networkPolicyEgressRule`。

### `templates/api-resources/Definitions/_NetworkPolicyIngressRule.tpl`

- access：`write`
- operations：新建 `definitions.networkPolicyIngressRule`。

### `templates/api-resources/Networking/_NetworkPolicySpec.tpl`

- access：`write`
- operations：新建 `networking.networkPolicySpec`，包含抽象行与端口归一化。

### `templates/api-resources/Networking/_NetworkPolicy.tpl`

- access：`write`
- operations：新建 `networking.networkPolicy`。

### `templates/api-resources/Networking/_Ingress.tpl`、`templates/api-resources/Definitions/_LabelSelector.tpl`、`templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`read`
- operations：只读取既有身份写入、透传与 selector 处理模式。

## 验证设计

- 最小有效输入：`name` + `podSelector: {}`，只输出 `apiVersion`、`kind`、`metadata`，不输出 `spec`。
- 较完整有效输入：原生 map 的 `ingress` 与 `egress`（含 `ports` 范围、命名端口、`ipBlock.except`、`namespaceSelector` 与 `podSelector` 组合）与抽象行混合，验证字段顺序、协议归一化、`policyTypes` 固定顺序与规则级去重。
- 关键失败场景：`podSelector` 非 map；`policyTypes` 含非法值；抽象行缺 `->`；抽象端口越界、范围倒置、非法协议；裸 IP CIDR；IPv4 `except` 越界；`ipBlock` 与 selector 并存；原生空规则对象；原生空端口对象；原生空 peer。
- 真实依赖：验证 Chart 以 `file://` 依赖加载本 Chart，`base.env`、`base.net.cidr` 与全部 `definitions.*` 使用真实实现，不使用同名 fixture。
- fixture 边界：验证 Chart 只放调用方模板与 `values`，不复制被验证模板源码。
