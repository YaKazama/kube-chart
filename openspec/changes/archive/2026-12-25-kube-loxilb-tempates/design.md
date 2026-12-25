# kube-loxilb 模板支持设计

## 技术目标

- capability：`extensions.loxilb`
- artifact-type：`helm-library-templates`
- target：`templates/extensions/loxilb/`

## 设计决策

### Decision: 模板路径与命名

- requirements：`模板集与命名`
- choice：29 个模板按 `BGP`、`Pools`、`Egress`、`Ingress` 放置顶层与 Spec，统一在 `Definitions` 放置 15 个共享结构；define 使用 `loxilb.<资源>`、`loxilb.<资源>Spec` 与 `loxilb.definitions.<结构>`。
- rationale：遵循 extensions 目录规则与既有 Cilium 命名惯例。

### Decision: 顶层资源渲染

- requirements：`资源顶层渲染`
- choice：顶层模板固定输出 `apiVersion` 与 `kind`，`metadata` 委托 `definitions.objectMeta`，`spec` 委托对应 Spec 模板；可选 `spec` 为空时省略，必填 `spec` 缺失时中断，不输出 `status`。
- rationale：统一资源身份与元数据渲染，避免重复实现。

### Decision: 原生对象与通用类型

- requirements：`原生对象入参`、`通用字段边界`
- choice：全部模板只接受原生 map；字段经 `base.get`、`base.scalar.*` 与 `base.string.*` 归一化；必填字段传 `required=true`，可选字段空值省略，显式 `false`、`0` 输出，未知字段忽略。
- rationale：字段定义简洁，无需简写 string，且遵循统一类型与空值规则。

### Decision: BGPPeerService 字段

- requirements：`BGPPeerService`
- choice：Spec 按 schema 输出必填 `ipAddress`、`remoteAs`，可选 `remotePort`、`setMultiHop`；`remotePort` 用 integer 渲染，`setMultiHop` 用归一化 boolean 渲染。
- rationale：直接映射 CRD schema，无额外语义。

### Decision: BGPPolicyApplyService 字段

- requirements：`BGPPolicyApplyService`
- choice：Spec 输出可选 `ipAddress`、`policyType`、`policies`（string array）、`routeAction`；`policies` 逐项校验 string；无有效字段时 Spec 返回空片段。
- rationale：各字段均无 CRD 必填或枚举约束。

### Decision: BGPPolicyDefinedSetsService 字段

- requirements：`BGPPolicyDefinedSetsService`
- choice：Spec 在 `name` 为空且其他可选字段清洗后为空时返回空片段；存在有效 spec 字段时要求 `name` 必填，并输出可选 `definedType`、`List`（string array）与 `prefixList`；`prefixList` 逐项委托 `prefixListItem`，空项省略。
- rationale：遵循 CRD 可选 spec 与 name 必填的组合，保留 `List` 大写字段名。

### Decision: BGPPolicyDefinitionService 字段

- requirements：`BGPPolicyDefinitionService`
- choice：Spec 输出可选 `name` 与 `statements`；statement 链委托 Definitions；`conditions` 分别委托 `bgpConditions`、`matchNeighborSet`、`matchPrefixSet`；`actions` 委托 `statementActions` 与 `bgpActions`，保留 `matchSetOptions`/`matchSetOption` 差异。
- rationale：用分层 Definitions 承接嵌套结构，避免重复字段逻辑。

### Decision: Egress 字段

- requirements：`Egress`
- choice：Spec 输出可选 `addresses`（string array）、`vip`（string）与 `selector`（string map）；`selector` 校验值均为 string；无有效字段时省略 `spec`。
- rationale：按 CRD 结构渲染，不额外校验 IP 语义。

### Decision: JWTAuthProfile 字段

- requirements：`JWTAuthProfile`
- choice：Spec 输出必填 `issuer` 与全部可选字段；`issuer` 经正则常量校验；`leewaySec`/`refreshSec` 最小 0；两个枚举字段非空归一化；`metadata.name` 长度由 `base.name` 限 63。
- rationale：完整覆盖 CRD 约束与枚举，复用既有名称能力。

### Decision: LoxiURL 字段

- requirements：`LoxiURL`
- choice：Spec 输出必填 `loxiURL` 与可选 `type`、`zone`；`type` 非空时仅允许 `cidrpool`、`hostcidr` 并经 `base.string.enum` 归一化；顶层 `spec` 必填。
- rationale：按 CRD 必填、字段类型及示例有效值补充枚举校验。

### Decision: Definitions 与共享社区结构

- requirements：`Definitions 共享结构`
- choice：15 个 Definitions 只输出本层字段；`communitySet` 同时服务 `setCommunity`、`setExtCommunity` 与 `setLargeCommunity`，含 `options` 与 `setCommunityMethod`；嵌套空对象省略。
- rationale：用户已确认合并，消除三个同构结构重复。

### Decision: Metadata 作用域

- requirements：`Metadata 作用域`
- choice：在 `definitions.objectMeta` 的 namespace 排除列表追加 `BGPPeerService`、`BGPPolicyApplyService`、`BGPPolicyDefinedSetsService`、`BGPPolicyDefinitionService`、`JWTAuthProfile`、`LoxiURL`；`Egress` 不在排除列表。
- rationale：复用现有 ObjectMeta 能力，保持集群级资源不带 namespace。

### Decision: 正则常量

- requirements：`JWTAuthProfile`
- choice：在 `base.env` 新增 `LOXILB.JWT_AUTH_PROFILE.ISSUER: '^https?://'`，JWTAuthProfile Spec 通过 `base.env` 读取并执行 `mustRegexMatch`。
- rationale：遵循正则常量集中管理规则，避免业务模板内联表达式。

### Decision: 错误消息与解析保护

- requirements：`通用字段边界`、`资源顶层渲染`
- choice：子模板输出统一经 `fromYaml`/`fromYamlArray` 与 `base.isFromYamlError`/`base.isFromYamlArrayError` 保护；失败消息统一为 `[模板名] 字段路径: 原因`。
- rationale：遵循统一错误格式与 YAML 解析保护。

### Decision: 集合与嵌套对象处理

- requirements：`原生对象入参`、`通用字段边界`、`Definitions 共享结构`
- choice：对象数组元素必须为 map 并逐项委托 Definitions；string 数组逐项校验为 string；空项与空集合省略；未知字段忽略。
- rationale：满足类型稳定、空集合省略与原生对象要求。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：上下文 map、字段路径与选项 dict。
- output：字段 YAML 文本；必填路径缺失失败。
- ownership：`base.get` 负责来源优先级、别名与必填校验；业务模板负责字段类型与渲染。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list [key, value, 渲染模板, 允许值列表]`。
- output：单字段 YAML 片段；空值省略。
- ownership：`base.field` 负责字段渲染与枚举校验；业务模板负责取值和生效判断。

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：string 原始标量文本。
- output：解码后的 string 或空字符串。
- ownership：负责 YAML 标量解码；业务模板负责 trim 与字段校验。

### Dependency: `base.string.enum`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`list [value, 允许值列表]`。
- output：官方拼写值；不在列表时失败。
- ownership：负责大小写不敏感归一化；业务模板负责空值省略。

### Dependency: `base.scalar.int`

- availability：`existing`
- source：`templates/base/_scalar.tpl`
- operation：`consume`
- input：`base.get` 原始文本；可选 `list [raw, allowQuoted]`。
- output：整数文本或空字符串。
- ownership：负责整数标量解码与转换；业务模板负责范围与输出。

### Dependency: `base.int.range`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：`list [num, min]` 或 `list [num, min, max]`。
- output：满足范围的数值；越界失败。
- ownership：负责闭区间或下界校验。

### Dependency: `base.scalar.bool`

- availability：`existing`
- source：`templates/base/_scalar.tpl`
- operation：`consume`
- input：`base.get` 原始文本。
- output：`true`、`false` 或空字符串。
- ownership：负责布尔标量解码与归一化；业务模板负责 optional 省略。

### Dependency: `base.int`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：int、int64、整数值 float64 或整数文本。
- output：十进制整数文本；非法类型失败。
- ownership：作为 `base.field` 渲染模板负责最终类型门禁。

### Dependency: `base.bool`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：bool 或 `true`/`false` 字符串。
- output：小写 `true`/`false` 文本。
- ownership：作为 `base.field` 渲染模板负责最终类型门禁。

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：map 值。
- output：`toYamlPretty` 序列化文本；非 map 失败。
- ownership：负责 map 最终类型门禁与渲染。

### Dependency: `base.slice`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：slice 值。
- output：`toYamlPretty` 序列化文本；非 slice 失败。
- ownership：负责 slice 最终类型门禁与渲染。

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` 恢复结果。
- output：错误标记字符串。
- ownership：负责 YAML map 解析错误探测。

### Dependency: `base.isFromYamlArrayError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYamlArray` 恢复结果。
- output：错误标记字符串。
- ownership：负责 YAML array 解析错误探测。

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`update`
- input：空字符串。
- output：常量 Map，新增 `LOXILB.JWT_AUTH_PROFILE.ISSUER`。
- ownership：`base.env` 负责常量声明；JWTAuthProfile Spec 负责读取与匹配。

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`update`
- input：资源上下文 map，含 `_kind`、`_rkind` 与 metadata 字段。
- output：ObjectMeta YAML 字段片段；新增 loxilb 集群级 Kind 不输出 namespace。
- ownership：`definitions.objectMeta` 负责 metadata 渲染与 scope 排除；顶层资源模板负责设置 `_kind`、`_rkind` 并移除 `_pkind`。

### Dependency: `loxilb.bgpPeerService`

- availability：`unavailable`
- source：无
- operation：`add`
- input：可写 map 上下文，metadata 与 spec 字段位于上下文自身。
- output：单个 `bgppeer.loxilb.io/v1` `BGPPeerService` YAML 字符串。
- ownership：本模板负责固定身份、metadata 与 spec 编排。

### Dependency: `loxilb.bgpPeerServiceSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：BGPPeerService 上下文 map。
- output：BGPPeerServiceSpec YAML 字段片段。
- ownership：本模板负责 `ipAddress`、`remoteAs`、`remotePort`、`setMultiHop`。

### Dependency: `loxilb.bgpPolicyApplyService`

- availability：`unavailable`
- source：无
- operation：`add`
- input：可写 map 上下文，metadata 与 spec 字段位于上下文自身。
- output：单个 `bgppolicyapply.loxilb.io/v1` `BGPPolicyApplyService` YAML 字符串。
- ownership：本模板负责固定身份与可选 spec 编排。

### Dependency: `loxilb.bgpPolicyApplyServiceSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：BGPPolicyApplyService 上下文 map。
- output：BGPPolicyApplyServiceSpec YAML 字段片段。
- ownership：本模板负责 `ipAddress`、`policyType`、`policies`、`routeAction`。

### Dependency: `loxilb.bgpPolicyDefinedSetsService`

- availability：`unavailable`
- source：无
- operation：`add`
- input：可写 map 上下文，metadata 与 spec 字段位于上下文自身。
- output：单个 `bgppolicydefinedsets.loxilb.io/v1` `BGPPolicyDefinedSetsService` YAML 字符串。
- ownership：本模板负责固定身份与可选 spec 编排。

### Dependency: `loxilb.bgpPolicyDefinedSetsServiceSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：BGPPolicyDefinedSetsService 上下文 map。
- output：BGPPolicyDefinedSetsServiceSpec YAML 字段片段。
- ownership：本模板负责 `name`、`definedType`、`List`、`prefixList`。

### Dependency: `loxilb.bgpPolicyDefinitionService`

- availability：`unavailable`
- source：无
- operation：`add`
- input：可写 map 上下文，metadata 与 spec 字段位于上下文自身。
- output：单个 `bgppolicydefinition.loxilb.io/v1` `BGPPolicyDefinitionService` YAML 字符串。
- ownership：本模板负责固定身份与可选 spec 编排。

### Dependency: `loxilb.bgpPolicyDefinitionServiceSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：BGPPolicyDefinitionService 上下文 map。
- output：BGPPolicyDefinitionServiceSpec YAML 字段片段。
- ownership：本模板负责 `name`、`statements`。

### Dependency: `loxilb.loxiURL`

- availability：`unavailable`
- source：无
- operation：`add`
- input：可写 map 上下文，metadata 与 spec 字段位于上下文自身。
- output：单个 `loxiurl.loxilb.io/v1` `LoxiURL` YAML 字符串。
- ownership：本模板负责固定身份、metadata 与必填 spec 编排。

### Dependency: `loxilb.loxiURLSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：LoxiURL 上下文 map。
- output：LoxiURLSpec YAML 字段片段。
- ownership：本模板负责 `loxiURL`、`type`（含枚举校验）、`zone`。

### Dependency: `loxilb.egress`

- availability：`unavailable`
- source：无
- operation：`add`
- input：可写 map 上下文，metadata 与 spec 字段位于上下文自身。
- output：单个 `egress.loxilb.io/v1` `Egress` YAML 字符串。
- ownership：本模板负责固定身份与可选 spec 编排。

### Dependency: `loxilb.egressSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：Egress 上下文 map。
- output：EgressSpec YAML 字段片段。
- ownership：本模板负责 `addresses`、`vip`、`selector`。

### Dependency: `loxilb.jwtAuthProfile`

- availability：`unavailable`
- source：无
- operation：`add`
- input：可写 map 上下文，metadata 与 spec 字段位于上下文自身。
- output：单个 `jwtauthprofile.loxilb.io/v1` `JWTAuthProfile` YAML 字符串。
- ownership：本模板负责固定身份、metadata 与必填 spec 编排。

### Dependency: `loxilb.jwtAuthProfileSpec`

- availability：`unavailable`
- source：无
- operation：`add`
- input：JWTAuthProfile 上下文 map。
- output：JWTAuthProfileSpec YAML 字段片段。
- ownership：本模板负责 issuer、可选字段、枚举与整数边界。

### Dependency: `loxilb.definitions.prefixListItem`

- availability：`unavailable`
- source：无
- operation：`add`
- input：PrefixListItem map。
- output：`ipPrefix`、`masklengthRange` 字段片段。
- ownership：本模板负责前缀项字段。

### Dependency: `loxilb.definitions.statement`

- availability：`unavailable`
- source：无
- operation：`add`
- input：Statement map。
- output：`name`、`conditions`、`actions` 字段片段。
- ownership：本模板负责 Statement 层编排。

### Dependency: `loxilb.definitions.statementConditions`

- availability：`unavailable`
- source：无
- operation：`add`
- input：StatementConditions map。
- output：`bgpConditions`、`matchNeighborSet`、`matchPrefixSet` 字段片段。
- ownership：本模板负责 conditions 层编排。

### Dependency: `loxilb.definitions.bgpConditions`

- availability：`unavailable`
- source：无
- operation：`add`
- input：BGPConditions map。
- output：BGP 条件字段片段。
- ownership：本模板负责 bgpConditions 层字段。

### Dependency: `loxilb.definitions.asPathLength`

- availability：`unavailable`
- source：无
- operation：`add`
- input：ASPathLength map。
- output：`operator`、`value` 字段片段。
- ownership：本模板负责 AS Path 长度条件。

### Dependency: `loxilb.definitions.matchAsPathSet`

- availability：`unavailable`
- source：无
- operation：`add`
- input：MatchAsPathSet map。
- output：`asPathSet`、`matchSetOptions` 字段片段。
- ownership：本模板负责 AS Path 集合匹配。

### Dependency: `loxilb.definitions.matchCommunitySet`

- availability：`unavailable`
- source：无
- operation：`add`
- input：MatchCommunitySet map。
- output：`communitySet`、`matchSetOptions` 字段片段。
- ownership：本模板负责 Community 集合匹配。

### Dependency: `loxilb.definitions.matchExtCommunitySet`

- availability：`unavailable`
- source：无
- operation：`add`
- input：MatchExtCommunitySet map。
- output：`communitySet`、`matchSetOptions` 字段片段。
- ownership：本模板负责 ExtCommunity 集合匹配。

### Dependency: `loxilb.definitions.matchLargeCommunitySet`

- availability：`unavailable`
- source：无
- operation：`add`
- input：MatchLargeCommunitySet map。
- output：`communitySet`、`matchSetOptions` 字段片段。
- ownership：本模板负责 LargeCommunity 集合匹配。

### Dependency: `loxilb.definitions.matchNeighborSet`

- availability：`unavailable`
- source：无
- operation：`add`
- input：MatchNeighborSet map。
- output：`matchSetOption`、`neighborSet` 字段片段。
- ownership：本模板负责邻居集合匹配。

### Dependency: `loxilb.definitions.matchPrefixSet`

- availability：`unavailable`
- source：无
- operation：`add`
- input：MatchPrefixSet map。
- output：`matchSetOption`、`prefixSet` 字段片段。
- ownership：本模板负责前缀集合匹配。

### Dependency: `loxilb.definitions.statementActions`

- availability：`unavailable`
- source：无
- operation：`add`
- input：StatementActions map。
- output：`routeDisposition`、`bgpActions` 字段片段。
- ownership：本模板负责 actions 层编排。

### Dependency: `loxilb.definitions.bgpActions`

- availability：`unavailable`
- source：无
- operation：`add`
- input：BGPActions map。
- output：所有 BGP action 字段片段。
- ownership：本模板负责 bgpActions 层字段。

### Dependency: `loxilb.definitions.communitySet`

- availability：`unavailable`
- source：无
- operation：`add`
- input：含 `options`、`setCommunityMethod` 的 map。
- output：社区设置字段片段。
- ownership：本模板由三个社区设置字段共用。

### Dependency: `loxilb.definitions.setAsPathPrepend`

- availability：`unavailable`
- source：无
- operation：`add`
- input：SetAsPathPrepend map。
- output：`as`、`repeatN` 字段片段。
- ownership：本模板负责 AS Path Prepend。

## 代码边界

### `templates/base/_env.tpl`

- access：`write`
- operations：在 `base.env` 常量 Map 新增 `LOXILB.JWT_AUTH_PROFILE.ISSUER`。
- writable-scopes：`base.env` 的 `LOXILB` 段（仅 `JWT_AUTH_PROFILE.ISSUER`）。

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`write`
- operations：在 namespace 分支排除列表追加 6 个 loxilb 集群级 Kind。
- writable-scopes：namespace 字段的 `has $effectiveKind (list ...)` 排除列表。

### `templates/extensions/loxilb/BGP/_BGPPeerService.tpl`

- access：`write`
- operations：新建顶层模板 `loxilb.bgpPeerService`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/BGP/_BGPPeerServiceSpec.tpl`

- access：`write`
- operations：新建 Spec 模板 `loxilb.bgpPeerServiceSpec`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/BGP/_BGPPolicyApplyService.tpl`

- access：`write`
- operations：新建顶层模板 `loxilb.bgpPolicyApplyService`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/BGP/_BGPPolicyApplyServiceSpec.tpl`

- access：`write`
- operations：新建 Spec 模板 `loxilb.bgpPolicyApplyServiceSpec`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/BGP/_BGPPolicyDefinedSetsService.tpl`

- access：`write`
- operations：新建顶层模板 `loxilb.bgpPolicyDefinedSetsService`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/BGP/_BGPPolicyDefinedSetsServiceSpec.tpl`

- access：`write`
- operations：新建 Spec 模板 `loxilb.bgpPolicyDefinedSetsServiceSpec`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/BGP/_BGPPolicyDefinitionService.tpl`

- access：`write`
- operations：新建顶层模板 `loxilb.bgpPolicyDefinitionService`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/BGP/_BGPPolicyDefinitionServiceSpec.tpl`

- access：`write`
- operations：新建 Spec 模板 `loxilb.bgpPolicyDefinitionServiceSpec`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/Pools/_LoxiURL.tpl`

- access：`write`
- operations：新建顶层模板 `loxilb.loxiURL`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/Pools/_LoxiURLSpec.tpl`

- access：`write`
- operations：新建 Spec 模板 `loxilb.loxiURLSpec`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/Egress/_Egress.tpl`

- access：`write`
- operations：新建顶层模板 `loxilb.egress`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/Egress/_EgressSpec.tpl`

- access：`write`
- operations：新建 Spec 模板 `loxilb.egressSpec`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/Ingress/_JWTAuthProfile.tpl`

- access：`write`
- operations：新建顶层模板 `loxilb.jwtAuthProfile`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/Ingress/_JWTAuthProfileSpec.tpl`

- access：`write`
- operations：新建 Spec 模板 `loxilb.jwtAuthProfileSpec`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/Definitions/_PrefixListItem.tpl`

- access：`write`
- operations：新建 Definitions 模板 `loxilb.definitions.prefixListItem`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/Definitions/_Statement.tpl`

- access：`write`
- operations：新建 Definitions 模板 `loxilb.definitions.statement`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/Definitions/_StatementConditions.tpl`

- access：`write`
- operations：新建 Definitions 模板 `loxilb.definitions.statementConditions`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/Definitions/_BGPConditions.tpl`

- access：`write`
- operations：新建 Definitions 模板 `loxilb.definitions.bgpConditions`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/Definitions/_ASPathLength.tpl`

- access：`write`
- operations：新建 Definitions 模板 `loxilb.definitions.asPathLength`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/Definitions/_MatchAsPathSet.tpl`

- access：`write`
- operations：新建 Definitions 模板 `loxilb.definitions.matchAsPathSet`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/Definitions/_MatchCommunitySet.tpl`

- access：`write`
- operations：新建 Definitions 模板 `loxilb.definitions.matchCommunitySet`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/Definitions/_MatchExtCommunitySet.tpl`

- access：`write`
- operations：新建 Definitions 模板 `loxilb.definitions.matchExtCommunitySet`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/Definitions/_MatchLargeCommunitySet.tpl`

- access：`write`
- operations：新建 Definitions 模板 `loxilb.definitions.matchLargeCommunitySet`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/Definitions/_MatchNeighborSet.tpl`

- access：`write`
- operations：新建 Definitions 模板 `loxilb.definitions.matchNeighborSet`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/Definitions/_MatchPrefixSet.tpl`

- access：`write`
- operations：新建 Definitions 模板 `loxilb.definitions.matchPrefixSet`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/Definitions/_StatementActions.tpl`

- access：`write`
- operations：新建 Definitions 模板 `loxilb.definitions.statementActions`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/Definitions/_BGPActions.tpl`

- access：`write`
- operations：新建 Definitions 模板 `loxilb.definitions.bgpActions`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/Definitions/_CommunitySet.tpl`

- access：`write`
- operations：新建 Definitions 模板 `loxilb.definitions.communitySet`。
- writable-scopes：整文件（新建）。

### `templates/extensions/loxilb/Definitions/_SetAsPathPrepend.tpl`

- access：`write`
- operations：新建 Definitions 模板 `loxilb.definitions.setAsPathPrepend`。
- writable-scopes：整文件（新建）。

## 验证设计

- 最小有效场景：分别以 7 个资源的最小合法输入渲染，验证固定 `apiVersion`、`kind`、`metadata` 与 `spec`，且无 `status` 与文档分隔符。
- 较完整有效场景：覆盖全部字段、嵌套 Definitions、枚举大小写归一化、显式 `false`/`0`、空集合省略、未知字段忽略、三个社区设置字段共用 `communitySet`、`matchSetOptions` 与 `matchSetOption` 单复数差异。
- 关键失败场景：缺失必填、类型错误、非法枚举、负整数、非法 `issuer`、超过 63 字符的 `JWTAuthProfile` 名称、string 简写入参、非 map 数组元素；验证退出码非零且错误包含模板名与字段路径。
- Metadata 作用域场景：6 个集群级资源带 `namespace` 时输出不含 `metadata.namespace`；`Egress` 带 `namespace` 时输出包含该字段；同时确认现有 Cilium 集群级资源与命名空间级资源渲染不变。
- 真实依赖与 fixture 边界：验证加载真实 `templates/base/`、`templates/extensions/loxilb/` 与 `templates/api-resources/Definitions/_ObjectMeta.tpl`，不为目标模板或本次修改的依赖建立同名 fixture；在最小 application Chart 中作为 library Chart 依赖调用入口模板。
- 回归场景：使用现有 Cilium、MetalLB、Gateway API 模板的基准输入渲染，输出与变更前一致。
