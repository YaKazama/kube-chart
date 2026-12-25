# kube-loxilb 模板支持任务

## 实施

- [x] T1 `templates/base/_env.tpl`：在 `base.env` 新增 `LOXILB.JWT_AUTH_PROFILE.ISSUER` 常量 `^https?://`。
- [x] T2 `templates/api-resources/Definitions/_ObjectMeta.tpl`：把 6 个 loxilb 集群级 Kind 加入 namespace 排除列表。
- [x] T3 `templates/extensions/loxilb/Definitions/_PrefixListItem.tpl`：新增 `loxilb.definitions.prefixListItem`，输出 `ipPrefix`、`masklengthRange`。
- [x] T4 `templates/extensions/loxilb/Definitions/_ASPathLength.tpl`：新增 `loxilb.definitions.asPathLength`，输出 `operator`、`value`。
- [x] T5 `templates/extensions/loxilb/Definitions/_MatchAsPathSet.tpl`：新增 `loxilb.definitions.matchAsPathSet`，输出 `asPathSet`、`matchSetOptions`。
- [x] T6 `templates/extensions/loxilb/Definitions/_MatchCommunitySet.tpl`：新增 `loxilb.definitions.matchCommunitySet`，输出 `communitySet`、`matchSetOptions`。
- [x] T7 `templates/extensions/loxilb/Definitions/_MatchExtCommunitySet.tpl`：新增 `loxilb.definitions.matchExtCommunitySet`，输出 `communitySet`、`matchSetOptions`。
- [x] T8 `templates/extensions/loxilb/Definitions/_MatchLargeCommunitySet.tpl`：新增 `loxilb.definitions.matchLargeCommunitySet`，输出 `communitySet`、`matchSetOptions`。
- [x] T9 `templates/extensions/loxilb/Definitions/_MatchNeighborSet.tpl`：新增 `loxilb.definitions.matchNeighborSet`，输出 `matchSetOption`、`neighborSet`。
- [x] T10 `templates/extensions/loxilb/Definitions/_MatchPrefixSet.tpl`：新增 `loxilb.definitions.matchPrefixSet`，输出 `matchSetOption`、`prefixSet`。
- [x] T11 `templates/extensions/loxilb/Definitions/_CommunitySet.tpl`：新增 `loxilb.definitions.communitySet`，输出 `options`、`setCommunityMethod`。
- [x] T12 `templates/extensions/loxilb/Definitions/_SetAsPathPrepend.tpl`：新增 `loxilb.definitions.setAsPathPrepend`，输出 `as`、`repeatN`。
- [x] T13 `templates/extensions/loxilb/Definitions/_BGPConditions.tpl`：新增 `loxilb.definitions.bgpConditions`，输出全部 BGP 条件字段并委托下层 Definitions。
- [x] T14 `templates/extensions/loxilb/Definitions/_StatementConditions.tpl`：新增 `loxilb.definitions.statementConditions`，输出 `bgpConditions`、`matchNeighborSet`、`matchPrefixSet`。
- [x] T15 `templates/extensions/loxilb/Definitions/_BGPActions.tpl`：新增 `loxilb.definitions.bgpActions`，输出全部 BGP action 字段并共用 `communitySet`。
- [x] T16 `templates/extensions/loxilb/Definitions/_StatementActions.tpl`：新增 `loxilb.definitions.statementActions`，输出 `routeDisposition`、`bgpActions`。
- [x] T17 `templates/extensions/loxilb/Definitions/_Statement.tpl`：新增 `loxilb.definitions.statement`，输出 `name`、`conditions`、`actions`。
- [x] T18 `templates/extensions/loxilb/BGP/_BGPPeerServiceSpec.tpl`：新增 `loxilb.bgpPeerServiceSpec`，输出 `ipAddress`、`remoteAs`、`remotePort`、`setMultiHop`。
- [x] T19 `templates/extensions/loxilb/BGP/_BGPPolicyApplyServiceSpec.tpl`：新增 `loxilb.bgpPolicyApplyServiceSpec`，输出 `ipAddress`、`policyType`、`policies`、`routeAction`。
- [x] T20 `templates/extensions/loxilb/BGP/_BGPPolicyDefinedSetsServiceSpec.tpl`：新增 `loxilb.bgpPolicyDefinedSetsServiceSpec`，输出 `name`、`definedType`、`List`、`prefixList`。
- [x] T21 `templates/extensions/loxilb/BGP/_BGPPolicyDefinitionServiceSpec.tpl`：新增 `loxilb.bgpPolicyDefinitionServiceSpec`，输出 `name`、`statements`。
- [x] T22 `templates/extensions/loxilb/Pools/_LoxiURLSpec.tpl`：新增 `loxilb.loxiURLSpec`，输出 `loxiURL`、`type`、`zone`。
- [x] T23 `templates/extensions/loxilb/Egress/_EgressSpec.tpl`：新增 `loxilb.egressSpec`，输出 `addresses`、`vip`、`selector`。
- [x] T24 `templates/extensions/loxilb/Ingress/_JWTAuthProfileSpec.tpl`：新增 `loxilb.jwtAuthProfileSpec`，输出 `issuer`、`jwksUrl`、`audiences`、`algs`、`leewaySec`、`refreshSec`、身份 claim 字段、枚举字段与布尔字段。
- [x] T25 `templates/extensions/loxilb/BGP/_BGPPeerService.tpl`：新增顶层模板 `loxilb.bgpPeerService`，固定 `bgppeer.loxilb.io/v1` 与 `BGPPeerService`，编排 metadata 与必填 spec。
- [x] T26 `templates/extensions/loxilb/BGP/_BGPPolicyApplyService.tpl`：新增顶层模板 `loxilb.bgpPolicyApplyService`，固定 `bgppolicyapply.loxilb.io/v1` 与 `BGPPolicyApplyService`，编排 metadata 与可选 spec。
- [x] T27 `templates/extensions/loxilb/BGP/_BGPPolicyDefinedSetsService.tpl`：新增顶层模板 `loxilb.bgpPolicyDefinedSetsService`，固定 `bgppolicydefinedsets.loxilb.io/v1` 与 `BGPPolicyDefinedSetsService`，编排 metadata 与可选 spec。
- [x] T28 `templates/extensions/loxilb/BGP/_BGPPolicyDefinitionService.tpl`：新增顶层模板 `loxilb.bgpPolicyDefinitionService`，固定 `bgppolicydefinition.loxilb.io/v1` 与 `BGPPolicyDefinitionService`，编排 metadata 与可选 spec。
- [x] T29 `templates/extensions/loxilb/Pools/_LoxiURL.tpl`：新增顶层模板 `loxilb.loxiURL`，固定 `loxiurl.loxilb.io/v1` 与 `LoxiURL`，编排 metadata 与必填 spec。
- [x] T30 `templates/extensions/loxilb/Egress/_Egress.tpl`：新增顶层模板 `loxilb.egress`，固定 `egress.loxilb.io/v1` 与 `Egress`，编排 metadata 与可选 spec。
- [x] T31 `templates/extensions/loxilb/Ingress/_JWTAuthProfile.tpl`：新增顶层模板 `loxilb.jwtAuthProfile`，固定 `jwtauthprofile.loxilb.io/v1` 与 `JWTAuthProfile`，编排 metadata 与必填 spec。

## 验证

- [x] V1 `最小 application Chart 渲染`：使用真实 `templates/base/`、`templates/extensions/loxilb/` 与 `templates/api-resources/Definitions/_ObjectMeta.tpl`，分别以 7 个资源的最小合法输入执行 `helm template`；预期每个入口输出单个资源，包含固定 `apiVersion`、`kind`、`metadata` 与按需 `spec`，无 `status` 与 `---`。
- [x] V2 `完整字段与嵌套结构渲染`：以覆盖全部字段的输入执行 `helm template`，覆盖枚举大小写、显式 `false`/`0`、空集合省略、未知字段忽略、三个社区设置字段共用 `communitySet`、`matchSetOptions` 与 `matchSetOption` 单复数差异；预期输出与 `tmp-draft.md` 完整 YAML 语义一致。
- [x] V3 `失败场景矩阵`：分别构造缺失必填、类型错误、非法枚举、负 `leewaySec`/`refreshSec`、非法 `issuer`、超过 63 字符的 `JWTAuthProfile` 名称、string 简写入参、非 map 数组元素；预期 `helm template` 退出码非零，错误包含对应模板名与字段路径。
- [x] V4 `Metadata 作用域`：为 6 个集群级资源传入 `namespace`，为 `Egress` 传入 `namespace` 执行 `helm template`；预期集群级资源不包含 `metadata.namespace`，`Egress` 包含 `metadata.namespace`，并确认现有 Cilium 集群级与命名空间级资源渲染不变。
- [x] V5 `现有模板回归`：使用现有 Cilium、MetalLB、Gateway API 模板的基准输入在最小 application Chart 中执行 `helm template`；预期输出与变更前一致。
