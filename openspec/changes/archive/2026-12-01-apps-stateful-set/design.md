# apps.statefulSet设计

## 技术目标

- capability：`apps.statefulSet`
- artifact-type：Helm library Chart 命名模板与 `base.env` 正则常量
- target：`apps.statefulSet` @ `templates/api-resources/Apps/_StatefulSet.tpl`

## 设计决策

### Decision: 资源层与 spec 分层

- requirements：`StatefulSet 资源封装`、`StatefulSetSpec 必填字段`、`podManagementPolicy`、`整数边界字段`
- choice：`apps.statefulSet` 只负责 `_kind`、`apiVersion`、`kind`、`metadata` 与 `spec`，字段处理全部委托 `apps.statefulSetSpec`；spec 按官方字段顺序输出 `minReadySeconds`、`ordinals`、`persistentVolumeClaimRetentionPolicy`、`podManagementPolicy`、`replicas`、`revisionHistoryLimit`、`selector`、`serviceName`、`template`、`updateStrategy`、`volumeClaimTemplates`；`podManagementPolicy` 经 `base.string.normalize` 与 `base.string.enum` 归一化为 `OrderedReady` 或 `Parallel`。
- rationale：与 `apps.deployment`、`apps.daemonSet` 的资源/spec 分层一致；字段顺序取自 Kubernetes API v1.36 本地镜像的 `StatefulSetSpec` 字段表，整数语义复用 Deployment / DaemonSet 的 `base.int` 与 `base.int.range` 处理。

### Decision: ordinals 多形态归一化与跨字段校验

- requirements：`ordinals`、`副本数`
- choice：`apps.statefulSetSpec` 先用 `fromYaml` 判定 map 形态；解析失败时按标量判定 integer 形态，经 `base.int` 与 `base.int.range` 归一化为 `start`。map 形态通过 `base.get` 只读取 `start`。integer 形态为 0 时不设置 ordinals；map 形态 `start: 0` 保留。`replicas` 的归一化值在该字段闭环中提前计算，`replicas` 缺失时以 1 作为比较上限，`start` 超出上限时中断。归一化后的 `start` 交给 `definitions.statefulSetOrdinals` 再次做类型与范围校验并渲染。
- rationale：`ordinals` 是 map 与 integer 两种原生形态，必须先排除 YAML 解析错误再按真实类型分支；`start` 上限依赖 `replicas`，两者是关联字段，允许在同一闭环内集中处理；`replicas` 的渲染仍保留在其官方字段位置。

### Decision: PVC 保留策略简写解析

- requirements：`PVC 保留策略`
- choice：`apps.statefulSetSpec` 在 `fromYaml` 失败时按字符串简写解析，使用 `APPS.STATEFUL_SET.PERSISTENT_VOLUME_CLAIM_RETENTION_POLICY` 按位置捕获 `whenDeleted` 与 `whenScaled`，折叠引号后组成 map；map 形态原样下传。`definitions.statefulSetPersistentVolumeClaimRetentionPolicy` 负责字段归一化、枚举校验与渲染，两段均为空时返回空输出。
- rationale：字符串简写属于 `apps.statefulSetSpec` 自身声明的入参形态，嵌套结构中的枚举由拥有该结构的定义模板继续解析；与 `apps.deploymentSpec`、`apps.daemonSetSpec` 的简写分派方式一致。

### Decision: 更新策略简写与 type 守卫

- requirements：`更新策略`
- choice：`apps.statefulSetSpec` 在 `fromYaml` 失败时使用 `APPS.STATEFUL_SET.UPDATE_STRATEGY` 捕获 `type`、`maxUnavailable`、`partition`，组成 `rollingUpdate` map 后下传；map 形态原样下传。`definitions.statefulSetUpdateStrategy` 负责 `type` 归一化与枚举校验，`type` 为 `OnDelete` 时不读取 `rollingUpdate`。
- rationale：字段顺序与 `type` 守卫复用 `apps.deploymentStrategy`、`definitions.daemonSetUpdateStrategy` 的既有契约；`OnDelete` 下忽略滚动参数与 Kubernetes API 语义一致。

### Decision: 滚动更新参数校验

- requirements：`更新策略`
- choice：`definitions.rollingUpdateStatefulSetStrategy` 复用 `APPS.ROLLING_UPDATE.MAX_UNAVAILABLE` 校验 `maxUnavailable` 的 IntOrString 形态，并按字符折叠拒绝等价于 0 的取值；`partition` 经 `base.int` 与 `base.int.range` 限制在 `[0, 2147483647]`，显式 0 渲染。两者统一经 `base.field` 的 `base.rollingUpdate` 与 `base.int` 渲染。
- rationale：`maxUnavailable` 的官方约束为不能为 0，形态校验复用既有滚动更新常量，避免新增重复表达式；`partition` 为官方 int32 整数。

### Decision: volumeClaimTemplates 占位

- requirements：`volumeClaimTemplates 占位`
- choice：`apps.statefulSetSpec` 使用 `fromYamlArray` 解析数组，逐项校验对象类型后 `include "core.persistentVolumeClaim"` 并 `fromYaml` 恢复，再以 `base.slice` 渲染；空数组省略。`core.persistentVolumeClaim` 在本 change 不创建，非空数组在渲染时因缺少该命名模板失败。
- rationale：`volumeClaimTemplates` 的官方类型为 `PersistentVolumeClaim array`，调用契约由 spec 锁定；子模板实现留给后续 change，当前模板只保留调用占位。

### Decision: 正则常量集中登记

- requirements：`PVC 保留策略`、`更新策略`
- choice：在 `templates/base/_env.tpl` 的 `APPS.STATEFUL_SET` 下新增 `UPDATE_STRATEGY` 与 `PERSISTENT_VOLUME_CLAIM_RETENTION_POLICY` 两个键，业务模板只读取 `base.env` 输出。
- rationale：工程规则要求项目固定正则统一登记在 `base.env`，业务模板不得内联同一表达式。

## 依赖契约

`existing` 表示本 change 完成后存在真实精确 source；`unavailable` 表示不在本 change 实现。

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`update`
- input：空字符串 `""`
- output：可由 `fromYaml` 恢复的常量 map；本 change 新增 `APPS.STATEFUL_SET.UPDATE_STRATEGY` 与 `APPS.STATEFUL_SET.PERSISTENT_VOLUME_CLAIM_RETENTION_POLICY`，均为锚定完整输入的正则字符串
- ownership：`base.env` 只持有静态常量结构与转义；消费模板负责 `fromYaml` 恢复、匹配、捕获与失败消息

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list [上下文, 字段路径]`，可选类型、合并、必填与别名参数
- output：字段缺失时为空输出；存在时为 YAML 字符串；同名 `<叶子>Alias` 优先
- ownership：`base.get` 负责多数据源取值、别名与序列化；调用方负责解析、空值判断与字段生效条件

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list [key, value, 渲染模板, 允许值列表]`，后两项可选
- output：非空值输出单个 YAML 键值对，空渲染结果不输出；允许值列表按大小写敏感校验
- ownership：`base.field` 只渲染已归一化值；调用方负责存在性、类型、归一化与生效判断

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` 返回结果
- output：字符串 `"true"` 或 `"false"`
- ownership：只识别解析错误；真实类型由调用方按多类型分支判断或由 `base.map` 执行最终门禁

### Dependency: `base.isFromYamlArrayError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYamlArray` 返回结果
- output：字符串 `"true"` 或 `"false"`
- ownership：只识别解析错误；真实类型由 `base.slice` 执行最终门禁

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：YAML 标量文本或已解码字符串
- output：解码后的 string；空输入返回空字符串；非字符串标量中断
- ownership：只做 YAML 标量解码；调用方负责 `trim`、枚举归一化与空值判断

### Dependency: `base.string.enum`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`list [待归一化字符串, 允许值列表]`
- output：允许值列表中的官方拼写；未命中时中断
- ownership：只做大小写不敏感归一化；调用方负责先完成 `base.string.normalize` 与 `trim`

### Dependency: `base.int`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：int、int64、无小数 float64 或整数字符串
- output：十进制整数字符串；小数、越界与非整数输入中断
- ownership：只做整数归一化；调用方负责范围与业务上限

### Dependency: `base.int.range`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：`list [数值, 最小值, 最大值]`
- output：范围内的数值；越界时中断
- ownership：只做闭区间校验；调用方负责先完成 `base.int`

### Dependency: `base.labels`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：可写 map 上下文，含 `labels`、`helmLabels`、`justNameLabel`
- output：标签 map 的 YAML 字符串；非法输入中断
- ownership：只构建标签；selector 的合并与渲染由 `definitions.labelSelector` 负责

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：map
- output：YAML 字符串；非 map 中断
- ownership：只执行 map 类型门禁并序列化

### Dependency: `base.slice`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：slice
- output：YAML 字符串；非 slice 中断
- ownership：只执行 slice 类型门禁并序列化

### Dependency: `base.rollingUpdate`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：非负整数、无小数 float64 或非空百分比字符串
- output：整数或百分比字符串；空字符串与非 IntOrString 形态中断
- ownership：只负责 IntOrString 渲染；`maxUnavailable` 不能为 0 的业务约束由 `definitions.rollingUpdateStatefulSetStrategy` 负责

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`consume`
- input：可写 map 上下文，含资源身份与 metadata 字段
- output：非空 ObjectMeta YAML 字段片段；非法输入中断
- ownership：metadata 字段内容由其收口；`apps.statefulSet` 只校验非空与 map 类型

### Dependency: `definitions.labelSelector`

- availability：`existing`
- source：`templates/api-resources/Definitions/_LabelSelector.tpl`
- operation：`consume`
- input：已清洗的 LabelSelector map，含 `matchLabels` 与可选 `matchExpressions`
- output：非空 LabelSelector YAML 字段片段；非法输入中断
- ownership：selector 内部结构由其收口；`apps.statefulSetSpec` 只做字段清洗、基础标签合并与非空校验

### Dependency: `core.podTemplateSpec`

- availability：`existing`
- source：`templates/api-resources/Core/_PodTemplateSpec.tpl`
- operation：`consume`
- input：可写 map 上下文，含 PodTemplateSpec 所需字段
- output：metadata 与 spec 的字段片段；子模板失败原样传播
- ownership：PodTemplateSpec 内部结构由其收口；`apps.statefulSetSpec` 只校验非空与 map 类型

### Dependency: `core.persistentVolumeClaim`

- availability：`unavailable`
- source：无
- operation：`consume`
- input：`volumeClaimTemplates` 数组中的单个对象元素
- output：预期为可嵌入数组项的 YAML map；当前命名模板不存在，调用即渲染失败
- ownership：PVC 模板的字段结构与渲染由后续 change 实现；本 change 只保留数组循环中的 `include` 占位，不创建该命名模板

### Dependency: `apps.statefulSetSpec`

- availability：`existing`
- source：`templates/api-resources/Apps/_StatefulSetSpec.tpl`
- operation：`add`
- input：可写 map 上下文，含 StatefulSetSpec 字段与基础标签、PodTemplateSpec 所需上下文
- output：非空 StatefulSetSpec YAML 字段片段；本模板自身产生的失败消息以 `[apps.statefulSetSpec]` 开头，委托 `base.*` 与 `definitions.*` 的失败消息使用其自身前缀
- ownership：StatefulSetSpec 全部字段由其处理；`apps.statefulSet` 只校验非空与 map 类型

### Dependency: `definitions.statefulSetOrdinals`

- availability：`existing`
- source：`templates/api-resources/Definitions/_StatefulSetOrdinals.tpl`
- operation：`add`
- input：含 `start` 的 map
- output：`start` 字段片段；`start` 非法时中断
- ownership：只负责 `start` 的类型、范围与渲染；integer 形态归一化、0 值省略与 `replicas` 上限由 `apps.statefulSetSpec` 负责

### Dependency: `definitions.statefulSetPersistentVolumeClaimRetentionPolicy`

- availability：`existing`
- source：`templates/api-resources/Definitions/_StatefulSetPersistentVolumeClaimRetentionPolicy.tpl`
- operation：`add`
- input：含可选 `whenDeleted`、`whenScaled` 的 map
- output：非空字段片段；两段均为空时为空输出；非法枚举中断
- ownership：只负责两字段的归一化、枚举校验与渲染；字符串简写解析由 `apps.statefulSetSpec` 负责

### Dependency: `definitions.statefulSetUpdateStrategy`

- availability：`existing`
- source：`templates/api-resources/Definitions/_StatefulSetUpdateStrategy.tpl`
- operation：`add`
- input：含可选 `type`、`rollingUpdate` 的 map
- output：非空字段片段；`rollingUpdate` 为空时省略；非法输入中断
- ownership：负责 `type` 归一化、枚举校验与 `OnDelete` 守卫；字符串简写解析由 `apps.statefulSetSpec` 负责

### Dependency: `definitions.rollingUpdateStatefulSetStrategy`

- availability：`existing`
- source：`templates/api-resources/Definitions/_RollingUpdateStatefulSetStrategy.tpl`
- operation：`add`
- input：含可选 `maxUnavailable`、`partition` 的 map
- output：非空字段片段；非法输入中断
- ownership：负责两个字段的形态、范围与零值约束

## 代码边界

### `templates/base/_env.tpl`

- access：`write`
- operations：`add` 两个 `APPS.STATEFUL_SET` 正则常量键
- writable-scopes：`APPS.STATEFUL_SET` 下的 `UPDATE_STRATEGY` 与 `PERSISTENT_VOLUME_CLAIM_RETENTION_POLICY`

### `templates/api-resources/Definitions/_StatefulSetOrdinals.tpl`

- access：`write`
- operations：`add` `definitions.statefulSetOrdinals`
- writable-scopes：新增文件与 `definitions.statefulSetOrdinals` 定义

### `templates/api-resources/Definitions/_StatefulSetPersistentVolumeClaimRetentionPolicy.tpl`

- access：`write`
- operations：`add` `definitions.statefulSetPersistentVolumeClaimRetentionPolicy`
- writable-scopes：新增文件与该定义

### `templates/api-resources/Definitions/_RollingUpdateStatefulSetStrategy.tpl`

- access：`write`
- operations：`add` `definitions.rollingUpdateStatefulSetStrategy`
- writable-scopes：新增文件与该定义

### `templates/api-resources/Definitions/_StatefulSetUpdateStrategy.tpl`

- access：`write`
- operations：`add` `definitions.statefulSetUpdateStrategy`
- writable-scopes：新增文件与该定义

### `templates/api-resources/Apps/_StatefulSetSpec.tpl`

- access：`write`
- operations：`add` `apps.statefulSetSpec`
- writable-scopes：新增文件与该定义

### `templates/api-resources/Apps/_StatefulSet.tpl`

- access：`write`
- operations：`add` `apps.statefulSet`
- writable-scopes：新增文件与该定义

### `templates/api-resources/Apps/_Deployment.tpl`

- access：`read`
- operations：`consume` 资源层结构、`_kind` 设置与 metadata/spec 校验顺序

### `templates/api-resources/Apps/_DeploymentSpec.tpl`

- access：`read`
- operations：`consume` 字段闭环、整数处理与字符串简写分派模式

### `templates/api-resources/Apps/_DeploymentStrategy.tpl`

- access：`read`
- operations：`consume` type 守卫与 rollingUpdate 委托模式

### `templates/api-resources/Apps/_DaemonSetSpec.tpl`

- access：`read`
- operations：`consume` 整数边界、selector/template 复用与 updateStrategy 简写分派模式

### `templates/api-resources/Apps/_DaemonSet.tpl`

- access：`read`
- operations：`consume` 资源层 `_kind` 设置与 metadata/spec 校验模式

### `templates/api-resources/Apps/_RollingUpdateDeployment.tpl`

- access：`read`
- operations：`consume` IntOrString 校验与渲染模式

### `templates/api-resources/Definitions/_DaemonSetUpdateStrategy.tpl`

- access：`read`
- operations：`consume` 策略 map 与滚动参数委托模式

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`read`
- operations：`consume` metadata 字段契约

### `templates/api-resources/Definitions/_LabelSelector.tpl`

- access：`read`
- operations：`consume` selector 字段契约

### `templates/api-resources/Core/_PodTemplateSpec.tpl`

- access：`read`
- operations：`consume` template 字段契约

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume` 取值与别名契约

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume` 字段渲染契约

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume` YAML 解析保护、字符串归一化与枚举归一化契约

### `templates/base/_types.tpl`

- access：`read`
- operations：`consume` 整数、map 与 slice 契约

### `templates/base/_validate.tpl`

- access：`read`
- operations：`consume` 整数范围契约

### `templates/base/_k8s.tpl`

- access：`read`
- operations：`consume` 标签与 IntOrString 渲染契约

## 验证设计

- 最小有效输入：仅 `selector.matchLabels`、`template.spec.containers` 与 `serviceName`，加载全部新增模板与真实 `base.*` 依赖，预期渲染出 `apiVersion`、`kind`、`metadata`、`selector`、`serviceName`、`template`，且不输出 `ordinals`、`replicas`、`updateStrategy`、`volumeClaimTemplates`。
- 较完整有效输入：覆盖 `replicas: 0`、integer 与 map 形态 `ordinals`、string 与 map 形态 `persistentVolumeClaimRetentionPolicy`、`podManagementPolicy: parallel`、string 与 map 形态 `updateStrategy`、`minReadySeconds`、`revisionHistoryLimit: 0` 与空 `volumeClaimTemplates`，预期字段顺序与官方定义一致。
- 关键失败输入：缺失 `spec` / `selector` / `template` / `serviceName`、负值 `replicas`、`ordinals.start > replicas`、非法枚举、`maxUnavailable` 为 0 或 `0%`、`partition` 为负、`volumeClaimTemplates` 非数组或元素非对象。
- 字符串简写边界：两类简写均覆盖典型匹配、空引号占位、可选捕获为空与不匹配输入，并加载真实 `base.env` 常量。
- 占位边界：非空 `volumeClaimTemplates` 使用真实缺失的 `core.persistentVolumeClaim`，预期渲染因命名模板未定义而失败；不得以同名 fixture 证明该字段可用。
