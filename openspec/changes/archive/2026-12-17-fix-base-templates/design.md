# 修复公共模板违反「只处理数据、不渲染结果」原则设计

## 技术目标

- capability：`templates/` 公共模板纯度约束
- artifact-type：Helm library Chart 命名模板与 Helm 模板规则文档
- target：`base.*` 基础能力模板、任意目录下命名超过 2 段的公共模板、`openspec/rules/helm-templates.md`

## 设计决策

### Decision: 公共模板返回数据不渲染字段

- requirements：`NO SPEC DELTA`（受影响能力 `core.persistentVolumeSpec`、`definitions.endpointSubset`、`definitions.probe`、`definitions.container`、`definitions.securityContext`、`definitions.podSecurityContext`、`definitions.limitRangeItem`、`definitions.csiPersistentVolumeSource`、`definitions.resourceRequirements`）
- choice：11 个公共模板移除 `base.field` 调用，仅返回处理后的结果数据字符串（map/slice 返回 YAML 文本，标量返回归一化文本；无有效内容返回空字符串）；字段生效判断与 `base.field` 渲染由消费方在原有位置完成。
- rationale：公共模板只处理数据，渲染与字段生效语义留在拥有该字段的父模板，保持输出顺序与失败行为不变。

### Decision: 消费方恢复数据后渲染

- requirements：`NO SPEC DELTA`（同受影响能力）
- choice：消费方对返回的 map/slice 数据使用 `fromYaml`/`fromYamlArray` 恢复并用 `base.isFromYamlError`/`base.isFromYamlArrayError` 保护，非空时调用 `base.field (list <key> <恢复值> "base.map" | "base.slice")`；标量数据仅在非空时调用 `base.field` 并按原渲染模板输出。
- rationale：恢复与错误保护是既有渲染契约要求；渲染位置由父模板持有，保持官方字段顺序与字段生效条件。

### Decision: probe 动作与整数 helper 返回数据

- requirements：`NO SPEC DELTA`（受影响能力 `definitions.probe`）
- choice：`definitions.probe.render` 返回动作子模板渲染后的 YAML map 文本或空字符串；`definitions.probe.integer` 返回 `base.int` 归一化后的整数字符串或空字符串；`definitions.probe` 在各官方字段位置恢复数据并调用 `base.field` 输出。
- rationale：两个 helper 均只处理单个动作/整数字段数据，字段名与输出位置属于 `definitions.probe`。

### Decision: 卷源 helper 返回卷源数据

- requirements：`NO SPEC DELTA`（受影响能力 `core.persistentVolumeSpec`）
- choice：`core.persistentVolumeSpec.source` 在完成 map/简写解析与子模板委托后返回子模板数据 YAML 文本或空字符串；`core.persistentVolumeSpec` 按 `source` 在对应官方字段位置恢复数据并以 `base.map` 渲染。
- rationale：卷源字段名、字段顺序与 `local` 生效条件由 `core.persistentVolumeSpec` 持有。

### Decision: 范围与依赖不变

- requirements：`NO SPEC DELTA`（同受影响能力）
- choice：仅修改 11 个公共模板的 `base.field` 落点与对应消费方，不新增、删除或重命名任何 `define`，不改模板入参与失败消息前缀；`base.*` 基础能力模板与全仓命名超过 2 段的模板中未发现其他调用 `base.field` 的公共模板，无需修改。
- rationale：任务只针对违反原则的公共模板及引用，避免扩大边界。

### Decision: 规则落实

- requirements：`NO SPEC DELTA`（规则文档约束）
- choice：在 `openspec/rules/helm-templates.md`「分层与依赖」补充条款：公共模板（`base.*` 基础能力模板，以及任意目录下命名超过 2 段的模板）只处理数据并返回结果数据字符串，不调用 `base.field` 渲染字段，渲染由消费方负责。
- rationale：draft 已确认原则写入该规则文件作为公共模板约束条款。

## 依赖契约

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list [key, value, "base.map" | "base.slice" | "base.int" | "quote"]`
- output：单字段 YAML 片段；值渲染为空时不输出
- ownership：`base.field` 不变；改由消费方调用，公共 helper 不再调用

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list [上下文, 点分路径, (dict 选项)]`
- output：YAML 字符串
- ownership：消费方与 helper 沿用既有调用，不修改 `base.get`

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` 返回值
- output：布尔字符串
- ownership：消费方恢复 map 数据后用于错误保护，不修改该能力

### Dependency: `base.isFromYamlArrayError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYamlArray` 返回值
- output：布尔字符串
- ownership：消费方恢复 slice 数据后用于错误保护，不修改该能力

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`consume`
- input：`""`
- output：常量 map
- ownership：沿用既有正则常量调用，不修改表达式

### Dependency: `base.structField`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：`dict "owner" ... "key" ... "define" ... "raw" ... "extra" ... "typeError" ...`
- output：子模板输出数据的 YAML map 文本或空字符串
- ownership：`base.structField` 已只处理数据；`definitions.*.struct` 仅改为直接返回其数据

### Dependency: `base.scalar`

- availability：`existing`
- source：`templates/base/_scalar.tpl`
- operation：`consume`
- input：标量文本字符串或 `list [raw, allowQuoted]`
- output：含 `kind`/`value` 的 map
- ownership：沿用既有标量解码，不修改该能力

### Dependency: `base.scalar.int`

- availability：`existing`
- source：`templates/base/_scalar.tpl`
- operation：`consume`
- input：raw string 或 `list [raw, allowQuoted]`
- output：整数字符串或空字符串
- ownership：沿用既有调用，不修改该能力

### Dependency: `base.scalar.bool`

- availability：`existing`
- source：`templates/base/_scalar.tpl`
- operation：`consume`
- input：raw string
- output：`true`/`false` 或空字符串
- ownership：沿用既有调用，不修改该能力

### Dependency: `base.bool`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：原生 bool 或 `true`/`false` 字符串
- output：小写布尔文本
- ownership：沿用既有调用，不修改该能力

### Dependency: `base.int`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：整数、无小数 float64 或无符号整数字符串
- output：十进制整数文本
- ownership：沿用既有调用，不修改该能力

### Dependency: `base.int.positive`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：非负整数字符串
- output：整数字符串
- ownership：沿用既有调用，不修改该能力

### Dependency: `base.net`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：`list [值, 模式]`
- output：归一化文本；非法时中断
- ownership：沿用既有调用，不修改该能力

### Dependency: `base.quantity`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：`list [值, 类别]`
- output：归一化 Quantity 文本
- ownership：沿用既有调用，不修改该能力

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：字符串文本
- output：归一化字符串
- ownership：沿用既有调用，不修改该能力

### Dependency: `base.string.enum`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`list [值, 允许值列表]`
- output：官方拼写枚举值
- ownership：沿用既有调用，不修改该能力

### Dependency: `base.rfc`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：`list [值, 规则]`
- output：校验后的文本
- ownership：沿用既有调用，不修改该能力

### Dependency: `base.fileRefs`

- availability：`existing`
- source：`templates/base/_fileRefs.tpl`
- operation：`consume`
- input：`dict "files" ... "fileRefs" ... "native" ... "type" ... "owner" ... "key" ...`
- output：合并后的 YAML 文本或空字符串
- ownership：沿用既有调用，不修改该能力

### Dependency: `base.slice.cleanup`

- availability：`existing`
- source：`templates/base/_collection.tpl`
- operation：`consume`
- input：`list [列表, 模式]`
- output：清理后的列表 YAML
- ownership：沿用既有调用，不修改该能力

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：恢复后的 map
- output：YAML map 文本；非 map 输入中断
- ownership：由消费方经 `base.field` 调用，用于渲染 helper 返回的数据

### Dependency: `base.slice`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：恢复后的 slice
- output：YAML slice 文本；非 slice 输入中断
- ownership：由消费方经 `base.field` 调用，用于渲染 helper 返回的数据

### Dependency: `core.persistentVolumeSpec.source`

- availability：`existing`
- source：`templates/api-resources/Core/_PersistentVolumeSpec.tpl`
- operation：`update`
- input：`dict "raw" <string> "source" <string>`
- output：返回卷源字段数据 YAML 文本或空字符串；解析失败时保持 `[core.persistentVolumeSpec]` 前缀失败
- ownership：只处理单卷源数据；不再调用 `base.field`，字段渲染由 `core.persistentVolumeSpec` 负责

### Dependency: `definitions.endpointSubset.array`

- availability：`existing`
- source：`templates/api-resources/Definitions/_EndpointSubset.tpl`
- operation：`update`
- input：`dict "key" ... "define" ... "kind" ... "raw" ...`
- output：返回数组字段数据 YAML 文本或空字符串；非法输入时保持 `[definitions.endpointSubset]` 前缀失败
- ownership：只处理单字段数组数据；不再调用 `base.field`，字段渲染由 `definitions.endpointSubset` 负责

### Dependency: `definitions.probe.render`

- availability：`existing`
- source：`templates/api-resources/Definitions/_Probe.tpl`
- operation：`update`
- input：`dict "key" ... "define" ... "context" ...`
- output：返回动作字段数据 YAML 文本或空字符串；子模板非法 YAML 时保持 `[definitions.probe]` 前缀失败
- ownership：只处理单动作委托数据；不再调用 `base.field`，字段渲染由 `definitions.probe` 负责

### Dependency: `definitions.probe.integer`

- availability：`existing`
- source：`templates/api-resources/Definitions/_Probe.tpl`
- operation：`update`
- input：`dict "context" ... "key" ...`
- output：返回十进制整数字符串或空字符串；非法时保持 `[definitions.probe]` 前缀失败
- ownership：只处理单整数字段数据；不再调用 `base.field`，字段渲染由 `definitions.probe` 负责

### Dependency: `definitions.container.array`

- availability：`existing`
- source：`templates/api-resources/Definitions/_Container.tpl`
- operation：`update`
- input：`dict "key" ... "define" ... "raw" ... "allowString" ... "normalize" ... "dedupe" ...`
- output：返回数组字段数据 YAML 文本或空字符串；非法时保持 `[definitions.container]` 前缀失败
- ownership：只处理单数组字段数据；不再调用 `base.field`，字段渲染由 `definitions.container` 负责

### Dependency: `definitions.container.struct`

- availability：`existing`
- source：`templates/api-resources/Definitions/_Container.tpl`
- operation：`update`
- input：`dict "key" ... "define" ... "raw" ... "extra" ...`
- output：返回结构字段数据 YAML 文本或空字符串；失败消息来自 `base.structField`
- ownership：只处理单结构字段数据；不再调用 `base.field`，字段渲染由 `definitions.container` 负责

### Dependency: `definitions.securityContext.struct`

- availability：`existing`
- source：`templates/api-resources/Definitions/_SecurityContext.tpl`
- operation：`update`
- input：`dict "key" ... "define" ... "raw" ...`
- output：返回结构字段数据 YAML 文本或空字符串；失败消息来自 `base.structField`
- ownership：只处理单结构字段数据；不再调用 `base.field`，字段渲染由 `definitions.securityContext` 负责

### Dependency: `definitions.podSecurityContext.struct`

- availability：`existing`
- source：`templates/api-resources/Definitions/_PodSecurityContext.tpl`
- operation：`update`
- input：`dict "key" ... "define" ... "raw" ...`
- output：返回结构字段数据 YAML 文本或空字符串；失败消息来自 `base.structField`
- ownership：只处理单结构字段数据；不再调用 `base.field`，字段渲染由 `definitions.podSecurityContext` 负责

### Dependency: `definitions.limitRangeItem.field`

- availability：`existing`
- source：`templates/api-resources/Definitions/_LimitRangeItem.tpl`
- operation：`update`
- input：`dict "field" ... "value" ...`
- output：返回资源字段数据 YAML 文本或空字符串；无有效键时返回空字符串
- ownership：只处理单资源字段数据；不再调用 `base.field`，字段渲染由 `definitions.limitRangeItem` 负责

### Dependency: `definitions.csiPersistentVolumeSource.secretRef`

- availability：`existing`
- source：`templates/api-resources/Definitions/_CSIPersistentVolumeSource.tpl`
- operation：`update`
- input：`list [上下文 map, 字段名]`
- output：返回 SecretReference 字段数据 YAML 文本或空字符串；委托失败保持其前缀
- ownership：只处理单秘密引用字段数据；不再调用 `base.field`，字段渲染由 `definitions.csiPersistentVolumeSource` 负责

### Dependency: `definitions.resourceRequirements.field`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ResourceRequirements.tpl`
- operation：`update`
- input：`dict "field" ... "raw" ... "kind" ...`
- output：返回资源字段数据 YAML 文本或空字符串；非法时保持 `[definitions.resourceRequirements.field]` 前缀失败
- ownership：只处理单资源字段数据；不再调用 `base.field`，字段渲染由 `definitions.resourceRequirements` 负责

### Dependency: `definitions.fcVolumeSource`

- availability：`existing`
- source：`templates/api-resources/Definitions/_FCVolumeSource.tpl`
- operation：`consume`
- input：FCVolumeSource 字段 map
- output：字段片段 YAML；非法时中断
- ownership：沿用既有委托，`core.persistentVolumeSpec.source` 返回其结果数据

### Dependency: `definitions.hostPathVolumeSource`

- availability：`existing`
- source：`templates/api-resources/Definitions/_HostPathVolumeSource.tpl`
- operation：`consume`
- input：HostPathVolumeSource 字段 map
- output：字段片段 YAML；非法时中断
- ownership：沿用既有委托，字段渲染由 `core.persistentVolumeSpec` 负责

### Dependency: `definitions.iscsiPersistentVolumeSource`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ISCSIPersistentVolumeSource.tpl`
- operation：`consume`
- input：ISCSIPersistentVolumeSource 字段 map
- output：字段片段 YAML；非法时中断
- ownership：沿用既有委托，字段渲染由 `core.persistentVolumeSpec` 负责

### Dependency: `definitions.nfsVolumeSource`

- availability：`existing`
- source：`templates/api-resources/Definitions/_NFSVolumeSource.tpl`
- operation：`consume`
- input：NFSVolumeSource 字段 map
- output：字段片段 YAML；非法时中断
- ownership：沿用既有委托，字段渲染由 `core.persistentVolumeSpec` 负责

### Dependency: `definitions.localVolumeSource`

- availability：`existing`
- source：`templates/api-resources/Definitions/_LocalVolumeSource.tpl`
- operation：`consume`
- input：LocalVolumeSource 字段 map
- output：字段片段 YAML；非法时中断
- ownership：沿用既有委托，字段渲染由 `core.persistentVolumeSpec` 负责

### Dependency: `definitions.csiPersistentVolumeSource`

- availability：`existing`
- source：`templates/api-resources/Definitions/_CSIPersistentVolumeSource.tpl`
- operation：`consume`
- input：CSIPersistentVolumeSource 字段 map
- output：字段片段 YAML；非法时中断
- ownership：字段渲染不变，本次只调整 secretRef helper

### Dependency: `definitions.objectReference`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectReference.tpl`
- operation：`consume`
- input：ObjectReference 字段 map
- output：字段片段 YAML；非法时中断
- ownership：`core.persistentVolumeSpec` 的 claimRef 渲染不变，本次不调整

### Dependency: `definitions.volumeNodeAffinity`

- availability：`existing`
- source：`templates/api-resources/Definitions/_VolumeNodeAffinity.tpl`
- operation：`consume`
- input：VolumeNodeAffinity 字段 map
- output：字段片段 YAML；非法时中断
- ownership：`core.persistentVolumeSpec` 的 nodeAffinity 渲染不变，本次不调整

### Dependency: `definitions.endpointAddress`

- availability：`existing`
- source：`templates/api-resources/Definitions/_EndpointAddress.tpl`
- operation：`consume`
- input：EndpointAddress 字段 map
- output：字段片段 YAML；非法时中断
- ownership：`definitions.endpointSubset.array` 返回数组数据，字段渲染由 `definitions.endpointSubset` 负责

### Dependency: `old.endpointPort`

- availability：`existing`
- source：`templates/api-resources/Old/_EndpointPort.tpl`
- operation：`consume`
- input：EndpointPort 字段 map
- output：字段片段 YAML；非法时中断
- ownership：`definitions.endpointSubset.array` 返回数组数据，字段渲染由 `definitions.endpointSubset` 负责

### Dependency: `definitions.endpointSubset.normalize`

- availability：`existing`
- source：`templates/api-resources/Definitions/_EndpointSubset.tpl`
- operation：`consume`
- input：`dict "key" ... "kind" ... "value" ...`
- output：字段 map 的 YAML 文本
- ownership：沿用既有归一化，本次不修改其行为

### Dependency: `definitions.httpGetAction.fromString`

- availability：`existing`
- source：`templates/api-resources/Definitions/_HTTPGetAction.tpl`
- operation：`consume`
- input：`list [value, owner]`
- output：上下文数据 YAML map；非 string 或格式不匹配时中断
- ownership：沿用既有解析，不修改其行为

### Dependency: `definitions.tcpSocketAction.fromString`

- availability：`existing`
- source：`templates/api-resources/Definitions/_TCPSocketAction.tpl`
- operation：`consume`
- input：`list [value, owner]`
- output：上下文数据 YAML map；非 string 或格式不匹配时中断
- ownership：沿用既有解析，不修改其行为

### Dependency: `definitions.execAction`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ExecAction.tpl`
- operation：`consume`
- input：ExecAction 字段 map
- output：字段片段 YAML；非法时中断
- ownership：`definitions.probe` 委托后由父模板渲染，字段语义不变

### Dependency: `definitions.grpcAction`

- availability：`existing`
- source：`templates/api-resources/Definitions/_GRPCAction.tpl`
- operation：`consume`
- input：GRPCAction 字段 map
- output：字段片段 YAML；非法时中断
- ownership：`definitions.probe` 委托后由父模板渲染，字段语义不变

### Dependency: `definitions.httpGetAction`

- availability：`existing`
- source：`templates/api-resources/Definitions/_HTTPGetAction.tpl`
- operation：`consume`
- input：HTTPGetAction 字段 map
- output：字段片段 YAML；非法时中断
- ownership：`definitions.probe` 委托后由父模板渲染，字段语义不变

### Dependency: `definitions.tcpSocketAction`

- availability：`existing`
- source：`templates/api-resources/Definitions/_TCPSocketAction.tpl`
- operation：`consume`
- input：TCPSocketAction 字段 map
- output：字段片段 YAML；非法时中断
- ownership：`definitions.probe` 委托后由父模板渲染，字段语义不变

### Dependency: `definitions.envVar`

- availability：`existing`
- source：`templates/api-resources/Definitions/_EnvVar.tpl`
- operation：`consume`
- input：EnvVar 数组元素 map 或字符串简写
- output：字段片段 YAML
- ownership：`definitions.container.array` 返回数组数据，`definitions.container` 负责渲染

### Dependency: `definitions.envFromSource`

- availability：`existing`
- source：`templates/api-resources/Definitions/_EnvFromSource.tpl`
- operation：`consume`
- input：EnvFromSource 数组元素 map 或字符串简写
- output：字段片段 YAML
- ownership：`definitions.container.array` 返回数组数据，`definitions.container` 负责渲染

### Dependency: `definitions.containerPort`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ContainerPort.tpl`
- operation：`consume`
- input：ContainerPort 数组元素 map 或字符串简写
- output：字段片段 YAML
- ownership：`definitions.container.array` 返回数组数据，`definitions.container` 负责渲染

### Dependency: `definitions.containerResizePolicy`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ContainerResizePolicy.tpl`
- operation：`consume`
- input：ContainerResizePolicy 数组元素 map 或字符串简写
- output：字段片段 YAML
- ownership：`definitions.container.array` 返回数组数据，`definitions.container` 负责渲染

### Dependency: `definitions.containerRestartRule`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ContainerRestartRule.tpl`
- operation：`consume`
- input：ContainerRestartRule 数组元素 map 或字符串简写
- output：字段片段 YAML
- ownership：`definitions.container.array` 返回数组数据，`definitions.container` 负责渲染

### Dependency: `definitions.volumeDevice`

- availability：`existing`
- source：`templates/api-resources/Definitions/_VolumeDevice.tpl`
- operation：`consume`
- input：VolumeDevice 数组元素 map 或字符串简写
- output：字段片段 YAML
- ownership：`definitions.container.array` 返回数组数据，`definitions.container` 负责渲染

### Dependency: `definitions.volumeMount`

- availability：`existing`
- source：`templates/api-resources/Definitions/_VolumeMount.tpl`
- operation：`consume`
- input：VolumeMount 数组元素 map 或字符串简写
- output：字段片段 YAML
- ownership：`definitions.container.array` 返回数组数据，`definitions.container` 负责渲染

### Dependency: `definitions.lifecycle`

- availability：`existing`
- source：`templates/api-resources/Definitions/_Lifecycle.tpl`
- operation：`consume`
- input：Lifecycle 字段 map
- output：字段片段 YAML
- ownership：`definitions.container.struct` 返回数据，`definitions.container` 负责渲染

### Dependency: `definitions.securityContext`

- availability：`existing`
- source：`templates/api-resources/Definitions/_SecurityContext.tpl`
- operation：`consume`
- input：SecurityContext 字段 map
- output：字段片段 YAML
- ownership：`definitions.container` 的 securityContext 分支返回数据后由父模板渲染，字段语义不变

### Dependency: `definitions.appArmorProfile`

- availability：`existing`
- source：`templates/api-resources/Definitions/_AppArmorProfile.tpl`
- operation：`consume`
- input：AppArmorProfile 字段 map
- output：字段片段 YAML
- ownership：`definitions.*.struct` 返回数据，父模板负责渲染

### Dependency: `definitions.capabilities`

- availability：`existing`
- source：`templates/api-resources/Definitions/_Capabilities.tpl`
- operation：`consume`
- input：Capabilities 字段 map
- output：字段片段 YAML
- ownership：`definitions.*.struct` 返回数据，父模板负责渲染

### Dependency: `definitions.seLinuxOptions`

- availability：`existing`
- source：`templates/api-resources/Definitions/_SELinuxOptions.tpl`
- operation：`consume`
- input：SELinuxOptions 字段 map
- output：字段片段 YAML
- ownership：`definitions.*.struct` 返回数据，父模板负责渲染

### Dependency: `definitions.seccompProfile`

- availability：`existing`
- source：`templates/api-resources/Definitions/_SeccompProfile.tpl`
- operation：`consume`
- input：SeccompProfile 字段 map
- output：字段片段 YAML
- ownership：`definitions.*.struct` 返回数据，父模板负责渲染

### Dependency: `definitions.windowsSecurityContextOptions`

- availability：`existing`
- source：`templates/api-resources/Definitions/_WindowsSecurityContextOptions.tpl`
- operation：`consume`
- input：WindowsSecurityContextOptions 字段 map
- output：字段片段 YAML
- ownership：`definitions.*.struct` 返回数据，父模板负责渲染

### Dependency: `definitions.sysctl`

- availability：`existing`
- source：`templates/api-resources/Definitions/_Sysctl.tpl`
- operation：`consume`
- input：Sysctl 字段 map
- output：字段片段 YAML
- ownership：沿用既有委托，本次不修改

### Dependency: `definitions.resourceClaim`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ResourceClaim.tpl`
- operation：`consume`
- input：ResourceClaim 上下文 map
- output：字段片段 YAML
- ownership：`definitions.resourceRequirements` 继续渲染 claims，本次不修改

### Dependency: `definitions.secretReference`

- availability：`existing`
- source：`templates/api-resources/Definitions/_SecretReference.tpl`
- operation：`consume`
- input：SecretReference 上下文 map
- output：字段片段 YAML
- ownership：`definitions.csiPersistentVolumeSource` 继续渲染 secretRef 字段，helper 只返回数据

## 代码边界

### `templates/api-resources/Core/_PersistentVolumeSpec.tpl`

- access：`write`
- operations：`update core.persistentVolumeSpec.source`，`update core.persistentVolumeSpec` 中调用该 helper 的卷源字段段
- writable-scopes：`core.persistentVolumeSpec.source`、`core.persistentVolumeSpec` 中 fc/hostPath/iscsi/local/nfs 卷源调用处及契约注释

### `templates/api-resources/Definitions/_EndpointSubset.tpl`

- access：`write`
- operations：`update definitions.endpointSubset.array`，`update definitions.endpointSubset`
- writable-scopes：`definitions.endpointSubset.array`、`definitions.endpointSubset` 中三个字段调用处及契约注释

### `templates/api-resources/Definitions/_Probe.tpl`

- access：`write`
- operations：`update definitions.probe.render`，`update definitions.probe.integer`，`update definitions.probe`
- writable-scopes：`definitions.probe.render`、`definitions.probe.integer`、`definitions.probe` 中各动作与整数字段渲染处及契约注释

### `templates/api-resources/Definitions/_Container.tpl`

- access：`write`
- operations：`update definitions.container.array`，`update definitions.container.struct`，`update definitions.container`
- writable-scopes：`definitions.container.array`、`definitions.container.struct`、`definitions.container` 中数组/结构字段调用处及契约注释

### `templates/api-resources/Definitions/_SecurityContext.tpl`

- access：`write`
- operations：`update definitions.securityContext.struct`，`update definitions.securityContext`
- writable-scopes：`definitions.securityContext.struct` 与 `definitions.securityContext` 中结构字段调用处及契约注释

### `templates/api-resources/Definitions/_PodSecurityContext.tpl`

- access：`write`
- operations：`update definitions.podSecurityContext.struct`，`update definitions.podSecurityContext`
- writable-scopes：`definitions.podSecurityContext.struct` 与 `definitions.podSecurityContext` 中结构字段调用处及契约注释

### `templates/api-resources/Definitions/_LimitRangeItem.tpl`

- access：`write`
- operations：`update definitions.limitRangeItem.field`，`update definitions.limitRangeItem`
- writable-scopes：`definitions.limitRangeItem.field` 与 `definitions.limitRangeItem` 中资源字段调用处及契约注释

### `templates/api-resources/Definitions/_CSIPersistentVolumeSource.tpl`

- access：`write`
- operations：`update definitions.csiPersistentVolumeSource.secretRef`，`update definitions.csiPersistentVolumeSource`
- writable-scopes：`definitions.csiPersistentVolumeSource.secretRef` 与 `definitions.csiPersistentVolumeSource` 中 secretRef 调用处及契约注释

### `templates/api-resources/Definitions/_ResourceRequirements.tpl`

- access：`write`
- operations：`update definitions.resourceRequirements.field`，`update definitions.resourceRequirements`
- writable-scopes：`definitions.resourceRequirements.field` 与 `definitions.resourceRequirements` 中 limits/requests 调用处及契约注释

### `openspec/rules/helm-templates.md`

- access：`write`
- operations：`add 公共模板约束条款`
- writable-scopes：「分层与依赖」段公共模板说明

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume base.field contract`

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume base.get contract`

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume base.* YAML error, string and scalar helper contracts`

### `templates/base/_env.tpl`

- access：`read`
- operations：`consume base.env constants used by changed templates`

### `templates/base/_k8s.tpl`

- access：`read`
- operations：`consume base.structField, base.rfc, base.quantity contracts`

### `templates/base/_scalar.tpl`

- access：`read`
- operations：`consume base.scalar, base.scalar.int, base.scalar.bool contracts`

### `templates/base/_types.tpl`

- access：`read`
- operations：`consume base.bool, base.int, base.int.positive, base.map, base.slice contracts`

### `templates/base/_validate.tpl`

- access：`read`
- operations：`consume base.net contract`

### `templates/base/_fileRefs.tpl`

- access：`read`
- operations：`consume base.fileRefs contract`

### `templates/base/_collection.tpl`

- access：`read`
- operations：`consume base.slice.cleanup contract`

### `templates/api-resources/Definitions/_FCVolumeSource.tpl`

- access：`read`
- operations：`consume definitions.fcVolumeSource contract`

### `templates/api-resources/Definitions/_HostPathVolumeSource.tpl`

- access：`read`
- operations：`consume definitions.hostPathVolumeSource contract`

### `templates/api-resources/Definitions/_ISCSIPersistentVolumeSource.tpl`

- access：`read`
- operations：`consume definitions.iscsiPersistentVolumeSource contract`

### `templates/api-resources/Definitions/_NFSVolumeSource.tpl`

- access：`read`
- operations：`consume definitions.nfsVolumeSource contract`

### `templates/api-resources/Definitions/_LocalVolumeSource.tpl`

- access：`read`
- operations：`consume definitions.localVolumeSource contract`

### `templates/api-resources/Definitions/_ObjectReference.tpl`

- access：`read`
- operations：`consume definitions.objectReference contract`

### `templates/api-resources/Definitions/_VolumeNodeAffinity.tpl`

- access：`read`
- operations：`consume definitions.volumeNodeAffinity contract`

### `templates/api-resources/Definitions/_EndpointAddress.tpl`

- access：`read`
- operations：`consume definitions.endpointAddress contract`

### `templates/api-resources/Old/_EndpointPort.tpl`

- access：`read`
- operations：`consume old.endpointPort contract`

### `templates/api-resources/Definitions/_HTTPGetAction.tpl`

- access：`read`
- operations：`consume definitions.httpGetAction and fromString contracts`

### `templates/api-resources/Definitions/_TCPSocketAction.tpl`

- access：`read`
- operations：`consume definitions.tcpSocketAction and fromString contracts`

### `templates/api-resources/Definitions/_ExecAction.tpl`

- access：`read`
- operations：`consume definitions.execAction contract`

### `templates/api-resources/Definitions/_GRPCAction.tpl`

- access：`read`
- operations：`consume definitions.grpcAction contract`

### `templates/api-resources/Definitions/_EnvVar.tpl`

- access：`read`
- operations：`consume definitions.envVar contract`

### `templates/api-resources/Definitions/_EnvFromSource.tpl`

- access：`read`
- operations：`consume definitions.envFromSource contract`

### `templates/api-resources/Definitions/_ContainerPort.tpl`

- access：`read`
- operations：`consume definitions.containerPort contract`

### `templates/api-resources/Definitions/_ContainerResizePolicy.tpl`

- access：`read`
- operations：`consume definitions.containerResizePolicy contract`

### `templates/api-resources/Definitions/_ContainerRestartRule.tpl`

- access：`read`
- operations：`consume definitions.containerRestartRule contract`

### `templates/api-resources/Definitions/_VolumeDevice.tpl`

- access：`read`
- operations：`consume definitions.volumeDevice contract`

### `templates/api-resources/Definitions/_VolumeMount.tpl`

- access：`read`
- operations：`consume definitions.volumeMount contract`

### `templates/api-resources/Definitions/_Lifecycle.tpl`

- access：`read`
- operations：`consume definitions.lifecycle contract`

### `templates/api-resources/Definitions/_AppArmorProfile.tpl`

- access：`read`
- operations：`consume definitions.appArmorProfile contract`

### `templates/api-resources/Definitions/_Capabilities.tpl`

- access：`read`
- operations：`consume definitions.capabilities contract`

### `templates/api-resources/Definitions/_SELinuxOptions.tpl`

- access：`read`
- operations：`consume definitions.seLinuxOptions contract`

### `templates/api-resources/Definitions/_SeccompProfile.tpl`

- access：`read`
- operations：`consume definitions.seccompProfile contract`

### `templates/api-resources/Definitions/_WindowsSecurityContextOptions.tpl`

- access：`read`
- operations：`consume definitions.windowsSecurityContextOptions contract`

### `templates/api-resources/Definitions/_Sysctl.tpl`

- access：`read`
- operations：`consume definitions.sysctl contract`

### `templates/api-resources/Definitions/_ResourceClaim.tpl`

- access：`read`
- operations：`consume definitions.resourceClaim contract`

### `templates/api-resources/Definitions/_SecretReference.tpl`

- access：`read`
- operations：`consume definitions.secretReference contract`

## 验证设计

- 最小有效、较完整有效与关键失败场景在 `/tmp/sd-kube-chart/fix-base-templates*` 最小 application Chart 中加载仓库真实 `base.*`、`definitions.*` 与受影响 `core.*`/`old.*` 模板，执行 `helm template` 验证输出与失败消息保持原行为。
- 静态核对 11 个公共模板不再调用 `base.field`，`base.*` 基础能力模板与全仓命名超过 2 段的模板无 `base.field` 调用，且 `openspec/rules/helm-templates.md` 已写入条款。
