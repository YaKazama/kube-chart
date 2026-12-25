---
updated_at: "2026-12-25T04:35:50Z"
---

# kube-loxilb 模板支持规格

## Purpose

为父 Chart 提供 kube-loxilb 7 个 CRD 资源的 Helm library 命名模板，按资源 schema 渲染 `apiVersion`、`kind`、`metadata` 与 `spec`，并在非法输入时明确中断渲染。

## ADDED Requirements

### Requirement: 模板集与命名

系统 MUST 在 `templates/extensions/loxilb/` 下提供 29 个命名模板：7 个顶层模板、7 个 Spec 模板与 15 个 Definitions 模板。

顶层与 Spec 模板路径及 define 名称：

- `BGP/_BGPPeerService.tpl` → `loxilb.bgpPeerService`；`BGP/_BGPPeerServiceSpec.tpl` → `loxilb.bgpPeerServiceSpec`
- `BGP/_BGPPolicyApplyService.tpl` → `loxilb.bgpPolicyApplyService`；`BGP/_BGPPolicyApplyServiceSpec.tpl` → `loxilb.bgpPolicyApplyServiceSpec`
- `BGP/_BGPPolicyDefinedSetsService.tpl` → `loxilb.bgpPolicyDefinedSetsService`；`BGP/_BGPPolicyDefinedSetsServiceSpec.tpl` → `loxilb.bgpPolicyDefinedSetsServiceSpec`
- `BGP/_BGPPolicyDefinitionService.tpl` → `loxilb.bgpPolicyDefinitionService`；`BGP/_BGPPolicyDefinitionServiceSpec.tpl` → `loxilb.bgpPolicyDefinitionServiceSpec`
- `Pools/_LoxiURL.tpl` → `loxilb.loxiURL`；`Pools/_LoxiURLSpec.tpl` → `loxilb.loxiURLSpec`
- `Egress/_Egress.tpl` → `loxilb.egress`；`Egress/_EgressSpec.tpl` → `loxilb.egressSpec`
- `Ingress/_JWTAuthProfile.tpl` → `loxilb.jwtAuthProfile`；`Ingress/_JWTAuthProfileSpec.tpl` → `loxilb.jwtAuthProfileSpec`

Definitions 模板路径及 define 名称（`Definitions/` 下）：

- `_PrefixListItem.tpl` → `loxilb.definitions.prefixListItem`
- `_Statement.tpl` → `loxilb.definitions.statement`
- `_StatementConditions.tpl` → `loxilb.definitions.statementConditions`
- `_BGPConditions.tpl` → `loxilb.definitions.bgpConditions`
- `_ASPathLength.tpl` → `loxilb.definitions.asPathLength`
- `_MatchAsPathSet.tpl` → `loxilb.definitions.matchAsPathSet`
- `_MatchCommunitySet.tpl` → `loxilb.definitions.matchCommunitySet`
- `_MatchExtCommunitySet.tpl` → `loxilb.definitions.matchExtCommunitySet`
- `_MatchLargeCommunitySet.tpl` → `loxilb.definitions.matchLargeCommunitySet`
- `_MatchNeighborSet.tpl` → `loxilb.definitions.matchNeighborSet`
- `_MatchPrefixSet.tpl` → `loxilb.definitions.matchPrefixSet`
- `_StatementActions.tpl` → `loxilb.definitions.statementActions`
- `_BGPActions.tpl` → `loxilb.definitions.bgpActions`
- `_CommunitySet.tpl` → `loxilb.definitions.communitySet`
- `_SetAsPathPrepend.tpl` → `loxilb.definitions.setAsPathPrepend`

#### Scenario: 获取资源与结构模板

- **WHEN** 父 Chart 或同域模板按上述名称 include 对应模板
- **THEN** 系统按对应资源的顶层、Spec 或 Definitions 契约渲染

### Requirement: 资源顶层渲染

系统 MUST 为每个资源固定渲染其 CRD `apiVersion` 与 `kind`，委托 `definitions.objectMeta` 渲染 `metadata`，委托对应 Spec 模板渲染 `spec`；不得输出 `status`、文档分隔符或其他资源。

#### Scenario: 合法资源渲染

- **WHEN** 调用任一顶层模板且入参满足其资源要求
- **THEN** 输出单个 YAML 资源，包含固定 `apiVersion`、`kind`、`metadata` 与按需输出的 `spec`，不包含 `status` 与 `---`

#### Scenario: 可选 spec 为空

- **WHEN** 调用 `spec` 可选的资源顶层模板且 Spec 模板无有效字段
- **THEN** 输出省略 `spec` 字段

#### Scenario: 必填 spec 缺失

- **WHEN** 调用 `spec` 必填的资源顶层模板且 `spec` 缺失、为 `null` 或为空对象
- **THEN** 渲染中断并报告 `spec` 必填缺失

### Requirement: 原生对象入参

系统 MUST 仅接受原生 map 对象入参；顶层模板、Spec 模板与 Definitions 模板均不提供简写 string 入参。

#### Scenario: 原生对象

- **WHEN** 以字段名与 CRD schema 一致的 map 调用模板
- **THEN** 按字段规则渲染对应 YAML 片段

#### Scenario: string 简写

- **WHEN** 以 string 调用 Definitions 模板或嵌套对象字段
- **THEN** 渲染中断并报告类型非法

#### Scenario: 数组元素类型

- **WHEN** 对象数组元素不是 map，或 string 数组元素不是 string
- **THEN** 渲染中断并报告元素类型非法

### Requirement: 通用字段边界

系统 MUST 对字段执行以下通用边界：必填字段缺失、`null`、空字符串或仅空白字符串时中断；可选字段缺失、`null` 或空时省略且不注入默认值，显式 `false` 与 `0` 仍输出；string 字段按 YAML 标量语义解码并 trim；integer 字段接受整数或无符号整数字符串，拒绝小数与其他类型；boolean 字段接受原生 bool 或任意大小写 `true`/`false` 字符串并归一化为小写；枚举字段按大小写不敏感归一化为官方拼写，非空非法值中断；集合字段缺失、`null` 或清洗后为空时省略；未知字段忽略；失败消息包含模板名与字段路径。

#### Scenario: 可选字段缺失与显式零值

- **WHEN** 可选字段未设置，或显式传入 `false`、`0`、空字符串
- **THEN** 未设置与空字符串字段省略，显式 `false`、`0` 正常输出

#### Scenario: 类型非法

- **WHEN** integer 字段传入小数或非整数字符串、boolean 字段传入非法字符串、string 字段传入非标量类型
- **THEN** 渲染中断并报告字段路径与错误原因

#### Scenario: 枚举归一化与非法值

- **WHEN** 枚举字段传入大小写不同的合法值或不在允许集合的值
- **THEN** 合法值归一化为官方拼写输出，非法值中断并报告允许范围

#### Scenario: 空集合

- **WHEN** 可选数组或 map 字段缺失、为 `null` 或为空
- **THEN** 省略该字段

#### Scenario: 未知字段

- **WHEN** 入参包含 CRD schema 未声明的字段
- **THEN** 模板忽略该字段且不输出

### Requirement: BGPPeerService

系统 MUST 渲染 `bgppeer.loxilb.io/v1` 的 `BGPPeerService`。`spec` 必填；`spec.ipAddress` 为必填 string，`spec.remoteAs` 为必填 integer；`spec.remotePort` 为可选 integer，`spec.setMultiHop` 为可选 boolean。

#### Scenario: 最小合法输入

- **WHEN** `spec` 仅包含 `ipAddress` 与 `remoteAs`
- **THEN** 输出对应 `BGPPeerService`，`spec` 仅含两个必填字段

#### Scenario: 完整字段输出

- **WHEN** 同时设置 `remotePort` 与 `setMultiHop`
- **THEN** `spec` 按需输出 integer 的 `remotePort` 与归一化后的 boolean `setMultiHop`

#### Scenario: 必填字段缺失

- **WHEN** 缺失 `ipAddress` 或 `remoteAs`
- **THEN** 渲染中断并报告对应字段必填缺失

### Requirement: BGPPolicyApplyService

系统 MUST 渲染 `bgppolicyapply.loxilb.io/v1` 的 `BGPPolicyApplyService`。`spec` 与全部字段可选：`ipAddress`、`policyType`、`routeAction` 为 string，`policies` 为 string array。

#### Scenario: 可选字段输出

- **WHEN** 设置上述任一字段
- **THEN** 按字段类型输出到 `spec`，`policies` 保持输入顺序

#### Scenario: 空 spec

- **WHEN** 未设置任何字段或 `spec` 为空
- **THEN** 顶层输出省略 `spec`

#### Scenario: policies 元素非法

- **WHEN** `policies` 包含非 string 元素
- **THEN** 渲染中断并报告元素类型非法

### Requirement: BGPPolicyDefinedSetsService

系统 MUST 渲染 `bgppolicydefinedsets.loxilb.io/v1` 的 `BGPPolicyDefinedSetsService`。`spec` 可选；当 `spec` 出现且含有效字段时 `spec.name` 为必填 string；`spec.definedType` 为可选 string；`spec.List` 为可选 string array（字段名首字母大写）；`spec.prefixList` 为可选 `PrefixListItem` array，元素含可选 string 字段 `ipPrefix` 与 `masklengthRange`。

#### Scenario: spec 未出现或为空

- **WHEN** 未提供任何有效 `spec` 字段，或所有可选字段清洗后为空
- **THEN** 顶层输出省略 `spec`

#### Scenario: 必填 name 缺失

- **WHEN** 提供有效 `spec` 字段但缺失或清空 `name`
- **THEN** 渲染中断并报告 `name` 必填缺失

#### Scenario: 前缀集合输出

- **WHEN** 设置 `prefixList` 项
- **THEN** 逐项按 `PrefixListItem` 渲染并输出 `ipPrefix`、`masklengthRange`

#### Scenario: 大写字段名

- **WHEN** 设置 `List` 为 string array
- **THEN** 输出 `List` 字段；入参使用小写 `list` 时按未知字段忽略

#### Scenario: 空前缀项

- **WHEN** `prefixList` 项清洗后无有效字段
- **THEN** 省略该空项；全部为空时省略 `prefixList`

### Requirement: BGPPolicyDefinitionService

系统 MUST 渲染 `bgppolicydefinition.loxilb.io/v1` 的 `BGPPolicyDefinitionService`。`spec` 与全部字段可选：`name` 为 string；`statements` 为 Statement array。Statement 含可选 string `name`、`conditions`、`actions`。

`conditions` 含可选 `bgpConditions`、`matchNeighborSet`、`matchPrefixSet`：

- `bgpConditions`：`afiSafiIn`（string array）、`asPathLength`（`operator` string、`value` integer）、`matchAsPathSet`（`asPathSet` string、`matchSetOptions` string）、`matchCommunitySet`（`communitySet` string、`matchSetOptions` string）、`matchExtCommunitySet`（`communitySet` string、`matchSetOptions` string）、`matchLargeCommunitySet`（`communitySet` string、`matchSetOptions` string）、`nextHopInList`（string array）、`rpki`（string）、`routeType`（string）。
- `matchNeighborSet`：`matchSetOption`（string）、`neighborSet`（string）。
- `matchPrefixSet`：`matchSetOption`（string）、`prefixSet`（string）。

`actions` 含可选 `routeDisposition`（string）与 `bgpActions`。`bgpActions` 含可选：`setMed`（string）、`setNextHop`（string）、`setLocalPref`（integer）、`setCommunity`、`setExtCommunity`、`setLargeCommunity`（三者均含 `options` string 与 `setCommunityMethod` string array）、`setAsPathPrepend`（`as` string、`repeatN` integer）。`bgpConditions` 下字段名为复数 `matchSetOptions`，`matchNeighborSet` 与 `matchPrefixSet` 下字段名为单数 `matchSetOption`。

#### Scenario: 完整策略渲染

- **WHEN** 提供 `statements` 及嵌套 `conditions`、`actions`
- **THEN** 按 schema 字段名输出，保留 `matchSetOptions` 与 `matchSetOption` 的单复数差异

#### Scenario: 嵌套结构为空

- **WHEN** 可选嵌套对象清洗后无有效字段
- **THEN** 省略该嵌套对象；全部为空时省略上层字段

#### Scenario: 非法嵌套类型

- **WHEN** `statements` 元素不是 map，或整数嵌套字段传入小数
- **THEN** 渲染中断并报告对应字段路径

### Requirement: Egress

系统 MUST 渲染 `egress.loxilb.io/v1` 的 `Egress`。`spec` 与全部字段可选：`addresses` 为 string array，`vip` 为 string，`selector` 为 string map。

#### Scenario: Egress 字段输出

- **WHEN** 设置 `addresses`、`vip` 或 `selector`
- **THEN** 按字段类型输出到 `spec`；`selector` 键值均为 string

#### Scenario: selector 值非法

- **WHEN** `selector` 值不是 string
- **THEN** 渲染中断并报告字段路径

#### Scenario: 空 Egress

- **WHEN** `spec` 为空或全部字段为空
- **THEN** 顶层输出省略 `spec`

### Requirement: JWTAuthProfile

系统 MUST 渲染 `jwtauthprofile.loxilb.io/v1` 的 `JWTAuthProfile`。`spec` 必填；`spec.issuer` 为必填 string，trim 后必须匹配 `^https?://`；`jwksUrl`、`audiences`、`algs`、`tenantClaim`、`defaultTenant`、`userClaim`、`usernameClaim`、`modelsClaim`、`rolesClaim`、`modelRolePrefix` 为可选 string 或 string array；`leewaySec`、`refreshSec` 为可选 integer 且最小 0；`forwardIdentity`、`authorizationPassthrough` 为可选 boolean；`modelAuthz` 非空枚举为 `claims-required`、`allow-all`；`priorityClass` 非空枚举为 `standard`、`critical`、`sheddable`；`metadata.name` 长度不超过 63。

#### Scenario: issuer 合法与非法

- **WHEN** `issuer` 以 `http://` 或 `https://` 开头，或不满足该前缀
- **THEN** 前者输出，后者中断并报告格式非法

#### Scenario: 非负整数

- **WHEN** `leewaySec` 或 `refreshSec` 传入负数或小数
- **THEN** 渲染中断并报告范围或类型错误

#### Scenario: 枚举字段

- **WHEN** `modelAuthz` 或 `priorityClass` 传入大小写不同的合法非空值、非法值或空字符串
- **THEN** 合法值归一化输出，非法值中断，空字符串按未设置省略

#### Scenario: 名称长度

- **WHEN** `metadata.name` 长度超过 63
- **THEN** 渲染中断并报告名称长度错误

### Requirement: LoxiURL

系统 MUST 渲染 `loxiurl.loxilb.io/v1` 的 `LoxiURL`。`spec` 必填；`spec.loxiURL` 为必填 string；`spec.type` 为可选 string，非空取值必须为 `cidrpool` 或 `hostcidr`（大小写不敏感归一化为官方拼写）；`spec.zone` 为可选 string。

#### Scenario: 最小合法输入

- **WHEN** `spec` 仅包含 `loxiURL`
- **THEN** 输出对应 `LoxiURL`，`spec` 仅含 `loxiURL`

#### Scenario: 可选字段输出

- **WHEN** 设置 `zone`
- **THEN** 输出对应 string 字段

#### Scenario: type 枚举

- **WHEN** `type` 传入大小写不同的合法值、非法值或空字符串
- **THEN** 合法值归一化输出，非法值中断并报告允许范围，空字符串按未设置省略

#### Scenario: loxiURL 缺失

- **WHEN** `spec` 缺失或 `loxiURL` 为空
- **THEN** 渲染中断并报告必填缺失

### Requirement: Definitions 共享结构

系统 MUST 提供 15 个 Definitions 模板，均接受原生 map 对象入参并只输出本层字段片段：`prefixListItem`（`ipPrefix`、`masklengthRange`）；`statement`；`statementConditions`；`bgpConditions`；`asPathLength`（`operator`、`value`）；`matchAsPathSet`（`asPathSet`、`matchSetOptions`）；`matchCommunitySet`（`communitySet`、`matchSetOptions`）；`matchExtCommunitySet`（`communitySet`、`matchSetOptions`）；`matchLargeCommunitySet`（`communitySet`、`matchSetOptions`）；`matchNeighborSet`（`matchSetOption`、`neighborSet`）；`matchPrefixSet`（`matchSetOption`、`prefixSet`）；`statementActions`；`bgpActions`；`communitySet`（`options`、`setCommunityMethod`）；`setAsPathPrepend`（`as`、`repeatN`）。其中 `communitySet` 由 `bgpActions.setCommunity`、`bgpActions.setExtCommunity` 与 `bgpActions.setLargeCommunity` 共用。

#### Scenario: 共享社区结构

- **WHEN** 在 `setCommunity`、`setExtCommunity` 或 `setLargeCommunity` 设置 `options` 与 `setCommunityMethod`
- **THEN** 三处均委托同一 `communitySet` 模板输出相同字段片段

#### Scenario: 嵌套字段类型

- **WHEN** `setCommunityMethod` 元素不是 string 或 `repeatN` 不是整数
- **THEN** 渲染中断并报告字段路径

#### Scenario: 空嵌套对象

- **WHEN** 嵌套 Definitions 对象清洗后无有效字段
- **THEN** 省略该对象

### Requirement: Metadata 作用域

系统 MUST 对 6 个集群级资源（`BGPPeerService`、`BGPPolicyApplyService`、`BGPPolicyDefinedSetsService`、`BGPPolicyDefinitionService`、`JWTAuthProfile`、`LoxiURL`）不输出 `metadata.namespace`；对命名空间级 `Egress` 在提供 `namespace` 时输出 `metadata.namespace`。

#### Scenario: 集群级资源带 namespace

- **WHEN** 调用任一集群级资源顶层模板并传入 `namespace`
- **THEN** 输出不包含 `metadata.namespace`

#### Scenario: Egress 带 namespace

- **WHEN** 调用 `Egress` 顶层模板并传入 `namespace`
- **THEN** 输出包含 `metadata.namespace`

## 非目标

- 不输出 `status` 字段或生成 `status` 子资源模板。
- 不安装或修改 loxilb CRD。
- 不生成用户文档、示例或 values 配置。
- 不改变现有 Cilium、MetalLB、Gateway API 模板行为。
- 不提供简写 string 入参。
