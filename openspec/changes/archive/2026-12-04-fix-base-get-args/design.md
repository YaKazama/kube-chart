# 修正 base.get 入参格式设计

## 技术目标

- capability：`base.get` 多层取值能力的入参协议
- artifact-type：Helm library Chart 命名模板、模板调用点与参考文档
- target：`templates/base/_get.tpl` 的 `base.get`；`templates/` 下 72 个业务模板文件的 136 处携带选项调用；`templates/base/_get.tpl` 头注释 6 个示例；`openspec/references/core-capabilities.md` 与 `openspec/references/template-snippets.md`

## 设计决策

### Decision: 选项 dict 取代位置式可选参数

- requirements：`base.get 入参格式`
- choice：`base.get` 只解析 `list [上下文, 点分路径, 选项 dict]`；list 元素个数必须为 2 或 3，第三项必须是 map；第三项为空 dict 与省略等价。
- rationale：消除按位置传参和定位占位值；选项键显式可读，未知键可以立即中断。

### Decision: 严格键集与单处默认值

- requirements：`base.get 入参格式`、`base.get 选项值`
- choice：以一个模板内 `dict` 同时声明六个合法键及默认值（`type` 空字符串、`allowEmpty` true、`required` false、`alias` true、`mergeMode` 空字符串、`debug` false）；`range` 传入的选项 dict 时用 `hasKey` 对内部默认值 dict 拒绝未知键，再用 `set` 把传入值写入该内部 dict；随后从同一 dict 读取六个变量，沿用既有逐项类型/枚举校验，`type` 非法值的失败信息补充允许类型集合。键名比较天然大小写敏感。
- rationale：合法键与默认值只有一处来源；未知键错误可同时给出键名、该键对应值与类型；不改变除 `type` 失败信息外的既有选项值校验语义。

### Decision: 取值流程不变

- requirements：`base.get 既有取值行为保持`
- choice：只替换 Step 1–2 的参数数量、选项解析与校验，并把 Step 6.2 与 Step 7 的空字符串处理开关改为 `allowEmpty=false` 时生效；其余 Step 3–10 的路径拆解、数据源、合并、必填、类型转换与序列化保持原样。
- rationale：把行为风险限制在参数解析与空值开关；既有语义由未改动流程继续承担。

### Decision: 调用点迁移

- requirements：`base.get 调用点与参考文档迁移`
- choice：迁移时省略等于默认值的键，只保留实际改变有效值的选项；每个调用迁移前后的有效选项值逐项一致。
- rationale：新格式默认值与旧规则一致；省略默认键消除占位噪声且不改变取值语义。

### Decision: 迁移映射

- requirements：`base.get 调用点与参考文档迁移`
- choice：按当前 417 处调用的五种选项形状映射：
  - 281 处无选项调用保持两项格式。
  - 4 处 `("toString")` 改为 `(dict "type" "toString")`；1 处 `("toStrings")` 改为 `(dict "type" "toStrings")`。
  - 45 处 `("", true)` 改为 `(dict "allowEmpty" false)`。
  - 82 处 `("", false, true)` 改为 `(dict "required" true)`。
  - 4 处 `("", false, false, false)` 改为 `(dict "alias" false)`。
  - `_get.tpl` 头注释 6 个示例：第 29 行已符合两项格式；第 30–34 行分别改写为 `type`、`mergeMode`、`allowEmpty`、`required`、`alias` 选项示例。
- rationale：实测调用仅存在上述五种选项形状；无调用使用 `mergeMode` 或 `debug`，只有头注释的 `mergeMode` 示例需要保留；默认 `allowEmpty=true` 对应旧 `empty=false`，因此仅旧 `empty=true` 需要显式写成 `allowEmpty=false`。

### Decision: 参考文档同步

- requirements：`base.get 调用点与参考文档迁移`
- choice：`core-capabilities.md` 的 `## base.get` 条目改写为选项 dict 调用格式与键集，删除位置参数与占位值说明，并把 `empty` 语义条目改为 `allowEmpty`；`template-snippets.md` 的 `### base.get 取值` 示例改为选项 dict。
- rationale：参考资料是调用方契约来源；旧格式残留会继续诱导位置式调用。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`update`
- input：`list [上下文 map, 点分路径 string, (dict 选项)]`，第三项可省略；选项键严格为 `type`、`allowEmpty`、`required`、`alias`、`mergeMode`、`debug`，未知键中断。
- output：可由 `fromYaml` 解析的 YAML string；非必填路径全部缺失时为空字符串，必填缺失或按契约为空时中断。
- ownership：`base.get` 负责入参数量与选项校验、取值、合并、必填、类型转换与序列化；调用方负责按字段语义提供有效选项值，不得传入未知键或位置式参数。

## 代码边界

### `templates/base/_get.tpl`

- access：`write`
- operations：`update` `base.get` 契约注释的「行为」「入参」「边界」「示例」区段；`update` Step 1 参数数量校验与 Step 2 选项 dict 解析、未知键拒绝、`allowEmpty` 默认值与 `type` 允许集合错误信息；`update` Step 6.2 与 Step 7 的空字符串开关为 `allowEmpty=false`
- writable-scopes：`base.get` 契约注释的「行为」「入参」「边界」「示例」区段，以及 Step 1、Step 2、Step 6.2、Step 7 的空字符串与类型错误条件

### `templates/api-resources/Apiregistration/_APIServiceSpec.tpl`

- access：`write`
- operations：`update` 4 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 4 处携带选项的 `include "base.get"` 调用行（共 7 处调用）

### `templates/api-resources/Apps/_DaemonSetSpec.tpl`

- access：`write`
- operations：`update` 2 处携带 `empty=true` 位置式参数、1 处携带 `required=true` 位置式参数的 `base.get` 调用为对应选项 dict
- writable-scopes：文件内 3 处携带选项的 `include "base.get"` 调用行（共 4 处调用）

### `templates/api-resources/Apps/_DeploymentSpec.tpl`

- access：`write`
- operations：`update` 4 处携带 `empty=true` 位置式参数、1 处携带 `required=true` 位置式参数的 `base.get` 调用为对应选项 dict
- writable-scopes：文件内 5 处携带选项的 `include "base.get"` 调用行（共 7 处调用）

### `templates/api-resources/Apps/_ReplicaSetSpec.tpl`

- access：`write`
- operations：`update` 2 处携带 `empty=true` 位置式参数、1 处携带 `required=true` 位置式参数的 `base.get` 调用为对应选项 dict
- writable-scopes：文件内 3 处 `include "base.get"` 调用行

### `templates/api-resources/Apps/_StatefulSetSpec.tpl`

- access：`write`
- operations：`update` 4 处携带 `empty=true` 位置式参数、2 处携带 `required=true` 位置式参数的 `base.get` 调用为对应选项 dict
- writable-scopes：文件内 6 处携带选项的 `include "base.get"` 调用行（共 11 处调用）

### `templates/api-resources/Batch/_CronJobSpec.tpl`

- access：`write`
- operations：`update` 3 处携带 `empty=true` 位置式参数、1 处携带 `required=true` 位置式参数的 `base.get` 调用为对应选项 dict
- writable-scopes：文件内 4 处携带选项的 `include "base.get"` 调用行（共 7 处调用）

### `templates/api-resources/Batch/_JobSpec.tpl`

- access：`write`
- operations：`update` 7 处携带 `empty=true` 位置式参数的 `base.get` 调用为 `(dict "allowEmpty" false)`
- writable-scopes：文件内 7 处携带选项的 `include "base.get"` 调用行（共 15 处调用）

### `templates/api-resources/Core/_PersistentVolumeClaim.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数、1 处携带 `alias=false` 位置式参数的 `base.get` 调用为对应选项 dict
- writable-scopes：文件内 2 处携带选项的 `include "base.get"` 调用行（共 3 处调用）

### `templates/api-resources/Core/_PodSpec.tpl`

- access：`write`
- operations：`update` 2 处携带 `empty=true` 位置式参数、1 处携带 `required=true` 位置式参数的 `base.get` 调用为对应选项 dict
- writable-scopes：文件内 3 处携带选项的 `include "base.get"` 调用行（共 31 处调用）

### `templates/api-resources/Definitions/_AppArmorProfile.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 2 处调用）

### `templates/api-resources/Definitions/_CSIVolumeSource.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 5 处调用）

### `templates/api-resources/Definitions/_ClusterTrustBundleProjection.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 5 处调用）

### `templates/api-resources/Definitions/_ConfigMapEnvSource.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 2 处调用）

### `templates/api-resources/Definitions/_ConfigMapKeySelector.tpl`

- access：`write`
- operations：`update` 2 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 2 处携带选项的 `include "base.get"` 调用行（共 3 处调用）

### `templates/api-resources/Definitions/_ConfigMapProjection.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 3 处调用）

### `templates/api-resources/Definitions/_ConfigMapVolumeSource.tpl`

- access：`write`
- operations：`update` 1 处携带 `empty=true` 位置式参数、1 处携带 `required=true` 位置式参数的 `base.get` 调用为对应选项 dict
- writable-scopes：文件内 2 处携带选项的 `include "base.get"` 调用行（共 4 处调用）

### `templates/api-resources/Definitions/_Container.tpl`

- access：`write`
- operations：`update` 2 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 2 处携带选项的 `include "base.get"` 调用行（共 32 处调用）

### `templates/api-resources/Definitions/_ContainerPort.tpl`

- access：`write`
- operations：`update` 1 处携带 `empty=true` 位置式参数、1 处携带 `required=true` 位置式参数的 `base.get` 调用为对应选项 dict
- writable-scopes：文件内 2 处携带选项的 `include "base.get"` 调用行（共 5 处调用）

### `templates/api-resources/Definitions/_ContainerRestartRule.tpl`

- access：`write`
- operations：`update` 2 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 2 处 `include "base.get"` 调用行

### `templates/api-resources/Definitions/_ContainerRestartRuleOnExitCodes.tpl`

- access：`write`
- operations：`update` 2 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 2 处 `include "base.get"` 调用行

### `templates/api-resources/Definitions/_DownwardAPIVolumeFile.tpl`

- access：`write`
- operations：`update` 1 处携带 `empty=true` 位置式参数、1 处携带 `required=true` 位置式参数的 `base.get` 调用为对应选项 dict
- writable-scopes：文件内 2 处携带选项的 `include "base.get"` 调用行（共 3 处调用）

### `templates/api-resources/Definitions/_DownwardAPIVolumeSource.tpl`

- access：`write`
- operations：`update` 1 处携带 `empty=true` 位置式参数的 `base.get` 调用为 `(dict "allowEmpty" false)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 2 处调用）

### `templates/api-resources/Definitions/_EnvVar.tpl`

- access：`write`
- operations：`update` 1 处携带 `type="toString"` 位置式参数、1 处携带 `required=true` 位置式参数的 `base.get` 调用为对应选项 dict
- writable-scopes：文件内 2 处携带选项的 `include "base.get"` 调用行（共 3 处调用）

### `templates/api-resources/Definitions/_EphemeralVolumeSource.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处 `include "base.get"` 调用行

### `templates/api-resources/Definitions/_ExecAction.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处 `include "base.get"` 调用行

### `templates/api-resources/Definitions/_FileKeySelector.tpl`

- access：`write`
- operations：`update` 3 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 3 处携带选项的 `include "base.get"` 调用行（共 4 处调用）

### `templates/api-resources/Definitions/_GRPCAction.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 2 处调用）

### `templates/api-resources/Definitions/_HTTPGetAction.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 5 处调用）

### `templates/api-resources/Definitions/_HTTPHeader.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处 `include "base.get"` 调用行

### `templates/api-resources/Definitions/_HostPathVolumeSource.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 2 处调用）

### `templates/api-resources/Definitions/_ISCSIVolumeSource.tpl`

- access：`write`
- operations：`update` 1 处携带 `type="toStrings"` 位置式参数、3 处携带 `required=true` 位置式参数的 `base.get` 调用为对应选项 dict
- writable-scopes：文件内 4 处携带选项的 `include "base.get"` 调用行（共 10 处调用）

### `templates/api-resources/Definitions/_ImageVolumeSource.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 2 处调用）

### `templates/api-resources/Definitions/_KeyToPath.tpl`

- access：`write`
- operations：`update` 1 处携带 `empty=true` 位置式参数、2 处携带 `required=true` 位置式参数的 `base.get` 调用为对应选项 dict
- writable-scopes：文件内 3 处 `include "base.get"` 调用行

### `templates/api-resources/Definitions/_LabelSelector.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 5 处调用）

### `templates/api-resources/Definitions/_LabelSelectorRequirement.tpl`

- access：`write`
- operations：`update` 2 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 2 处携带选项的 `include "base.get"` 调用行（共 3 处调用）

### `templates/api-resources/Definitions/_NFSVolumeSource.tpl`

- access：`write`
- operations：`update` 2 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 2 处携带选项的 `include "base.get"` 调用行（共 3 处调用）

### `templates/api-resources/Definitions/_NodeSelector.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处 `include "base.get"` 调用行

### `templates/api-resources/Definitions/_NodeSelectorRequirement.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 2 处调用）

### `templates/api-resources/Definitions/_ObjectFieldSelector.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 2 处调用）

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`write`
- operations：`update` 2 处携带 `alias=false` 位置式参数的 `base.get` 调用为 `(dict "alias" false)`
- writable-scopes：文件内 2 处携带选项的 `include "base.get"` 调用行（共 9 处调用）

### `templates/api-resources/Definitions/_PersistentVolumeClaimTemplate.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 2 处调用）

### `templates/api-resources/Definitions/_PersistentVolumeClaimVolumeSource.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 2 处调用）

### `templates/api-resources/Definitions/_PodAffinityTerm.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 5 处调用）

### `templates/api-resources/Definitions/_PodCertificateProjection.tpl`

- access：`write`
- operations：`update` 1 处携带 `empty=true` 位置式参数、2 处携带 `required=true` 位置式参数的 `base.get` 调用为对应选项 dict
- writable-scopes：文件内 3 处携带选项的 `include "base.get"` 调用行（共 7 处调用）

### `templates/api-resources/Definitions/_PodResourceClaim.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 3 处调用）

### `templates/api-resources/Definitions/_PodSecurityContext.tpl`

- access：`write`
- operations：`update` 1 处携带 `type="toString"` 位置式参数、3 处携带 `empty=true` 位置式参数的 `base.get` 调用为对应选项 dict
- writable-scopes：文件内 4 处携带选项的 `include "base.get"` 调用行（共 16 处调用）

### `templates/api-resources/Definitions/_Probe.tpl`

- access：`write`
- operations：`update` 1 处携带 `empty=true` 位置式参数的 `base.get` 调用为 `(dict "allowEmpty" false)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 2 处调用）

### `templates/api-resources/Definitions/_ProjectedVolumeSource.tpl`

- access：`write`
- operations：`update` 1 处携带 `empty=true` 位置式参数的 `base.get` 调用为 `(dict "allowEmpty" false)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 2 处调用）

### `templates/api-resources/Definitions/_ResourceClaim.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 2 处调用）

### `templates/api-resources/Definitions/_ResourceFieldSelector.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 3 处调用）

### `templates/api-resources/Definitions/_ResourceRequirements.tpl`

- access：`write`
- operations：`update` 1 处携带 `alias=false` 位置式参数的 `base.get` 调用为 `(dict "alias" false)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 4 处调用）

### `templates/api-resources/Definitions/_RollingUpdateStatefulSetStrategy.tpl`

- access：`write`
- operations：`update` 1 处携带 `empty=true` 位置式参数的 `base.get` 调用为 `(dict "allowEmpty" false)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 2 处调用）

### `templates/api-resources/Definitions/_SeccompProfile.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 2 处调用）

### `templates/api-resources/Definitions/_SecretEnvSource.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 2 处调用）

### `templates/api-resources/Definitions/_SecretKeySelector.tpl`

- access：`write`
- operations：`update` 2 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 2 处携带选项的 `include "base.get"` 调用行（共 3 处调用）

### `templates/api-resources/Definitions/_SecretProjection.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 3 处调用）

### `templates/api-resources/Definitions/_SecretVolumeSource.tpl`

- access：`write`
- operations：`update` 1 处携带 `empty=true` 位置式参数、1 处携带 `required=true` 位置式参数的 `base.get` 调用为对应选项 dict
- writable-scopes：文件内 2 处携带选项的 `include "base.get"` 调用行（共 4 处调用）

### `templates/api-resources/Definitions/_SecurityContext.tpl`

- access：`write`
- operations：`update` 2 处携带 `empty=true` 位置式参数的 `base.get` 调用为 `(dict "allowEmpty" false)`
- writable-scopes：文件内 2 处携带选项的 `include "base.get"` 调用行（共 14 处调用）

### `templates/api-resources/Definitions/_ServiceAccountTokenProjection.tpl`

- access：`write`
- operations：`update` 1 处携带 `empty=true` 位置式参数、1 处携带 `required=true` 位置式参数的 `base.get` 调用为对应选项 dict
- writable-scopes：文件内 2 处携带选项的 `include "base.get"` 调用行（共 3 处调用）

### `templates/api-resources/Definitions/_SleepAction.tpl`

- access：`write`
- operations：`update` 1 处携带 `empty=true` 位置式参数的 `base.get` 调用为 `(dict "allowEmpty" false)`
- writable-scopes：文件内 1 处 `include "base.get"` 调用行

### `templates/api-resources/Definitions/_StatefulSetOrdinals.tpl`

- access：`write`
- operations：`update` 1 处携带 `empty=true` 位置式参数的 `base.get` 调用为 `(dict "allowEmpty" false)`
- writable-scopes：文件内 1 处 `include "base.get"` 调用行

### `templates/api-resources/Definitions/_Sysctl.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 2 处调用）

### `templates/api-resources/Definitions/_TCPSocketAction.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 2 处调用）

### `templates/api-resources/Definitions/_Toleration.tpl`

- access：`write`
- operations：`update` 1 处携带 `empty=true` 位置式参数的 `base.get` 调用为 `(dict "allowEmpty" false)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 5 处调用）

### `templates/api-resources/Definitions/_TopologySpreadConstraint.tpl`

- access：`write`
- operations：`update` 1 处携带 `empty=true` 位置式参数、3 处携带 `required=true` 位置式参数的 `base.get` 调用为对应选项 dict
- writable-scopes：文件内 4 处携带选项的 `include "base.get"` 调用行（共 8 处调用）

### `templates/api-resources/Definitions/_TypedLocalObjectReference.tpl`

- access：`write`
- operations：`update` 2 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 2 处携带选项的 `include "base.get"` 调用行（共 3 处调用）

### `templates/api-resources/Definitions/_TypedObjectReference.tpl`

- access：`write`
- operations：`update` 2 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 2 处携带选项的 `include "base.get"` 调用行（共 4 处调用）

### `templates/api-resources/Definitions/_Volume.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处 `include "base.get"` 调用行

### `templates/api-resources/Definitions/_WeightedPodAffinityTerm.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 2 处调用）

### `templates/api-resources/Old/_ServiceReference.tpl`

- access：`write`
- operations：`update` 1 处携带 `empty=true` 位置式参数、1 处携带 `required=true` 位置式参数的 `base.get` 调用为对应选项 dict
- writable-scopes：文件内 2 处携带选项的 `include "base.get"` 调用行（共 3 处调用）

### `templates/base/_fileRefs.tpl`

- access：`write`
- operations：`update` 1 处携带 `required=true` 位置式参数的 `base.get` 调用为 `(dict "required" true)`
- writable-scopes：文件内 1 处携带选项的 `include "base.get"` 调用行（共 2 处调用）

### `templates/base/_k8s.tpl`

- access：`write`
- operations：`update` 2 处携带 `type="toString"` 位置式参数、2 处携带 `required=true` 位置式参数的 `base.get` 调用为对应选项 dict
- writable-scopes：文件内 4 处携带选项的 `include "base.get"` 调用行（共 11 处调用）

### `openspec/references/core-capabilities.md`

- access：`write`
- operations：`update` `## base.get` 的调用格式、必填/别名/强制类型、中断边界与 `allowEmpty` 语义条目为选项 dict 描述
- writable-scopes：`## base.get` 小节中调用格式与参数相关条目

### `openspec/references/template-snippets.md`

- access：`write`
- operations：`update` `### base.get 取值` 的调用示例为选项 dict
- writable-scopes：`### base.get 取值` 的代码示例

## 验证设计

- 在 `/tmp/sd-kube-chart/` 新建最小 application Chart，以当前 library Chart 为依赖加载真实修改后的模板；最小 Chart 只是 fixture，用于证明模板自身调用与分支行为。
- 成功矩阵：两项入参、空选项 dict、`type` 的 9 个合法值、`allowEmpty`、`required`、`alias`、map 的 `left`/`right`、list 的 `concat`/`replace`、`debug`，以及迁移后调用点的等价渲染。
- 失败矩阵：1 项与 4 项入参、第三项非 dict、未知键、大小写不符键、四类 bool 选项传入非 bool、`type` 非法枚举（失败信息必须包含允许类型集合）、`mergeMode` 与首个命中集合类型不匹配。
- 回归矩阵：对 72 个受影响文件对应的字段，以迁移前记录的 `helm template` 输出为基线，迁移后重放并逐字比较；覆盖 `type=toString`、`type=toStrings`、`allowEmpty=false`、`required=true`、`alias=false` 与头注释 `mergeMode=right` 示例。
- 静态检查：最小 Chart 执行 `helm lint`；扫描 `templates/` 确认不存在第三项非 dict 或超过 3 项的 `base.get` 调用；扫描两份参考文档确认无旧位置式描述或示例。
