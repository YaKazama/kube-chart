# HorizontalPodAutoscaler 模板设计

## 技术目标

- capability：`autoscaling.horizontalPodAutoscaler`
  - artifact-type：Helm 命名模板（资源模板）
  - target：`templates/api-resources/Autoscaling/_HorizontalPodAutoscaler.tpl`
- capability：`autoscaling.horizontalPodAutoscalerSpec`
  - artifact-type：Helm 命名模板（资源结构模板）
  - target：`templates/api-resources/Autoscaling/_HorizontalPodAutoscalerSpec.tpl`
- capability：`definitions.horizontalPodAutoscalerBehavior`
  - artifact-type：Helm 命名模板（共享结构模板）
  - target：`templates/api-resources/Definitions/_HorizontalPodAutoscalerBehavior.tpl`
- capability：`definitions.hpaScalingRules`
  - artifact-type：Helm 命名模板（共享结构模板）
  - target：`templates/api-resources/Definitions/_HPAScalingRules.tpl`
- capability：`definitions.hpaScalingPolicy`
  - artifact-type：Helm 命名模板（共享结构模板）
  - target：`templates/api-resources/Definitions/_HPAScalingPolicy.tpl`
- capability：`definitions.metricSpec`
  - artifact-type：Helm 命名模板（共享结构模板）
  - target：`templates/api-resources/Definitions/_MetricSpec.tpl`
- capability：`definitions.metricTarget`
  - artifact-type：Helm 命名模板（共享结构模板）
  - target：`templates/api-resources/Definitions/_MetricTarget.tpl`
- capability：`definitions.crossVersionObjectReference`
  - artifact-type：Helm 命名模板（共享结构模板）
  - target：`templates/api-resources/Definitions/_CrossVersionObjectReference.tpl`
- capability：`definitions.metricIdentifier`
  - artifact-type：Helm 命名模板（共享结构模板）
  - target：`templates/api-resources/Definitions/_MetricIdentifier.tpl`
- capability：`definitions.containerResourceMetricSource`
  - artifact-type：Helm 命名模板（共享结构模板）
  - target：`templates/api-resources/Definitions/_ContainerResourceMetricSource.tpl`
- capability：`definitions.externalMetricSource`
  - artifact-type：Helm 命名模板（共享结构模板）
  - target：`templates/api-resources/Definitions/_ExternalMetricSource.tpl`
- capability：`definitions.objectMetricSource`
  - artifact-type：Helm 命名模板（共享结构模板）
  - target：`templates/api-resources/Definitions/_ObjectMetricSource.tpl`
- capability：`definitions.podsMetricSource`
  - artifact-type：Helm 命名模板（共享结构模板）
  - target：`templates/api-resources/Definitions/_PodsMetricSource.tpl`
- capability：`definitions.resourceMetricSource`
  - artifact-type：Helm 命名模板（共享结构模板）
  - target：`templates/api-resources/Definitions/_ResourceMetricSource.tpl`
- capability：`definitions.quantity`
  - artifact-type：Helm 命名模板（共享校验 helper）
  - target：`templates/api-resources/Definitions/_Quantity.tpl`
- capability：`autoscaling 常量`
  - artifact-type：公共常量更新
  - target：`templates/base/_env.tpl`
- capability：`base.quantity 回退`
  - artifact-type：公共模板回退
  - target：`templates/base/_k8s.tpl`
- capability：`核心能力文档回退`
  - artifact-type：工程参考文档更新
  - target：`openspec/references/core-capabilities.md`
- capability：`Helm 模板规则治理`
  - artifact-type：工程规则更新
  - target：`openspec/rules/helm-templates.md`
- capability：`Helm 模板参考治理`
  - artifact-type：工程参考文档更新
  - target：`openspec/references/template-snippets.md`
- capability：`设计规则治理`
  - artifact-type：工程规则更新
  - target：`openspec/rules/designs.md`
- capability：`任务规则治理`
  - artifact-type：工程规则更新
  - target：`openspec/rules/tasks.md`
- capability：`代码动作职责`
  - artifact-type：动作命令更新
  - target：`openspec/commands/code.md`

## 设计决策

### Decision: HorizontalPodAutoscaler 顶层身份与必填委托

- requirements：`HorizontalPodAutoscaler 顶层资源渲染`
- choice：固定 `autoscaling/v2` 与 `HorizontalPodAutoscaler`，设置身份键并移除 `_pkind`；`metadata` 委托 `definitions.objectMeta` 且校验含 `name`，`spec` 委托 `autoscaling.horizontalPodAutoscalerSpec`，忽略 `status`，不输出 `---`。
- rationale：沿用既有顶层资源模板的身份与必填委托模式。

### Decision: HorizontalPodAutoscalerSpec 字段顺序与可选集合处理

- requirements：`HorizontalPodAutoscalerSpec 字段顺序与可选字段`
- choice：按官方顺序输出 `behavior`、`maxReplicas`、`metrics`、`minReplicas`、`scaleTargetRef`；`behavior` 仅接受 map，`metrics` 仅接受 map/null 数组并去空去重，空结果均省略，未知键忽略。
- rationale：遵循官方字段顺序及可选集合的清洗、省略规则。

### Decision: HorizontalPodAutoscalerSpec 数值字段

- requirements：`HorizontalPodAutoscalerSpec 数值约束`
- choice：`maxReplicas` 必填整数 `[1, 2147483647]`；`minReplicas` 可选整数 `[0, 2147483647]`，缺失或 `null` 省略，显式空串或非整数中断，显式 `0` 渲染且不超过 `maxReplicas`。
- rationale：复用统一整数与闭区间校验，不注入 API 默认值。

### Decision: HorizontalPodAutoscalerSpec scaleTargetRef 归一化

- requirements：`HorizontalPodAutoscalerSpec scaleTargetRef 归一化`
- choice：`scaleTargetRef` 必填取值后按多类型字段规整：有效 map 直接使用，否则经 `base.string.normalize` 与 `CROSS_VERSION_OBJECT_REFERENCE` 解析 `<name> <kind> [apiVersion]`，委托 `definitions.crossVersionObjectReference` 并做一次 YAML 保护。
- rationale：遵循既有「多类型字段规整」与「必填 Map 委托」，避免 resolve 包装造成双层 YAML 往返。

### Decision: HorizontalPodAutoscalerBehavior 字段与简写解析

- requirements：`HorizontalPodAutoscalerBehavior 渲染与字符串简写`
- choice：`scaleDown`、`scaleUp` 可选，接受 map 或 string 简写；map 委托 `definitions.hpaScalingRules`；string 按 `K8S.HORIZONTAL_POD_AUTOSCALER.SCALING_RULES` 解析，括号内容按 `SPLIT.COMMA` 拆分去空且为空时中断；非 map 非 string 经 `base.scalar` 分类后中断。
- rationale：单条锚定正则拆分结构，策略校验由 `definitions.hpaScalingRules` 持有。

### Decision: HPAScalingRules 字段与 policies 清洗

- requirements：`HPAScalingRules 渲染与 policies 清洗`
- choice：按官方顺序输出四字段；`policies` 必填数组接受 map 与 string 混合，空项丢弃，string 按 `SCALING_POLICY` 解析并经 `definitions.hpaScalingPolicy` 渲染后去重，清洗为空时中断；`selectPolicy` 枚举归一，`stabilizationWindowSeconds` 整数 `[0, 3600]` 保留 `0`，`tolerance` 交 `definitions.quantity`。
- rationale：父层负责回收去空去重，子模板负责策略字段校验。

### Decision: HPAScalingPolicy 字段与校验

- requirements：`HPAScalingPolicy 渲染与校验`
- choice：按 `periodSeconds`、`type`、`value` 顺序输出；`periodSeconds` 整数 `[1, 1800]`、`type` 枚举归一为 `Pods`/`Percent`、`value` 整数 `[1, 2147483647]` 均必填。
- rationale：复用统一整数、区间与枚举归一能力。

### Decision: MetricSpec 类型对应与来源归一化

- requirements：`MetricSpec 渲染与 type 对应`
- choice：`type` 枚举归一为五类；五个来源字段恰提供一个且与 `type` 对应；`resource`/`containerResource` 支持 map 或简写正则解析，其余仅 map，非 map 来源经 `base.scalar` 分类；先输出来源字段再输出 `type`。
- rationale：类型与来源严格互斥，保持官方字段顺序。

### Decision: MetricTarget 类型对应与简写解析

- requirements：`MetricTarget 渲染与类型对应`
- choice：`type` 枚举归一为三类并与三个目标字段严格一一对应且恰提供一个；`averageUtilization` 整数 `[0, 2147483647]` 保留 `0`，Quantity 字段交 `definitions.quantity`；`definitions.metricTarget` 仅接受 map，string 简写由调用方分派并解析后传入，不新增 helper。
- rationale：类型与目标字段严格互斥，Quantity 统一校验且保留原文本；避免 resolve 包装重复解析与校验。

### Decision: 通用 Quantity 能力与常量

- requirements：`通用 Kubernetes Quantity 校验`
- choice：新增 `definitions.quantity` 于 `_Quantity.tpl`，经 `base.scalar` 分类并用 `K8S.QUANTITY_GENERIC` 校验后返回 trim 文本；移除 `base.quantity.generic` 及其 `generic` 分派与文档条目，不扩张 `base` 能力。
- rationale：当前仅 autoscaling 使用，按新分层规则留在 Definitions，两个以上 API 组共用才提升到 base。

### Decision: CrossVersionObjectReference 字段

- requirements：`CrossVersionObjectReference 渲染`
- choice：`definitions.crossVersionObjectReference` 按 `apiVersion`、`kind`、`name` 输出，`kind`/`name` 必填非空、`apiVersion` 可选非空；模板只接受已归一化 map，不含 string 简写解析。
- rationale：string 简写由持有字段的调用方按「多类型字段规整」解析，引用模板只负责字段校验与渲染。

### Decision: MetricIdentifier 字段与 selector 空值短路

- requirements：`MetricIdentifier 渲染`
- choice：按 `name`、`selector` 输出；`name` 必填非空；`selector` 缺失、`null` 或空 map 省略，非 map 中断，非空 map 委托 `definitions.labelSelector`。
- rationale：`definitions.labelSelector` 要求非空 `matchLabels`，空 map 须在委托前短路省略。

### Decision: ResourceMetricSource 与 ContainerResourceMetricSource 字段闭包

- requirements：`ResourceMetricSource 与 ContainerResourceMetricSource 渲染`
- choice：`definitions.resourceMetricSource` 按 `name`、`target` 输出，`definitions.containerResourceMetricSource` 按 `container`、`name`、`target` 输出；必填字符串非空校验；`target` 在调用方按 YAML 恢复结果分派 map/string，直接委托 `definitions.metricTarget` 并做一次 YAML 保护。
- rationale：容器来源仅在资源来源上增加 `container`，共用相同 `target` 契约，不引入 resolve 包装。

### Decision: ExternalMetricSource、PodsMetricSource 与 ObjectMetricSource 字段闭包

- requirements：`ExternalMetricSource、PodsMetricSource 与 ObjectMetricSource 渲染`
- choice：`externalMetricSource`/`podsMetricSource` 输出 `metric`、`target`，`objectMetricSource` 输出 `describedObject`、`metric`、`target`；`metric` 为 map 委托 `metricIdentifier`，`describedObject` 与 `target` 由调用方分派 map/string 后委托对应模板并做一次 YAML 保护。
- rationale：三类来源共享 MetricIdentifier/MetricTarget 契约，引用与目标归一化遵循既有调用方多类型字段规整规则。

### Decision: 规则治理与注释契约

- requirements：适用工程规则（规则治理、模板注释）
- choice：`helm-templates.md` 保留规则增改合并、base 能力提升门槛与注释精简条款，helper 条款恢复为原有「只被一处调用的处理不得抽成独立命名模板或可变参数结构」；`template-snippets.md` 保留命名模板注释精简说明与反例。
- rationale：撤回与既有规则冲突的 helper 扩张表述，消除条款堆叠与逐条照做的实现流程。

### Decision: 设计粒度

- requirements：适用工程规则（设计粒度、依赖契约）
- choice：`designs.md` 要求 Decision 只写类型、异常边界与关键取舍，单 Decision 的 `choice` 不超过 240 字符且 `rationale` 不超过 120 字符；删除多形态字段归一化 helper 的独立依赖与 define 名要求。
- rationale：避免 design 成为伪代码导致 `/opsx:code` 照抄；helper 抽取遵循既有规则而非机械门槛。

### Decision: /opsx:code 只负责编写代码

- requirements：适用工程规则（代码动作职责）
- choice：`openspec/commands/code.md` 仅保留代码编写与实施 task checkbox 更新职责，移除写后静态检查、机械核对与检查结果报告；`rules/helm-templates.md` 与 `rules/tasks.md` 同步移除 `/opsx:code` 静态检查要求。
- rationale：写后静态检查耗时过长；`/opsx:code` 只负责编写代码，不再承担检查。

## 依赖契约

### Dependency: `base.get`

- availability：existing
- source：`templates/base/_get.tpl`
- operation：consume
- input：`list [上下文 map, 点分路径 string, (dict "required" <bool> "allowEmpty" <bool>)]`
- output：可被 `fromYaml`/`fromYamlArray` 解析的 YAML 文本；可选路径缺失、`null` 或空字符串时为空输出；必填或 `allowEmpty=false` 时按依赖契约中断
- ownership：依赖层负责多层取值、别名识别、必填与显式空字符串校验；本层负责字段语义、分支选择与输出

### Dependency: `base.field`

- availability：existing
- source：`templates/base/_field.tpl`
- operation：consume
- input：`list [字段名, 值, 渲染模板或 quote, (允许值列表)]`
- output：字段 YAML 片段；渲染结果为空时不输出；非法渲染模板或枚举值中断
- ownership：依赖层负责统一字段序列化、引号与枚举门禁；本层负责取值、校验与字段生效判断

### Dependency: `base.string.normalize`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`base.get` 返回的 YAML 标量文本或等价标量文本
- output：解码后的 string；空输入或 `null` 返回空字符串；非法标量或非 string 中断
- ownership：依赖层负责 YAML 标量解码与 string 类型门禁；本层负责 `trim`、判空与后续校验

### Dependency: `base.string.enum`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`list [已 trim 的待归一化 string, 允许值列表]`
- output：允许值列表中的官方拼写；未命中或参数非法中断
- ownership：依赖层负责大小写不敏感枚举归一化；本层提供允许值列表并交 `base.field` 终检

### Dependency: `base.isFromYamlError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`fromYaml` 返回值
- output：布尔字符串 `"true"` 或 `"false"`
- ownership：依赖层识别 Helm 的 `fromYaml` 错误形态；本层负责错误分支与失败消息

### Dependency: `base.isFromYamlArrayError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`fromYamlArray` 返回值
- output：布尔字符串 `"true"` 或 `"false"`
- ownership：依赖层识别 Helm 的 `fromYamlArray` 错误形态；本层负责数组类型失败消息

### Dependency: `base.map`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：map
- output：序列化 YAML 文本；非 map 中断
- ownership：依赖层负责 map 类型门禁、数字归一化与序列化；本层负责输出前的解析错误与空结果判断

### Dependency: `base.slice`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：slice
- output：序列化 YAML 文本；非 slice 中断
- ownership：依赖层负责 slice 类型门禁、数字归一化与序列化；本层负责元素收集、清洗与去重

### Dependency: `base.scalar`

- availability：existing
- source：`templates/base/_scalar.tpl`
- operation：consume
- input：YAML 标量文本 string
- output：含 `kind` 与 `value` 的 map；map、list 或非法标量中断
- ownership：依赖层负责 YAML 标量解码与类型分类；本层负责空值跳过、类型拒绝与字段语义判断

### Dependency: `base.scalar.int`

- availability：existing
- source：`templates/base/_scalar.tpl`
- operation：consume
- input：`base.get` 返回的 YAML 标量文本，允许 quoted 形态
- output：归一化十进制整数字符串；非整数文本、空白文本、小数或非法类型中断
- ownership：依赖层负责标量解码与 `base.int` 整数门禁；本层负责字段范围与显式 0 语义

### Dependency: `base.int`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：`int`、`int64`、无小数 `float64` 或无符号十进制整数字符串
- output：十进制整数文本；非法输入中断
- ownership：依赖层负责整数类型门禁与文本化；本层传入已解析并校验范围的整数作为 `base.field` 渲染器

### Dependency: `base.int.range`

- availability：existing
- source：`templates/base/_validate.tpl`
- operation：consume
- input：`list [数值, 最小值, (最大值)]`
- output：校验通过的数值；越界中断
- ownership：依赖层负责数值闭区间检查；本层提供字段范围

### Dependency: `base.rawString`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：string
- output：原样 string；非 string 中断
- ownership：依赖层负责保留原文；本层负责 `base.field` 渲染器选择与已校验值传递

### Dependency: `base.env`

- availability：existing
- source：`templates/base/_env.tpl`
- operation：update
- input：`include "base.env" ""`；经 `fromYaml` 恢复常量 Map
- output：常量 Map；新增 `K8S.QUANTITY_GENERIC` 与 `K8S.HORIZONTAL_POD_AUTOSCALER` 分组六个正则常量
- ownership：依赖层负责集中常量结构与 YAML 转义；本层只读取目标键传入正则函数，不内联表达式

### Dependency: `base.quantity.generic`

- availability：existing
- source：`templates/base/_k8s.tpl`
- operation：remove
- input：无
- output：移除该特化能力及 `base.quantity` 的 `generic` 分派，恢复四类分派
- ownership：本 change 移除此前新增的 base 特化，通用 Quantity 校验改由 `definitions.quantity` 承载

### Dependency: `definitions.objectMeta`

- availability：existing
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：consume
- input：含 `_kind`/`_rkind` 及 ObjectMeta 字段的上下文 map
- output：metadata 字段 YAML 片段；名称、标签、注解非法时中断；`HorizontalPodAutoscaler` 为命名空间级资源，保留 `namespace`
- ownership：依赖层负责名称、标签、注解与 namespace 渲染；本层负责顶层身份键设置、metadata 外层渲染与 `name` 存在性检查

### Dependency: `definitions.labelSelector`

- availability：existing
- source：`templates/api-resources/Definitions/_LabelSelector.tpl`
- operation：consume
- input：非空 LabelSelector map
- output：`matchLabels`/`matchExpressions` 字段片段；`matchLabels` 缺失或为空时中断
- ownership：依赖层负责选择器结构校验与渲染；本层仅在 `metricIdentifier.selector` 非空时委托并在空 map 时短路省略

### Dependency: `definitions.quantity`

- availability：unavailable
- source：无
- operation：add
- input：YAML 标量文本 string
- output：去除首尾空白后的 Quantity 原文本；`invalid`、`bool`、空文本或不匹配 `K8S.QUANTITY_GENERIC` 时以 `[definitions.quantity]` 前缀中断
- ownership：本 change 在 Definitions 新增该 helper，负责通用 Quantity 标量分类、语法校验与文本保留；不进行 canonical form、单位换算或前导零折叠

### Dependency: `definitions.crossVersionObjectReference`

- availability：unavailable
- source：无
- operation：add
- input：含必填 `kind`、`name` 及可选 `apiVersion` 的上下文 map
- output：按 `apiVersion`、`kind`、`name` 顺序的 YAML 字段片段；必填缺失或类型非法时中断
- ownership：本 change 新增该模板，负责引用字段 string 归一化、非空校验与渲染；map/string 形态分派与 `<name> <kind> [apiVersion]` 简写解析由调用方负责

### Dependency: `definitions.metricTarget`

- availability：unavailable
- source：无
- operation：add
- input：已归一化的 MetricTarget map，含必填 `type` 与对应目标字段
- output：按官方顺序输出的 YAML 字段片段；类型与目标字段不匹配或值非法时中断
- ownership：本 change 新增该模板，负责类型归一化、目标字段互斥与对应校验、Quantity 字段委托；string 简写解析由调用方负责

### Dependency: `definitions.metricIdentifier`

- availability：unavailable
- source：无
- operation：add
- input：上下文 map，含必填非空 `name` 及可选 `selector` map
- output：按 `name`、`selector` 顺序的 YAML 字段片段；空 selector 省略；name 缺失或 selector 非 map 时中断
- ownership：本 change 新增该模板，负责 name 校验、selector 空 map 短路与 `definitions.labelSelector` 委托

### Dependency: `definitions.containerResourceMetricSource`

- availability：unavailable
- source：无
- operation：add
- input：上下文 map，含必填非空 `container`、`name` 及 map/string `target`
- output：按 `container`、`name`、`target` 顺序的 YAML 字段片段；必填缺失或 target 非法时中断
- ownership：本 change 新增该模板，负责三个字段的校验；`target` 的 map/string 分派与一次 YAML 保护由调用方负责，子模板委托 `definitions.metricTarget`

### Dependency: `definitions.externalMetricSource`

- availability：unavailable
- source：无
- operation：add
- input：上下文 map，含必填 map `metric` 及 map/string `target`
- output：按 `metric`、`target` 顺序的 YAML 字段片段；必填缺失、metric 非 map 或子模板失败时中断
- ownership：本 change 新增该模板，负责 metric 的 MetricIdentifier 委托；`target` 的 map/string 分派与一次 YAML 保护由调用方负责，子模板委托 `definitions.metricTarget`

### Dependency: `definitions.objectMetricSource`

- availability：unavailable
- source：无
- operation：add
- input：上下文 map，含必填 map/string `describedObject`、必填 map `metric` 及 map/string `target`
- output：按 `describedObject`、`metric`、`target` 顺序的 YAML 字段片段；必填缺失、类型非法或子模板失败时中断
- ownership：本 change 新增该模板，负责 metric 的 MetricIdentifier 委托；`describedObject` 与 `target` 的 map/string 分派、引用简写解析与一次 YAML 保护由调用方负责，子模板分别委托 `definitions.crossVersionObjectReference` 与 `definitions.metricTarget`

### Dependency: `definitions.podsMetricSource`

- availability：unavailable
- source：无
- operation：add
- input：上下文 map，含必填 map `metric` 及 map/string `target`
- output：按 `metric`、`target` 顺序的 YAML 字段片段；必填缺失、metric 非 map 或子模板失败时中断
- ownership：本 change 新增该模板，负责 metric 的 MetricIdentifier 委托；`target` 的 map/string 分派与一次 YAML 保护由调用方负责，子模板委托 `definitions.metricTarget`

### Dependency: `definitions.resourceMetricSource`

- availability：unavailable
- source：无
- operation：add
- input：上下文 map，含必填非空 `name` 及 map/string `target`
- output：按 `name`、`target` 顺序的 YAML 字段片段；必填缺失或 target 非法时中断
- ownership：本 change 新增该模板，负责 name 校验；`target` 的 map/string 分派与一次 YAML 保护由调用方负责，子模板委托 `definitions.metricTarget`

### Dependency: `definitions.horizontalPodAutoscalerBehavior`

- availability：unavailable
- source：无
- operation：add
- input：上下文 map，可含 `scaleDown`、`scaleUp`（map 或 string）
- output：按 `scaleDown`、`scaleUp` 顺序的 YAML 字段片段；无有效字段时为空内容；非法输入中断
- ownership：本 change 新增该模板，负责两字段归一化、字符串简写解析与 `definitions.hpaScalingRules` 委托

### Dependency: `definitions.hpaScalingRules`

- availability：unavailable
- source：无
- operation：add
- input：上下文 map，含必填 `policies`（map/string 混合数组）及可选 `selectPolicy`、`stabilizationWindowSeconds`、`tolerance`
- output：按官方顺序的 YAML 字段片段；必填或清洗后 policies 为空时中断
- ownership：本 change 新增该模板，负责 policies 元素归一化、回收去重去空、可选字段校验与 `definitions.quantity` 委托

### Dependency: `definitions.hpaScalingPolicy`

- availability：unavailable
- source：无
- operation：add
- input：上下文 map，含必填 `periodSeconds`、`type`、`value`
- output：按 `periodSeconds`、`type`、`value` 顺序的 YAML 字段片段；缺失、越界或枚举非法时中断
- ownership：本 change 新增该模板，负责必填字段读取、枚举归一化与数值范围校验

### Dependency: `definitions.metricSpec`

- availability：unavailable
- source：无
- operation：add
- input：上下文 map，含必填 `type` 及互斥必填的来源字段
- output：先对应来源字段后 `type` 的 YAML 字段片段；类型与来源不匹配、缺失或子模板失败时中断
- ownership：本 change 新增该模板，负责 type 归一化、来源互斥与对应映射、资源简写解析及子模板委托

## 代码边界

### `openspec/rules/helm-templates.md`

- access：write
- operations：update `## 设计原则`、`## 简化与改动边界`、`## 分层与依赖`、`## 模板定义与注释`、`## 安全与验证` 的规则条款
- writable-scopes：保留规则增改合并条款；将 helper 条款恢复为原有「只被一处调用的处理不得抽成独立命名模板或可变参数结构」；保留 base 能力提升门槛与 base 新增能力 `add`/`unavailable`/`source: 无` 标注要求；保留契约与字段注释精简约束；将 `/opsx:code` 条款改为只负责编写代码并移除静态检查要求；不改动其他章节

### `openspec/references/template-snippets.md`

- access：write
- operations：update `## 命名模板注释` 的说明与示例
- writable-scopes：`## 命名模板注释` 节内关于整体契约与字段注释的精简说明及反例；不改动其他章节

### `openspec/rules/designs.md`

- access：write
- operations：update `## 设计决策` 与 `## 设计闭包` 的规则条款
- writable-scopes：保留 Decision 只写类型/异常边界与关键取舍、`choice` 不超过 240 字符且 `rationale` 不超过 120 字符的约束；移除多形态字段归一化 helper 的依赖声明与 tasks define 名要求；不改动其他章节

### `openspec/commands/code.md`

- access：write
- operations：update `## 职责` 与 `## 输出` 中的代码动作职责与静态检查条款
- writable-scopes：移除写后静态检查、机械核对与检查结果报告，仅保留代码编写与实施 task checkbox 更新；不改动其他章节

### `openspec/rules/tasks.md`

- access：write
- operations：update `## 任务闭包` 中 `/opsx:code` 勾选实施 task 的条件
- writable-scopes：移除 `/opsx:code` 的静态检查要求，仅保留已生成代码结果条件；不改动其他章节

### `templates/base/_env.tpl`

- access：write
- operations：update `K8S` 常量区，新增 `QUANTITY_GENERIC` 与 `HORIZONTAL_POD_AUTOSCALER` 分组常量及其注释
- writable-scopes：`K8S` 下 `QUANTITY_GENERIC`、`HORIZONTAL_POD_AUTOSCALER.CROSS_VERSION_OBJECT_REFERENCE`、`SCALING_RULES`、`SCALING_POLICY`、`METRIC_TARGET`、`METRIC_SPEC_RESOURCE`、`METRIC_SPEC_CONTAINER_RESOURCE` 键及紧邻注释；不修改既有键

### `templates/base/_k8s.tpl`

- access：write
- operations：update `define "base.quantity"` 恢复四类分派与契约注释；remove `define "base.quantity.generic"` 及其契约注释
- writable-scopes：`base.quantity` 的类别分派、允许类别消息与注释；`base.quantity.generic` 整个 define 及紧邻注释；不修改其他 Quantity 子能力

### `openspec/references/core-capabilities.md`

- access：write
- operations：update `## YAML 标量归一化` 的 Quantity 条目，移除 `generic` 类别与 `base.quantity.generic` 契约
- writable-scopes：`## YAML 标量归一化` 中 Quantity 条目对应行；恢复仅描述现有四类与 `base.quantity.ge` 的内容

### `templates/api-resources/Definitions/_Quantity.tpl`

- access：write
- operations：add `definitions.quantity`
- writable-scopes：新文件整体契约注释与 `define "definitions.quantity"` 全部内容

### `templates/api-resources/Autoscaling/_HorizontalPodAutoscaler.tpl`

- access：write
- operations：add `autoscaling.horizontalPodAutoscaler` 并按精简契约注释编写
- writable-scopes：新文件整体契约注释与 `define "autoscaling.horizontalPodAutoscaler"` 全部内容

### `templates/api-resources/Autoscaling/_HorizontalPodAutoscalerSpec.tpl`

- access：write
- operations：add/update `autoscaling.horizontalPodAutoscalerSpec`，`behavior` 归一化，`scaleTargetRef` 在调用方完成 map/string 简写解析后委托 `definitions.crossVersionObjectReference`，按精简契约注释编写
- writable-scopes：新文件整体契约注释与 `define "autoscaling.horizontalPodAutoscalerSpec"` 全部内容

### `templates/api-resources/Definitions/_CrossVersionObjectReference.tpl`

- access：write
- operations：add `definitions.crossVersionObjectReference`（不含 resolve），按精简契约注释编写
- writable-scopes：新文件整体契约注释与 `define "definitions.crossVersionObjectReference"` 全部内容

### `templates/api-resources/Definitions/_MetricTarget.tpl`

- access：write
- operations：add `definitions.metricTarget`（不含 resolve，仅接受已归一化 map），Quantity 字段委托 `definitions.quantity`，按精简契约注释编写
- writable-scopes：新文件整体契约注释与 `define "definitions.metricTarget"` 全部内容

### `templates/api-resources/Definitions/_MetricIdentifier.tpl`

- access：write
- operations：add `definitions.metricIdentifier`，按精简契约注释编写
- writable-scopes：新文件整体契约注释与 `define "definitions.metricIdentifier"` 全部内容

### `templates/api-resources/Definitions/_ResourceMetricSource.tpl`

- access：write
- operations：add `definitions.resourceMetricSource`，`target` 在调用方分派 map/string 后委托 `definitions.metricTarget`，按精简契约注释编写
- writable-scopes：新文件整体契约注释与 `define "definitions.resourceMetricSource"` 全部内容

### `templates/api-resources/Definitions/_ContainerResourceMetricSource.tpl`

- access：write
- operations：add `definitions.containerResourceMetricSource`，`target` 在调用方分派 map/string 后委托 `definitions.metricTarget`，按精简契约注释编写
- writable-scopes：新文件整体契约注释与 `define "definitions.containerResourceMetricSource"` 全部内容

### `templates/api-resources/Definitions/_ExternalMetricSource.tpl`

- access：write
- operations：add `definitions.externalMetricSource`，`target` 在调用方分派 map/string 后委托 `definitions.metricTarget`，按精简契约注释编写
- writable-scopes：新文件整体契约注释与 `define "definitions.externalMetricSource"` 全部内容

### `templates/api-resources/Definitions/_PodsMetricSource.tpl`

- access：write
- operations：add `definitions.podsMetricSource`，`target` 在调用方分派 map/string 后委托 `definitions.metricTarget`，按精简契约注释编写
- writable-scopes：新文件整体契约注释与 `define "definitions.podsMetricSource"` 全部内容

### `templates/api-resources/Definitions/_ObjectMetricSource.tpl`

- access：write
- operations：add `definitions.objectMetricSource`，`describedObject` 在调用方解析 map/简写并委托 `definitions.crossVersionObjectReference`，`target` 在调用方分派 map/string 后委托 `definitions.metricTarget`，按精简契约注释编写
- writable-scopes：新文件整体契约注释与 `define "definitions.objectMetricSource"` 全部内容

### `templates/api-resources/Definitions/_HPAScalingPolicy.tpl`

- access：write
- operations：add `definitions.hpaScalingPolicy`，按精简契约注释编写
- writable-scopes：新文件整体契约注释与 `define "definitions.hpaScalingPolicy"` 全部内容

### `templates/api-resources/Definitions/_HPAScalingRules.tpl`

- access：write
- operations：add `definitions.hpaScalingRules`，`tolerance` 委托 `definitions.quantity`，按精简契约注释编写
- writable-scopes：新文件整体契约注释与 `define "definitions.hpaScalingRules"` 全部内容

### `templates/api-resources/Definitions/_HorizontalPodAutoscalerBehavior.tpl`

- access：write
- operations：add `definitions.horizontalPodAutoscalerBehavior`，按精简契约注释编写
- writable-scopes：新文件整体契约注释与 `define "definitions.horizontalPodAutoscalerBehavior"` 全部内容

### `templates/api-resources/Definitions/_MetricSpec.tpl`

- access：write
- operations：add `definitions.metricSpec`，按精简契约注释编写
- writable-scopes：新文件整体契约注释与 `define "definitions.metricSpec"` 全部内容

### `templates/base/_get.tpl`

- access：read
- operations：consume `base.get` 的取值、必填、显式空值、类型与返回边界

### `templates/base/_field.tpl`

- access：read
- operations：consume `base.field` 的键值渲染、引号、枚举门禁与 `base.map`/`base.slice`/`base.rawString` 分派契约

### `templates/base/_convert.tpl`

- access：read
- operations：consume `base.string.normalize`、`base.string.enum`、`base.isFromYamlError`、`base.isFromYamlArrayError` 与 `base.rawString` 契约

### `templates/base/_types.tpl`

- access：read
- operations：consume `base.map`、`base.slice` 与 `base.int` 的类型门禁与序列化契约

### `templates/base/_validate.tpl`

- access：read
- operations：consume `base.int.range` 的闭区间校验契约

### `templates/base/_scalar.tpl`

- access：read
- operations：consume `base.scalar`、`base.scalar.int` 的标量解码、类型分类与整数归一化契约

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：read
- operations：consume `definitions.objectMeta` 的 metadata 渲染、名称校验与命名空间级 `namespace` 输出契约

### `templates/api-resources/Definitions/_LabelSelector.tpl`

- access：read
- operations：consume `definitions.labelSelector` 的 `matchLabels` 必填语义与选择器渲染契约

## 验证设计

- 最小有效输入：在 `/tmp/sd-kube-chart/` 新建最小 application Chart，加载本次新增与更新模板及真实依赖（`templates/base/*`、`definitions/_ObjectMeta.tpl`、`definitions/_LabelSelector.tpl`），实际执行 `helm template` 渲染最小 HPA 与各 definition 最小有效结构，验证固定身份、字段顺序及不输出 `status` 与 `---`。
- 较完整有效输入：同一隔离 Chart 渲染含 `behavior`、`metrics` 五类来源、显式 `minReplicas: 0`、重复与空项、枚举与大小写归一化的完整输入，验证官方字段顺序、去重去空与省略语义。
- 边界与正则矩阵：同一隔离 Chart 通过真实 `base.env`、`definitions.quantity` 与各定义模板验证全部新增正则、可选捕获为空、非法类型与数值边界，以及 Quantity 原文本保留结果。
- 关键失败输入（顶层、Spec、Behavior、Scaling）：同一隔离 Chart 验证顶层、Spec、Behavior、Scaling 的缺失、类型、范围、枚举、互斥、简写与括号为空等失败场景均非零退出。
- 关键失败输入（Metric 与数量类型）：同一隔离 Chart 验证 MetricSpec、MetricTarget、MetricIdentifier、各 metric source 与 Quantity 的失败场景均非零退出。
- 真实依赖与静态一致性：确认上述场景使用真实 `templates/base/*` 与 Definitions 模板；静态核对 `base.quantity` 与 `base.quantity.generic` 已移除 `generic` 分派、`openspec/references/core-capabilities.md` 同步无 generic、`definitions.quantity` 位于 Definitions、`definitions.crossVersionObjectReference` 与 `definitions.metricTarget` 无 resolve define；规则文件包含本轮治理条款且 `/opsx:code` 只负责编写代码；不替代完整 Chart 发布检查或 `/opsx:ck:publish`。
