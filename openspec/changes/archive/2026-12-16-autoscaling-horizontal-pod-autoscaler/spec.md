---
updated_at: "2026-12-16T14:19:52Z"
---

# HorizontalPodAutoscaler 模板规格

## Purpose

为 Kubernetes `autoscaling/v2` `HorizontalPodAutoscaler` 提供顶层资源模板，以及 `spec`、扩缩容行为、指标来源与通用 Quantity 校验所需的共享结构模板。

## ADDED Requirements

### Requirement: HorizontalPodAutoscaler 顶层资源渲染

系统 MUST 提供顶层模板 `autoscaling.horizontalPodAutoscaler`，按 `apiVersion`、`kind`、`metadata`、`spec` 顺序输出单个 `autoscaling/v2` `HorizontalPodAutoscaler` YAML 资源，且 MUST NOT 输出文档分隔符 `---`。`apiVersion` MUST 固定为 `autoscaling/v2`，`kind` MUST 固定为 `HorizontalPodAutoscaler`；输入中的 `apiVersion` 与 `kind` MUST NOT 影响输出值。

系统 MUST 以当前上下文 `.` 委托 `definitions.objectMeta` 渲染必填的 `metadata`，并 MUST 校验其返回值为非空合法 map 且包含 `name`；`metadata` 其他字段行为 MUST 沿用 `definitions.objectMeta`，且 MUST 保持命名空间级资源的 `namespace` 输出行为。`metadata` 缺失、`name` 缺失、返回空内容、非法 YAML 或非 map 时 MUST 中断渲染。

系统 MUST 以当前上下文 `.` 委托 `autoscaling.horizontalPodAutoscalerSpec` 渲染必填的 `spec`，并 MUST 校验其返回值为非空合法 map；`spec` 缺失、返回空内容或非法 YAML 时 MUST 中断渲染。

系统 MUST NOT 读取、校验或输出 `status`；输入包含 `status` 时 MUST 静默忽略。除上述字段及其透传目标消费的字段外的未知顶层键 MUST 静默忽略。

#### Scenario: 最小有效输入

- **WHEN** 输入包含有效 `name`、`maxReplicas` 与 `scaleTargetRef`
- **THEN** 输出依次包含 `apiVersion: "autoscaling/v2"`、`kind: "HorizontalPodAutoscaler"`、`metadata` 与 `spec`，且不包含 `status` 与 `---`

#### Scenario: 固定身份不受输入影响

- **WHEN** 输入包含自定义 `apiVersion: "v1"` 与 `kind: "Other"` 以及合法 `name`、`maxReplicas` 与 `scaleTargetRef`
- **THEN** 输出仍为 `apiVersion: "autoscaling/v2"` 与 `kind: "HorizontalPodAutoscaler"`

#### Scenario: 忽略 status 与未知键

- **WHEN** 输入包含任意 `status` 与未定义顶层键
- **THEN** 输出不包含 `status` 与未知键，且不因这些内容中断

#### Scenario: 命名空间资源 metadata

- **WHEN** 输入包含有效 `name` 与 `namespace`
- **THEN** `metadata` 按 `definitions.objectMeta` 规则输出 `name` 与 `namespace`

#### Scenario: metadata 无效

- **WHEN** `definitions.objectMeta` 返回空内容或非法 YAML，或返回的 `metadata` 不包含 `name`，或 `name` 缺失
- **THEN** 渲染中断

#### Scenario: spec 无效或缺失

- **WHEN** `autoscaling.horizontalPodAutoscalerSpec` 返回空内容或非法 YAML，或 `spec` 所需必填字段缺失
- **THEN** 渲染中断

### Requirement: HorizontalPodAutoscalerSpec 字段顺序与可选字段

系统 MUST 提供 `autoscaling.horizontalPodAutoscalerSpec`，按 `behavior`、`maxReplicas`、`metrics`、`minReplicas`、`scaleTargetRef` 的官方字段顺序输出已生效字段；未定义的输入字段 MUST 静默忽略，且 MUST NOT 输出 `spec` 父键或 `status`。

`behavior` MUST 为可选 map：缺失、`null` 或空 map 时 MUST 省略且 MUST NOT 失败；非 map 时 MUST 中断。非空 map MUST 委托 `definitions.horizontalPodAutoscalerBehavior` 渲染；子模板返回空内容时 MUST 省略 `behavior` 且 MUST NOT 失败，返回非法 YAML 或自身失败时 MUST 中断。

`metrics` MUST 为可选 `MetricSpec` 数组：缺失、`null`、空数组或清洗后为空时 MUST 省略且 MUST NOT 失败；非数组时 MUST 中断。元素 MUST 为 map 或 `null`；`null`、空 map 及渲染结果为空内容 MUST 作为空项丢弃；其他非 map 元素 MUST 中断。每个有效 map 元素 MUST 委托 `definitions.metricSpec` 渲染；子模板返回非法 YAML 或自身失败时 MUST 中断。回收的有效结果 MUST 按渲染结果完全相等去重并保持首次出现顺序。

#### Scenario: 最小 spec 输出

- **WHEN** 仅提供 `maxReplicas` 与 `scaleTargetRef`
- **THEN** 输出仅包含 `maxReplicas` 与 `scaleTargetRef`，并按此顺序排列

#### Scenario: 完整字段按官方顺序输出

- **WHEN** 提供有效的 `behavior`、`maxReplicas`、`metrics`、`minReplicas` 与 `scaleTargetRef`
- **THEN** 输出依次包含 `behavior`、`maxReplicas`、`metrics`、`minReplicas` 与 `scaleTargetRef`

#### Scenario: behavior 为空省略

- **WHEN** `behavior` 缺失、为 `null` 或为空 map
- **THEN** 不输出 `behavior` 且渲染不失败

#### Scenario: behavior 无效

- **WHEN** `behavior` 为非 map 值，或 `definitions.horizontalPodAutoscalerBehavior` 返回非法 YAML 或失败
- **THEN** 渲染中断

#### Scenario: metrics 去重去空

- **WHEN** `metrics` 包含重复的完整 MetricSpec 对象，或包含 `null`、空 map，或子模板返回空内容
- **THEN** 重复结果只保留首次出现，空项被丢弃，其余按输入顺序输出

#### Scenario: metrics 全部为空时省略

- **WHEN** `metrics` 为空数组、仅包含 `null` 或空 map，或清洗后无有效项
- **THEN** 不输出 `metrics` 且渲染不失败

#### Scenario: metrics 类型非法

- **WHEN** `metrics` 非数组，或包含 map 与 `null` 以外的元素
- **THEN** 渲染中断

### Requirement: HorizontalPodAutoscalerSpec 数值约束

系统 MUST 将 `maxReplicas` 作为必填 integer 渲染，取值范围 MUST 为 `[1, 2147483647]`；缺失、`null`、空值、非整数、超出范围或类型非法时 MUST 中断渲染。

`minReplicas` MUST 为可选 integer，取值范围 MUST 为 `[0, 2147483647]`；显式 `0` MUST 渲染为 `minReplicas: 0`，缺失或 `null` 时 MUST 省略且 MUST NOT 失败；显式空字符串、仅空白字符串或非整数 MUST 中断渲染。提供 `minReplicas` 时，其值 MUST 小于或等于 `maxReplicas`，否则 MUST 中断渲染；未提供 `minReplicas` 时 MUST NOT 与 `maxReplicas` 比较，且 MUST NOT 注入 API 默认值。

整数字段 MUST 接受整数、无小数整数浮点与无符号十进制整数字符串，MUST NOT 截断小数或接受小数文本。

#### Scenario: minReplicas 显式 0

- **WHEN** `maxReplicas` 为 `3` 且 `minReplicas` 为 `0` 或字符串 `"0"`
- **THEN** 输出 `minReplicas: 0`

#### Scenario: minReplicas 合法范围

- **WHEN** `maxReplicas` 为 `3` 且 `minReplicas` 为 `3`
- **THEN** 输出 `minReplicas: 3` 且渲染成功

#### Scenario: minReplicas 超过 maxReplicas

- **WHEN** `maxReplicas` 为 `3` 且 `minReplicas` 为 `4`
- **THEN** 渲染中断

#### Scenario: minReplicas 未提供

- **WHEN** `maxReplicas` 为 `3` 且 `minReplicas` 缺失或为 `null`
- **THEN** 输出不包含 `minReplicas` 且渲染不失败

#### Scenario: maxReplicas 非法

- **WHEN** `maxReplicas` 缺失、为 `0`、负数、`2147483648`、小数或非整数类型
- **THEN** 渲染中断

#### Scenario: minReplicas 非法

- **WHEN** `minReplicas` 为负数、`2147483648`、小数、显式空字符串或仅空白字符串
- **THEN** 渲染中断

### Requirement: HorizontalPodAutoscalerSpec scaleTargetRef 归一化

系统 MUST 将 `scaleTargetRef` 作为必填 `CrossVersionObjectReference` 渲染，支持原生 map 或 string 简写。

string 简写 MUST 在去除首尾空白后匹配 `<name> <kind> [apiVersion]`：段间分隔符 MUST 为一个或多个空格或逗号且可混用；`name` 与 `kind` 必填非空，`apiVersion` 可选且缺失时 MUST NOT 输出；段数为 1 或超过 3、格式非法或为空时 MUST 中断。解析结果 MUST 委托 `definitions.crossVersionObjectReference` 渲染。

原生 map MUST 直接委托 `definitions.crossVersionObjectReference`；空 map、`null`、非 map 非 string 类型、子模板返回非法 YAML 或失败时 MUST 中断；`scaleTargetRef` 缺失或为空时 MUST 中断渲染。

#### Scenario: map 形式

- **WHEN** `scaleTargetRef` 为 `{apiVersion: "apps/v1", kind: "Deployment", name: "web"}`
- **THEN** 输出 `scaleTargetRef`，其下按 `apiVersion`、`kind`、`name` 顺序包含三个字段

#### Scenario: string 形式

- **WHEN** `scaleTargetRef` 为 `web Deployment apps/v1`、`web,Deployment,apps/v1` 或 `  web , Deployment , apps/v1  `
- **THEN** 渲染为包含 `apiVersion: "apps/v1"`、`kind: "Deployment"` 与 `name: "web"` 的 `scaleTargetRef`

#### Scenario: string 省略 apiVersion

- **WHEN** `scaleTargetRef` 为 `web Deployment`
- **THEN** 输出 `scaleTargetRef` 仅包含 `kind: "Deployment"` 与 `name: "web"`

#### Scenario: 格式或类型非法

- **WHEN** `scaleTargetRef` 为缺失、`null`、空 map、空字符串、只有 1 段或超过 3 段、字符串含非法段、数字、数组或布尔
- **THEN** 渲染中断

### Requirement: HorizontalPodAutoscalerBehavior 渲染与字符串简写

系统 MUST 提供 `definitions.horizontalPodAutoscalerBehavior`，按 `scaleDown`、`scaleUp` 顺序输出可选字段，不输出父键或其他字段；未定义键 MUST 静默忽略。

`scaleDown` 与 `scaleUp` 均 MUST 为可选，支持原生 map 或 string 简写。缺失、`null`、空 map、空字符串或仅空白字符串时 MUST 省略对应字段且 MUST NOT 失败；非 map 非 string 类型 MUST 中断。原生 map MUST 委托 `definitions.hpaScalingRules`；子模板返回非法 YAML 或自身失败时 MUST 中断；子模板返回空内容时 MUST 省略对应字段。

string 简写 MUST 在去除首尾空白后按 `<stabilizationWindowSeconds> <selectPolicy> [tolerance] policies (<type> <value> <periodSeconds>, ...)` 解析：`stabilizationWindowSeconds` 与 `selectPolicy` 必填，`tolerance` 可选；`policies` MUST 为大小写不敏感固定界定词；外层字段 MUST 支持空白、逗号或分号分隔；`policies` 后 MUST 跟随一对括号，括号内 MUST 以逗号划分 `policies` 数组元素且每个元素 MUST 以空格划分字段。括号内内容去除首尾空白与空元素后为空时 MUST 中断渲染。解析结果 MUST 构造为 `HPAScalingRules` 上下文并委托 `definitions.hpaScalingRules` 渲染；无法匹配格式时 MUST 中断。

#### Scenario: map 形式

- **WHEN** `scaleDown` 为 `{policies: [{type: "Pods", value: 4, periodSeconds: 60}]}` 且 `scaleUp` 缺失
- **THEN** 仅输出 `scaleDown`，其下包含对应策略字段

#### Scenario: string 形式含 tolerance

- **WHEN** `scaleDown` 为 `300 Min 0.01 policies (Pods 4 60, Percent 10 60)`
- **THEN** 输出 `scaleDown`，包含 `policies` 数组、`selectPolicy: "Min"`、`stabilizationWindowSeconds: 300` 与 `tolerance: 0.01`

#### Scenario: string 形式不含 tolerance 与分隔符混用

- **WHEN** `scaleUp` 为 `0;MAX;policies (Pods 4 60, Percent 20 60)`
- **THEN** 输出 `scaleUp`，包含对应 `policies` 与 `selectPolicy: "Max"`，且不输出 `tolerance`

#### Scenario: 括号内无值

- **WHEN** string 简写的 `policies` 括号内为空、仅空白或去除空元素后为空
- **THEN** 渲染中断

#### Scenario: 格式非法或类型非法

- **WHEN** string 简写无法匹配完整格式，或 `scaleDown`/`scaleUp` 为数字、数组、布尔等非 map 非 string 类型
- **THEN** 渲染中断

### Requirement: HPAScalingRules 渲染与 policies 清洗

系统 MUST 提供 `definitions.hpaScalingRules`，按 `policies`、`selectPolicy`、`stabilizationWindowSeconds`、`tolerance` 顺序输出已生效字段，不输出父键或其他字段；未定义键 MUST 静默忽略。

`policies` MUST 为必填数组；缺失、`null`、非数组、空数组或清洗后为空时 MUST 中断渲染。元素可为原生 map 与 string 混合；`null`、空 map、空字符串或仅空白字符串 MUST 作为空项丢弃；既非 map 也非 string 的元素 MUST 中断。非空 string 元素 MUST 在去除首尾空白后匹配 `<type> <value> <periodSeconds>`，段间分隔符 MUST 为空格或逗号，`type` MUST 大小写不敏感匹配 `Pods` 或 `Percent`，格式非法时 MUST 中断；解析结果 MUST 归一化为 `HPAScalingPolicy` 上下文。每个有效元素 MUST 委托 `definitions.hpaScalingPolicy` 渲染；子模板返回非法 YAML 或自身失败时 MUST 中断；渲染结果为空内容 MUST 丢弃。回收结果 MUST 按渲染结果完全相等去重并保持首次出现顺序。

`selectPolicy` MUST 为可选 string，枚举 MUST 为 `Max`、`Min`、`Disabled`；匹配 MUST 大小写不敏感并输出官方拼写；缺失、`null`、空字符串或仅空白字符串时 MUST 省略，其他值 MUST 中断。

`stabilizationWindowSeconds` MUST 为可选 integer，取值范围 MUST 为 `[0, 3600]`；显式 `0` MUST 渲染，缺失或 `null` 时 MUST 省略，显式空字符串与仅空白字符串 MUST 中断，非整数或越界 MUST 中断。

`tolerance` MUST 为可选通用 Kubernetes Quantity；缺失、`null`、空字符串或仅空白字符串时 MUST 省略，其他非法语法或类型 MUST 中断。

#### Scenario: 最小有效规则

- **WHEN** 仅提供含 1 个有效元素的 `policies`
- **THEN** 输出仅包含 `policies`

#### Scenario: 完整字段顺序

- **WHEN** 提供有效 `policies`、`selectPolicy: "min"`、`stabilizationWindowSeconds: 0` 与 `tolerance: "5m"`
- **THEN** 输出依次包含 `policies`、`selectPolicy: "Min"`、`stabilizationWindowSeconds: 0` 与 `tolerance: 5m`

#### Scenario: policies 字符串与 map 混合及去重去空

- **WHEN** `policies` 包含字符串 `"pods 4 60"`、等价 map `{type: "Pods", value: 4, periodSeconds: 60}`、空 map `{}`、空字符串与 `null`
- **THEN** 空项被丢弃，等价策略去重后仅保留首次出现的一项

#### Scenario: policies 必填为空

- **WHEN** `policies` 缺失、为 `null`、不是数组、为空数组，或所有元素均为空项
- **THEN** 渲染中断

#### Scenario: policies 元素非法

- **WHEN** `policies` 含数字、布尔、数组元素，或字符串元素不符合 `<type> <value> <periodSeconds>`
- **THEN** 渲染中断

#### Scenario: 可选字段边界

- **WHEN** `selectPolicy` 为 `"DISABLED"`、`stabilizationWindowSeconds` 为 `3600` 且 `tolerance` 为 `1.5Gi`
- **THEN** 输出 `selectPolicy: "Disabled"`、`stabilizationWindowSeconds: 3600` 与 `tolerance: 1.5Gi`

#### Scenario: 可选字段非法

- **WHEN** `selectPolicy` 为其他值，`stabilizationWindowSeconds` 为 `-1`、`3601`、小数或空字符串，或 `tolerance` 为非法 Quantity 或非标量类型
- **THEN** 渲染中断

### Requirement: HPAScalingPolicy 渲染与校验

系统 MUST 提供 `definitions.hpaScalingPolicy`，按 `periodSeconds`、`type`、`value` 顺序输出必填字段，不输出父键或其他字段；未定义键 MUST 静默忽略。

`periodSeconds` MUST 为必填 integer，取值范围 MUST 为 `[1, 1800]`；`type` MUST 为必填 string，枚举 MUST 为 `Pods`、`Percent`，匹配 MUST 大小写不敏感并输出官方拼写；`value` MUST 为必填正整数 integer，取值范围 MUST 为 `[1, 2147483647]`。任一字段缺失、`null`、空值、类型非法、越界或不在枚举内时 MUST 中断渲染。整数字段 MUST 接受整数、无小数整数浮点与无符号十进制整数字符串，MUST NOT 截断小数或接受小数文本。

#### Scenario: 合法策略

- **WHEN** 输入为 `{periodSeconds: 60, type: "pods", value: 4}`
- **THEN** 按顺序输出 `periodSeconds: 60`、`type: "Pods"` 与 `value: 4`

#### Scenario: 边界值

- **WHEN** `periodSeconds` 为 `1800`、`type` 为 `"PERCENT"`、`value` 为 `2147483647`
- **THEN** 输出 `periodSeconds: 1800`、`type: "Percent"` 与 `value: 2147483647`

#### Scenario: 必填或枚举缺失

- **WHEN** 任一字段缺失或为 `null`，或 `type` 不属于 `Pods`、`Percent`
- **THEN** 渲染中断

#### Scenario: 数值范围非法

- **WHEN** `periodSeconds` 为 `0`、`1801`、负数或小数，或 `value` 为 `0`、负数、`2147483648` 或小数
- **THEN** 渲染中断

### Requirement: MetricSpec 渲染与 type 对应

系统 MUST 提供 `definitions.metricSpec`，按 `containerResource`、`external`、`object`、`pods`、`resource`、`type` 的官方字段顺序输出已生效字段，不输出父键或其他字段；未定义键 MUST 静默忽略。

`type` MUST 为必填 string，枚举 MUST 为 `ContainerResource`、`External`、`Object`、`Pods`、`Resource`；匹配 MUST 大小写不敏感并输出官方拼写。`type` 与来源字段 MUST 严格对应：`ContainerResource` 对应 `containerResource`，`External` 对应 `external`，`Object` 对应 `object`，`Pods` 对应 `pods`，`Resource` 对应 `resource`。`containerResource`、`external`、`object`、`pods`、`resource` MUST 互斥必填：必须恰好提供一个来源字段，且该字段 MUST 与 `type` 对应；未提供对应字段、提供了多个来源字段、提供了不匹配的来源字段或 `type` 非法时 MUST 中断渲染。字段是否提供按上下文规范键存在或同级非空别名判定，`null` MUST 视为已提供。

`resource` 与 `containerResource` MUST 支持原生 map 或 string 简写；`external`、`object` 与 `pods` MUST 只接受 map，非 map MUST 中断。原生 map MUST 直接委托对应 metric source 渲染；空 map、`null`、子模板返回非法 YAML、子模板失败或返回空内容时 MUST 中断。

`resource` string 简写 MUST 在去除首尾空白后匹配 `<name> target <type> <值>`：段间分隔符 MUST 为空格或逗号且可混用；`target` MUST 为大小写不敏感固定关键字且必须出现；`<type>` MUST 大小写不敏感匹配 `Utilization`、`Value`、`AverageValue`；`<值>` MUST 映射到对应 `MetricTarget` 字段。`containerResource` string 简写 MUST 在去除首尾空白后匹配 `<container> <name> <type> <值>`：分隔符与 `<type>` 规则同上，`<值>` MUST 映射到对应 `MetricTarget` 字段。简写格式非法、段缺失、段数超过要求或为空时 MUST 中断渲染。解析结果 MUST 分别委托 `definitions.resourceMetricSource` 与 `definitions.containerResourceMetricSource`。

#### Scenario: 五种来源类型输出顺序

- **WHEN** `type` 分别为 `ContainerResource`、`External`、`Object`、`Pods`、`Resource` 且提供对应来源字段
- **THEN** 输出先对应来源字段，再输出 `type`，且 `type` 为官方拼写

#### Scenario: 类型与来源不匹配或数量非法

- **WHEN** `type` 为 `Resource` 但只提供 `pods`，或同时提供 `resource` 与 `external`，或未提供任何来源字段，或来源字段为 `null`
- **THEN** 渲染中断

#### Scenario: resource string 简写

- **WHEN** `type` 为 `resource` 且 `resource` 为 `cpu target Utilization 80`、`cpu,Target,averagevalue,500m` 或 `  memory   target   Value   1Gi  `
- **THEN** 渲染成功并输出对应 `resource` 与 `type: "Resource"`

#### Scenario: containerResource string 简写

- **WHEN** `type` 为 `ContainerResource` 且 `containerResource` 为 `app cpu Utilization 70` 或 `app,memory,AverageValue,512Mi`
- **THEN** 渲染成功并输出包含 `container`、`name`、`target` 的 `containerResource` 与 `type: "ContainerResource"`

#### Scenario: resource 或 containerResource 格式非法

- **WHEN** `resource` string 缺少 `target` 关键字或段数不符，`containerResource` 段数不符或 `<type>` 非法，或字符串为空
- **THEN** 渲染中断

#### Scenario: 非资源来源不支持字符串

- **WHEN** `type` 为 `External`、`Object` 或 `Pods` 且对应来源字段为 string
- **THEN** 渲染中断

### Requirement: MetricTarget 渲染与类型对应

系统 MUST 提供 `definitions.metricTarget`，按 `averageUtilization`、`averageValue`、`type`、`value` 的官方字段顺序输出已生效字段，不输出父键或其他字段；未定义键 MUST 静默忽略。`definitions.metricTarget` MUST 只接受已归一化的 MetricTarget map 输入，MUST NOT 直接解析 string 简写；非 map 输入 MUST 中断渲染。

`type` MUST 为必填 string，枚举 MUST 为 `Utilization`、`Value`、`AverageValue`；匹配 MUST 大小写不敏感并输出官方拼写。`type` 与目标字段 MUST 严格对应：`Utilization` 对应 `averageUtilization`，`Value` 对应 `value`，`AverageValue` 对应 `averageValue`。对应字段 MUST 必填，其余两个字段 MUST NOT 出现；未提供对应字段、出现其他目标字段、对应字段为空或类型非法时 MUST 中断渲染。字段是否提供按上下文规范键存在或同级非空别名判定，`null` MUST 视为已提供。

`averageUtilization` MUST 为 integer，取值范围 MUST 为 `[0, 2147483647]`，显式 `0` MUST 渲染；`value` 与 `averageValue` MUST 按通用 Kubernetes Quantity 规则校验。

`target` 的 string 简写 MUST 由持有 `target` 的模板在委托 `definitions.metricTarget` 前解析：去除首尾空白后匹配 `<type> <值>`，段间分隔符 MUST 为空格或逗号且可混用；`<type>` MUST 大小写不敏感匹配 `Utilization`、`Value`、`AverageValue`；解析结果 MUST 映射到对应目标字段与官方 `type` 后委托 `definitions.metricTarget`。格式非法、为空、`<type>` 非法或非 map 非 string 类型 MUST 中断渲染。

#### Scenario: Utilization 顺序与显式 0

- **WHEN** 输入为 `{type: "utilization", averageUtilization: 0}`
- **THEN** 输出依次包含 `averageUtilization: 0` 与 `type: "Utilization"`

#### Scenario: AverageValue 顺序

- **WHEN** 输入为 `{type: "AverageValue", averageValue: "500m"}`
- **THEN** 输出依次包含 `averageValue: 500m` 与 `type: "AverageValue"`

#### Scenario: Value 顺序

- **WHEN** 输入为 `{type: "Value", value: "1Gi"}`
- **THEN** 输出依次包含 `type: "Value"` 与 `value: 1Gi`

#### Scenario: string 简写由调用方归一化

- **WHEN** 调用方将 `target` string `Value 1.5Gi`、`AverageValue,500m` 或 `  Utilization , 80  ` 解析为 MetricTarget map 后委托 `definitions.metricTarget`
- **THEN** 分别渲染为 `type: "Value"` 与 `value: 1.5Gi`、`type: "AverageValue"` 与 `averageValue: 500m`、`averageUtilization: 80` 与 `type: "Utilization"`

#### Scenario: 直接传入非 map 类型

- **WHEN** `definitions.metricTarget` 直接接收 string `Value 1.5Gi` 或其他非 map 类型
- **THEN** 渲染中断

#### Scenario: 类型与目标字段不匹配

- **WHEN** `type` 为 `Utilization` 但缺少 `averageUtilization`，或同时出现 `averageValue` 或 `value`，或 `type` 缺失，或 `type` 非法
- **THEN** 渲染中断

#### Scenario: 目标值非法

- **WHEN** `averageUtilization` 为负数、`2147483648`、小数、空字符串或非整数类型，或 `value`/`averageValue` 不是合法 Kubernetes Quantity
- **THEN** 渲染中断

### Requirement: 通用 Kubernetes Quantity 校验

系统 MUST 对 `definitions.metricTarget.averageValue`、`definitions.metricTarget.value`、`definitions.hpaScalingRules.tolerance` 以及 string 简写中映射到目标 Quantity 字段的数值，按 Kubernetes Quantity 官方序列化语法校验：可选符号 `+` 或 `-`；数值 MUST 为整数或最多 3 位小数的小数，允许 `<digits>.` 与 `.<digits>` 形式；可选后缀 MUST 为 binarySI 的 `Ki`、`Mi`、`Gi`、`Ti`、`Pi`、`Ei`，decimalSI 的 `m`、`k`、`M`、`G`、`T`、`P`、`E`，或 `e`/`E` 加可选符号与十进制整数组成的指数。输入 MUST 先按 YAML 标量语义解码并去除首尾空白后校验。

校验通过时 MUST 保留去除首尾空白后的文本，不进行 canonical form、单位换算或前导零折叠。空值、小数超过 3 位、未知或非法后缀（如 `1GiB`、`1e3Ki`）、不完整指数（如 `1e`、`1e+`）、含小数指数、布尔、map 与数组 MUST 中断渲染。

#### Scenario: 合法 Quantity

- **WHEN** 值为 `0`、`1`、`1.5`、`.5`、`1.`、`0.001`、`1m`、`500m`、`1k`、`1M`、`1Gi`、`1.5Gi`、`1e3`、`1E+3`、`1e-3`、`+1`、`-1` 或 `001`
- **THEN** 校验通过并按去除首尾空白后的原文本渲染

#### Scenario: 非法 Quantity

- **WHEN** 值为 `1.2345`、`.`、`1e`、`1e+`、`1e3.5`、`1e3Ki`、`1GiB`、`1gi`、`abc`、空字符串、布尔、map 或数组
- **THEN** 渲染中断

### Requirement: CrossVersionObjectReference 渲染

系统 MUST 提供 `definitions.crossVersionObjectReference`，按 `apiVersion`、`kind`、`name` 顺序输出已生效字段，不输出父键或其他字段；未定义键 MUST 静默忽略。`kind` 与 `name` MUST 为必填非空 string；`apiVersion` MUST 为可选 string，缺失、`null`、空字符串或仅空白字符串时 MUST 省略，非 string 时 MUST 中断；`kind` 或 `name` 缺失、`null`、为空或仅空白时 MUST 中断。

#### Scenario: 最小引用

- **WHEN** 输入为 `{kind: "Deployment", name: "web"}`
- **THEN** 按顺序输出 `kind: "Deployment"` 与 `name: "web"`，不输出 `apiVersion`

#### Scenario: 完整引用

- **WHEN** 输入为 `{apiVersion: "apps/v1", kind: "Deployment", name: "web"}`
- **THEN** 按顺序输出 `apiVersion: "apps/v1"`、`kind: "Deployment"` 与 `name: "web"`

#### Scenario: 必填缺失或类型非法

- **WHEN** `kind` 或 `name` 缺失、为空或非 string，或 `apiVersion` 为数字、布尔、数组或 map
- **THEN** 渲染中断

### Requirement: MetricIdentifier 渲染

系统 MUST 提供 `definitions.metricIdentifier`，按 `name`、`selector` 顺序输出已生效字段，不输出父键或其他字段；未定义键 MUST 静默忽略。`name` MUST 为必填非空 string，缺失、`null`、为空或仅空白时 MUST 中断。

`selector` MUST 为可选 map：缺失、`null` 或空 map `{}` 时 MUST 省略且 MUST NOT 失败；非 map 类型 MUST 中断；非空 map MUST 委托 `definitions.labelSelector` 渲染，子模板返回空内容时 MUST 省略 `selector`，返回非法 YAML 或自身失败时 MUST 中断。

#### Scenario: 仅 name

- **WHEN** 输入为 `{name: "cpu-usage"}` 或 `selector` 为 `null` 或 `{}`
- **THEN** 仅输出 `name`，不输出 `selector`

#### Scenario: 非空 selector

- **WHEN** 输入为 `{name: "requests-per-second", selector: {matchLabels: {app: "web"}}}`
- **THEN** 输出 `name` 与包含 `matchLabels` 的 `selector`

#### Scenario: name 缺失或 selector 类型非法

- **WHEN** `name` 缺失、为空或非 string，或 `selector` 为字符串、数字、布尔或数组
- **THEN** 渲染中断

### Requirement: ResourceMetricSource 与 ContainerResourceMetricSource 渲染

系统 MUST 提供 `definitions.resourceMetricSource`，按 `name`、`target` 顺序输出必填字段；`name` MUST 为非空 string，不限制为固定枚举；`target` MUST 接受原生 map 或 string 简写并委托 `definitions.metricTarget` 渲染。`definitions.containerResourceMetricSource` MUST 按 `container`、`name`、`target` 顺序输出必填字段；`container` 与 `name` MUST 为非空 string；`target` MUST 接受原生 map 或 string 简写并委托 `definitions.metricTarget` 渲染。两个模板 MUST NOT 输出父键或其他字段，未定义键 MUST 静默忽略。

任一必填字段缺失、`null`、为空、类型非法，或 `target` 为空 map、空字符串、格式非法、子模板失败或返回非法 YAML 时 MUST 中断渲染。

#### Scenario: ResourceMetricSource

- **WHEN** 输入为 `{name: "cpu", target: {type: "Utilization", averageUtilization: 80}}` 或 `{name: "cpu", target: "Utilization 80"}`
- **THEN** 输出按顺序包含 `name: "cpu"` 与 `target`，`target` 下包含 `averageUtilization: 80` 与 `type: "Utilization"`

#### Scenario: ContainerResourceMetricSource

- **WHEN** 输入为 `{container: "app", name: "memory", target: "AverageValue 512Mi"}`
- **THEN** 输出按顺序包含 `container: "app"`、`name: "memory"` 与 `target`，`target` 下包含 `averageValue` 与 `type: "AverageValue"`

#### Scenario: 必填或目标非法

- **WHEN** 任一必填字段缺失、为空或非 string，或 `target` 为空、类型非法或无法匹配 MetricTarget 规则
- **THEN** 渲染中断

### Requirement: ExternalMetricSource、PodsMetricSource 与 ObjectMetricSource 渲染

系统 MUST 提供 `definitions.externalMetricSource`，按 `metric`、`target` 顺序输出必填字段；`metric` MUST 委托 `definitions.metricIdentifier`，`target` MUST 接受原生 map 或 string 简写并在归一化后委托 `definitions.metricTarget`。

系统 MUST 提供 `definitions.podsMetricSource`，按 `metric`、`target` 顺序输出必填字段，委托关系与 `externalMetricSource` 相同。

系统 MUST 提供 `definitions.objectMetricSource`，按 `describedObject`、`metric`、`target` 顺序输出必填字段；`describedObject` MUST 接受原生 map 或 string 简写并委托 `definitions.crossVersionObjectReference`，`metric` MUST 委托 `definitions.metricIdentifier`，`target` MUST 接受原生 map 或 string 简写并在归一化后委托 `definitions.metricTarget`。

三个模板 MUST NOT 输出父键或其他字段，未定义键 MUST 静默忽略。任一必填字段缺失、`null`、为空、类型非法，或对应子模板返回非法 YAML、返回空内容或自身失败时 MUST 中断渲染。

`describedObject` string 简写 MUST 在去除首尾空白后匹配 `<name> <kind> [apiVersion]`，分隔符 MUST 为空格或逗号且可混用；`name` 与 `kind` 必填非空，`apiVersion` 可选且缺失时 MUST NOT 输出；格式或段数非法时 MUST 中断。

#### Scenario: ExternalMetricSource 与 PodsMetricSource

- **WHEN** 输入为 `{metric: {name: "queue_depth"}, target: "AverageValue 10"}` 的对应字段
- **THEN** 输出按 `metric`、`target` 顺序包含 MetricIdentifier 与 MetricTarget 字段片段

#### Scenario: ObjectMetricSource map 与 string 形式

- **WHEN** `describedObject` 为 `{kind: "Ingress", name: "web"}` 或 `web,Ingress,networking.k8s.io/v1`
- **THEN** 输出按 `describedObject`、`metric`、`target` 顺序包含对应字段，`describedObject` 按 `apiVersion`、`kind`、`name` 顺序输出

#### Scenario: 必填或引用非法

- **WHEN** 任一必填字段缺失、`null`、为空或类型非法，`metric` 为空 map，或 `describedObject` 的 string 段数非法或无法匹配格式
- **THEN** 渲染中断

## 非目标

- 不渲染 `status` 或任何状态字段。
- 不注入 Kubernetes API 默认值：`minReplicas` 缺失时不补 `1`，`behavior` 缺失时不生成默认扩缩容规则，`selectPolicy`、`stabilizationWindowSeconds`、`tolerance` 与 `metrics` 缺失时均不补默认值。
- 不校验 `scaleTargetRef`、`describedObject`、`selector` 或指标引用指向的对象是否真实存在，也不实现 Kubernetes API 服务器或 feature gate 的跨字段语义（如 `HPAScaleToZero`）。
- 不将 Quantity 转换为 canonical form，不做单位换算、数值范围截断或等价单位合并。
- 不实现上述明确列出的 string 简写格式以外的其他简写语法，也不为 `external`、`object`、`pods` 或 `metricSpec.type` 以外字段提供额外字符串形式。
- 不输出 `spec`、`metadata`、`target` 等父键以外的包装字段，不生成文档分隔符或组合多个独立资源。
