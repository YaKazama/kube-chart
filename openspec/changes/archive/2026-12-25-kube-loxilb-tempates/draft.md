---
change-id: kube-loxilb-tempates
updated_at: "2026-12-25T04:35:50Z"
---

# kube-loxilb 模板支持

## 目标

- 在 `templates/extensions/loxilb/` 下新增 kube-loxilb CRD 资源模板，覆盖 `BGPPeerService`、`BGPPolicyApplyService`、`BGPPolicyDefinedSetsService`、`BGPPolicyDefinitionService`、`Egress`、`JWTAuthProfile`、`LoxiURL` 共 7 个资源。
- 需求字段来源为 `tmp-draft.md` 第 3–9 节的完整 YAML 与字段说明，模板规划来源为 `tmp-draft.md` 第 11 节。

## 需求

### 通用

- 每个资源提供顶层模板与 `*Spec` 模板，嵌套结构提供 Definitions 模板，文件路径与 define 名称按 `tmp-draft.md` 第 11 节。
- `setCommunity`、`setExtCommunity`、`setLargeCommunity` 结构相同，合并共用 1 个 Definitions 模板（已确认）；合并后 Definitions 模板共 15 个，模板总数 29 个；合并模板的文件名与 define 名称由 design 确定。
- 模板仅输出 `apiVersion`、`kind`、`metadata`、`spec`，不输出 `status`；`metadata` 由共享 `definitions.objectMeta` 渲染。
- 字段类型、必填/可选、枚举与约束按各资源 CRD schema 与 `tmp-draft.md` 字段说明：
  - 必填字段缺失或为空时中断渲染。
  - 枚举字段取值不在允许集合内时中断渲染，按官方拼写归一化输出。
  - 类型不符、数组/对象入参类型非法时中断渲染。
  - 未声明 `enum` 的示例取值不视为枚举约束。
- 未知字段按规则忽略（`spec` 允许未知字段的资源同样不额外输出未知字段）。
- 可选字段缺失、null 或空时不输出，不注入默认值；显式 `false`、`0` 按显式值输出。
- 资源 scope 不作为模板校验项：`Egress` 为 Namespaced，其余 6 个资源为 Cluster。
- 支持原生格式（用户明确要求）。

### 按资源

- `BGPPeerService`（`bgppeer.loxilb.io/v1`）：`spec` 必填；`ipAddress`（string）与 `remoteAs`（integer）必填；`remotePort`（integer）、`setMultiHop`（boolean）可选。
- `BGPPolicyApplyService`（`bgppolicyapply.loxilb.io/v1`）：`spec` 全部可选；`ipAddress`（string）、`policyType`（string）、`routeAction`（string）、`policies`（array<string>）。
- `BGPPolicyDefinedSetsService`（`bgppolicydefinedsets.loxilb.io/v1`）：`spec.name`（string）必填；`definedType`（string）、`List`（array<string>，首字母大写）、`prefixList`（`PrefixListItem` 数组）可选；`prefixList` 项含 `ipPrefix`、`masklengthRange`（string）。
- `BGPPolicyDefinitionService`（`bgppolicydefinition.loxilb.io/v1`）：`spec` 全部可选；`name`（string）、`statements` 数组；statement 含 `name`、`conditions`、`actions`；`conditions` 含 `bgpConditions`、`matchNeighborSet`、`matchPrefixSet`；`bgpConditions` 含 `afiSafiIn`、`asPathLength`、`matchAsPathSet`、`matchCommunitySet`、`matchExtCommunitySet`、`matchLargeCommunitySet`、`nextHopInList`、`rpki`、`routeType`；`actions` 含 `routeDisposition`、`bgpActions`；`bgpActions` 含 `setMed`（string）、`setNextHop`、`setLocalPref`（integer）、`setCommunity`、`setExtCommunity`、`setLargeCommunity`、`setAsPathPrepend`；集合匹配字段名区分单复数 `matchSetOptions`（`bgpConditions` 下）与 `matchSetOption`（`matchNeighborSet`、`matchPrefixSet`）。
- `Egress`（`egress.loxilb.io/v1`）：`spec` 全部可选；`addresses`（array<string>）、`vip`（string）、`selector`（map<string,string>）。
- `JWTAuthProfile`（`jwtauthprofile.loxilb.io/v1`）：`spec` 必填；`issuer`（string）必填且匹配 `^https?://`；`jwksUrl`、`audiences`、`algs`、`leewaySec`（minimum 0）、`refreshSec`（minimum 0）、`tenantClaim`、`defaultTenant`、`userClaim`、`usernameClaim`、`modelsClaim`、`rolesClaim`、`modelRolePrefix`、`forwardIdentity`、`authorizationPassthrough` 可选；`modelAuthz` 枚举 `""`、`claims-required`、`allow-all`；`priorityClass` 枚举 `""`、`standard`、`critical`、`sheddable`；`metadata.name` 长度不超过 63。
- `LoxiURL`（`loxiurl.loxilb.io/v1`）：`spec` 必填；`loxiURL`（string）必填；`type`（string）可选，枚举 `cidrpool`、`hostcidr`，大小写不敏感归一化后输出；`zone`（string）可选。

## 期望输入格式

- 仅支持原生格式（用户明确指定）：顶层模板与嵌套 Definitions 模板接受字段名与 CRD schema 一致的原生 map 对象入参。
- 不提供简写 string 入参（用户明确确认：kube-loxilb CRD 字段定义相对简洁，不需要简写 string）。

## 约束

- 遵循 Helm library Chart 约定：仅使用 Helm 内置函数、Go Template、Sprig 与 Helm 特有函数。
- 模板文件、define 命名与分层遵循 `openspec/rules/helm-layout.md` 与 `openspec/rules/helm-layout/extensions.md`。
- 模板实现遵循 `openspec/rules/helm-templates.md` 与 `openspec/references/template-snippets.md`、`openspec/references/core-capabilities.md`。
- 不新增、不修改 `openspec/changes/archive/` 下的归档内容。

## 非目标

- 不生成 `status` 模板或 `status` 子资源输出。
- 不安装或修改 loxilb CRD，不生成用户文档与示例（若后续动作需要再单列）。
- 不改变现有 Cilium、MetalLB、Gateway API 模板行为。

## 验收

- `templates/extensions/loxilb/` 下存在 `tmp-draft.md` 第 11.2、11.3 节列出的模板，并按已确认合并将 `setCommunity`、`setExtCommunity`、`setLargeCommunity` 共用 1 个 Definitions 模板，共 29 个（顶层 7、Spec 7、Definitions 15），文件路径与 define 名称一致。
- 7 个顶层模板分别渲染出对应 `apiVersion`、`kind`、`metadata`、`spec`，不包含 `status` 与文档分隔符。
- 各资源按 `tmp-draft.md` 完整 YAML 构造的合法输入可正确渲染；必填缺失、枚举非法、类型错误、约束不满足时渲染中断并给出带模板名与字段路径的错误。
- 可选字段缺失/空时省略，显式 `false`、`0` 正常输出。
- 原生格式入参渲染结果与 `tmp-draft.md` 完整 YAML 的字段语义一致。
- 在最小 application Chart 中渲染验证通过；现有模板渲染行为无回归。

## 开放问题

- 无
