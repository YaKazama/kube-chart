# 修正 CiliumBGPClusterConfig bgpInstances peers 分隔符设计

## 技术目标

- capability：`extensions/cilium`
- artifact-type：Helm library Chart 模板
- target：`templates/extensions/cilium/Definitions/_CiliumBGPInstance.tpl`

## 设计决策

### Decision: peers 括号内分隔符常量

- requirements：`CiliumBGPClusterConfig`
- choice：新增 `CILIUM.BGP.PEER_ITEM` 为 `[^\s,]+\s*->\s*[^\s,]+` 用于提取完整 peer 条目；移除 `CILIUM.BGP.PEER_SEPARATOR`，条目分隔符复用既有 `SPLIT.SPACE_COMMA`。
- rationale：`SPLIT.SPACE_COMMA` 与本次空格或逗号、连续折叠语义等价，复用可避免重复常量。

### Decision: 感知 -> 的 peer 列表解析

- requirements：`CiliumBGPClusterConfig`
- choice：string 分支用 `mustRegexFindAll` 按 `PEER_ITEM` 提取条目；提取为空、去除条目后剩余内容经 `SPLIT.SPACE_COMMA` 替换并 trim 后非空时失败；条目 trim 后交 `cilium.definitions.bgpPeer`。
- rationale：`->` 是 peer 内部整体，按空白直接切分会截断 peer；规格要求按条目子串提取并校验残余分隔符，共同守住失败边界。

### Decision: 保持单条 peer 解析边界

- requirements：`CiliumBGPClusterConfig`
- choice：`cilium.definitions.bgpPeer` 继续按既有 `<name>[@peerConfigRef.name][#peerASN] -> <target>` 语义解析，不改其 `PEER`、`PEER_ID`、`AUTO_DISCOVERY` 常量与失败边界。
- rationale：本变更只调整 `peers (...)` 多元素分组分隔符，单条 peer 的字段语义与校验不属变更范围。

### Decision: 样例与说明同步

- requirements：`CiliumBGPClusterConfig`
- choice：更新 `examples/cilium/CiliumBGPClusterConfig.yaml` 的 `peers (...)` 分隔符描述与示例，以及 `examples/README.md` 中“条目之间为逗号加至少一个空白字符”的说明。
- rationale：样例与 README 需与新的空格或逗号分隔语义一致，避免用户按旧说明书写。

## 依赖契约

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`update`
- input：空 string
- output：常量 YAML map；新增 `CILIUM.BGP.PEER_ITEM`，移除 `CILIUM.BGP.PEER_SEPARATOR`；`CILIUM.BGP.PEER`、`PEER_ID`、`AUTO_DISCOVERY`、`INSTANCE` 与 `SPLIT.SPACE_COMMA` 保持不变
- ownership：只声明静态常量；`SPLIT.SPACE_COMMA` 作为既有分隔符常量由 `cilium.definitions.bgpInstance` 复用；peer 列表拆分与剩余内容校验由 `cilium.definitions.bgpInstance` 负责

### Dependency: `cilium.definitions.bgpPeer`

- availability：`existing`
- source：`templates/extensions/cilium/Definitions/_CiliumBGPPeer.tpl`
- operation：`consume`
- input：单条 peer 抽象 string 或原生 map
- output：CiliumBGPPeer 的 YAML 字段片段；不匹配、非法目标或互斥失败时中断
- ownership：单条 peer 的字段解析、校验与渲染；本层只负责从 `peers (...)` 中拆出条目

已有 `existing` + `consume` 能力（契约均见 `openspec/references/core-capabilities.md` 与所列 source 的既有 define，本次无契约差异）：

- `templates/base/_get.tpl`：`base.get`（必填字段传 `required=true`，`allowEmpty=false` 用于显式空整数判断）。
- `templates/base/_field.tpl`：`base.field`。
- `templates/base/_convert.tpl`：`base.string.normalize`、`base.isFromYamlError`、`base.isFromYamlArrayError`。
- `templates/base/_scalar.tpl`：`base.scalar.int`。
- `templates/base/_validate.tpl`：`base.int.range`、`base.port`。
- `templates/base/_types.tpl`：`base.int`（作为 `base.field` 渲染模板）、`base.slice`。

## 代码边界

### `templates/base/_env.tpl`

- access：`write`
- operations：`remove CILIUM.BGP.PEER_SEPARATOR`、`add CILIUM.BGP.PEER_ITEM`
- writable-scopes：`CILIUM.BGP` 下的 `PEER_SEPARATOR` 与 `PEER_ITEM` 两行及其紧邻注释

### `templates/extensions/cilium/Definitions/_CiliumBGPInstance.tpl`

- access：`write`
- operations：`update cilium.definitions.bgpInstance` 的 string 分支 peer 列表拆分与整体契约注释
- writable-scopes：`cilium.definitions.bgpInstance` 内的 peers 拆分区段及整体契约中 peers 简写描述

### `examples/cilium/CiliumBGPClusterConfig.yaml`

- access：`write`
- operations：`update bgpInstances 字符串简写注释与 peers 示例`
- writable-scopes：`bgpInstances` 注释中的 `peers` 分隔符描述与末尾 `CiliumBGPClusterConfig` 字符串简写示例

### `examples/README.md`

- access：`write`
- operations：`update cilium.bgpClusterConfig 的 bgpInstances 说明`
- writable-scopes：`cilium.bgpClusterConfig` 小节中 `实例字符串简写` 的条目分隔符描述

## 验证设计

- 在 `/tmp/sd-kube-chart/fix-cilium-bgp-cluster-config-bgp-instances/` 创建最小 application Chart，加载真实 `kube-chart` 与真实 `_env.tpl`，不替换被修改常量。
- 正则场景：经真实 `base.env` 覆盖 `PEER_ITEM` 与复用的 `SPLIT.SPACE_COMMA` 的典型匹配、边界匹配（紧凑 `peer-a->target`、`->` 前后多空格）、不匹配与非法输入类型；两者均无捕获组，可选捕获为空不适用，`CILIUM.BGP.INSTANCE` 的可选捕获为空回归仍由既有 `bgpInstances` 场景覆盖，并确认 `PEER_SEPARATOR` 已移除。
- 有效场景：既有 `, ` 分隔（回归）；纯空格分隔两个 peer；空格与逗号混用；紧凑写法 `peer-a->target`；`->` 前后多空格；括号内首尾空白。
- 失败场景：`peers ()` 空内容；条目缺少 `->`；括号内残留非法 token；单条 peer 目标非法。
- 入口应覆盖 `cilium.definitions.bgpInstance` 与 `cilium.bgpClusterConfig`，并确认 `->` 不出现在输出取值中。
- 样例场景：示例与说明中的字符串简写可成功渲染，且描述与新的分隔符语义一致。
