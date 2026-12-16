---
change-id: autoscaling-horizontal-pod-autoscaler
updated_at: "2026-12-16T14:19:52Z"
---

# HorizontalPodAutoscaler 模板

## 目标

- 创建顶层模板 `autoscaling.horizontalPodAutoscaler` 及其所需 definitions。

## 需求

- 字段类型、枚举值、校验和必填项按 Kubernetes 官方 API v1.36 文档补全。
- 顶层模板 `autoscaling.horizontalPodAutoscaler`：
  - `apiVersion` / `kind` 分别为 `autoscaling/v2` 与 `HorizontalPodAutoscaler`。
  - 除 `status` 外均必填；不渲染 `status`。
  - `metadata` 和 `spec` 均透传 `.`。
  - `autoscaling.horizontalPodAutoscalerSpec`：`maxReplicas` / `scaleTargetRef` 必填，其他字段可选；`maxReplicas` 最小值是 `1`；`minReplicas` 大于等于 `0`，显式 `0` 值要渲染，且上限不能超过 `maxReplicas`；`scaleTargetRef` 支持原生 map 和 string；`metrics` 回收的数据要去重、去空。
- `definitions.horizontalPodAutoscalerBehavior`：
  - `scaleDown` / `scaleUp` 均可选，接受原生 map 或抽象 string。
  - string 格式以及括号中无值时中断报错的约束见「期望输入格式」。
- `definitions.hpaScalingRules`：
  - `policies` 必填；`selectPolicy` / `stabilizationWindowSeconds` / `tolerance` 可选。
  - `stabilizationWindowSeconds` 大于等于 `0` 且小于等于 `3600`。
  - `selectPolicy` 枚举值为 `Max`、`Min`、`Disabled`。
  - `policies` 至少要有 1 个元素，接受原生 map 或抽象 string；数组元素可为原生 map 与抽象 string 混合。
  - `policies` 回收的数据要去重、去空，最终为空时中断。
- `definitions.hpaScalingPolicy`：
  - `periodSeconds` / `type` / `value` 必填。
  - `type` 枚举值为 `Pods`、`Percent`。
  - `periodSeconds` 大于 `0` 且小于或等于 `1800`。
  - `value` 大于 `0` 的正整数。
- `definitions.metricSpec`：
  - `type` 必填，枚举值为 `ContainerResource`、`External`、`Object`、`Pods`、`Resource`。
  - `type` 与来源字段严格对应：`ContainerResource`→`containerResource`，`External`→`external`，`Object`→`object`，`Pods`→`pods`，`Resource`→`resource`；不匹配时中断。
  - `containerResource` / `external` / `object` / `pods` / `resource` 互斥必填。
  - `resource` 接受原生 map 和抽象 string。
  - `containerResource` 接受原生 map 和抽象 string。
- `definitions.containerResourceMetricSource`：
  - `container` / `name` / `target` 必填；`target` 参考 `definitions.resourceMetricSource.target`。
- `definitions.metricTarget`：
  - `type` 必填，枚举值为 `Utilization`、`Value`、`AverageValue`。
  - `type` 与目标字段严格对应：`Utilization`→`averageUtilization`，`Value`→`value`，`AverageValue`→`averageValue`；对应字段必填，其余两个字段不得出现，不匹配时中断。
  - `averageUtilization` / `averageValue` / `value` 互斥必填。
  - 所有 metric source 的 `target` 支持原生 map 或抽象 string；string 简写由调用方解析为 map 后按 `definitions.metricTarget` 处理。
- `definitions.externalMetricSource`：`metric` / `target` 必填；`target` 参考 `definitions.resourceMetricSource.target`。
- `definitions.metricIdentifier`：
  - `name` 必填；`selector` 可选，接受 map 类型。
  - `selector` 缺失、`null` 或空 map 时省略；非空 map 委托 `definitions.labelSelector` 渲染。
- `definitions.objectMetricSource`：
  - `describedObject` / `metric` / `target` 必填；`target` 参考 `definitions.resourceMetricSource.target`。
  - `describedObject` 接受原生 map 或 string。
- `definitions.crossVersionObjectReference`：
  - `name` / `kind` 必填，`apiVersion` 可选；字段类型以官方文档为准。
- `definitions.podsMetricSource`：`metric` / `target` 必填；`target` 参考 `definitions.resourceMetricSource.target`。
- `definitions.resourceMetricSource`：
  - `name` / `target` 必填，无独立 `type` 字段；`target` 的 `type` 属于 `definitions.metricTarget`。
  - `target` 接受原生 map 或 string。
- `tolerance`、`definitions.metricTarget.averageValue` / `definitions.metricTarget.value` 以及 target 抽象 string 中 `Value` / `AverageValue` 的数值按 Kubernetes Quantity 处理：优先复用现有基础能力；无法复用时按官方 Kubernetes Quantity 序列化语法校验，支持小数、`m`、decimalSI/binarySI 与指数。

## 期望输入格式

- `autoscaling.horizontalPodAutoscalerSpec.scaleTargetRef`、`definitions.objectMetricSource.describedObject` 的 string 类型：`<name> <kind> [apiVersion]`，分隔符为空格或逗号。
- `definitions.horizontalPodAutoscalerBehavior.scaleDown` / `scaleUp` 的 string 类型：`<stabilizationWindowSeconds> <selectPolicy> [tolerance] policies (<type> <value> <periodSeconds>, ...)`。
  - 前两个字段必填，`tolerance` 可选。
  - `policies` 是固定界定词，大小写不敏感，表示小括号内的是 `policies` 字段。
  - 外层字段采用空白、逗号或分号作为分隔符；小括号内采用逗号划分 `policies` 数组元素，每个元素采用空格分隔。
  - 小括号中无值时中断报错。
- `definitions.hpaScalingRules.policies` 的数组元素可为原生 map 或抽象 string（可混合）；string 类型：`<type> <value> <periodSeconds>`，分隔符为空格或逗号。
  - `type` 过滤正则值为 `Pods`、`Percent`，不区分大小写。
  - `periodSeconds` 大于 `0` 且小于或等于 `1800`。
  - `value` 大于 `0` 的正整数。
- `definitions.metricSpec.resource` 的 string 类型：`<name> target <type> <值>`，分隔符为空格或逗号。
  - `target` 为固定关键字，匹配不区分大小写且必须出现。
  - `<type> <值>` 按 `definitions.metricTarget` 解析；`<type>` 匹配 `Utilization`、`Value`、`AverageValue`，不区分大小写。
- `definitions.metricSpec.containerResource` 的 string 类型：`<container> <name> <type> <值>`，分隔符为空格或逗号。
  - `<type> <值>` 按 `definitions.metricTarget` 解析；`<type>` 匹配 `Utilization`、`Value`、`AverageValue`，不区分大小写。
- `definitions.resourceMetricSource.target` 及其他 metric source 的 `target` string 类型：`<type> <值>`，分隔符为空格或逗号。
  - `<type>` 匹配 `Utilization`、`Value`、`AverageValue`，不区分大小写；并映射到 `definitions.metricTarget` 对应字段，例如 `Utilization 80` 渲染为 `type: Utilization` 与 `averageUtilization: 80`。

## 约束

- 仅使用 Helm 内置函数、Go Template、Sprig 与 Helm 特有函数。
- `minReplicas` 显式 `0` 值必须渲染。
- 字段类型、枚举值、校验与必填项以官方 Kubernetes API v1.36 文档为准。

## 质量治理共识

- 已确认根因：
  - 规则与参考被逐次补丁式加固，条款直接写实现流程，模型只能逐条照做并层层叠加防御性检查。
  - `design.md` 逐行锁定调用序列与分支成为伪代码，`/opsx:code` 退化为誊写；design 要求的 `definitions.*.resolve` 被跳过并内联为 5 处重复逻辑，对应 task 仍被勾选。
  - 「只被一处调用的处理不得抽成独立命名模板」与「不得实现 spec 未要求的 helper」被误读为必须抽 helper；上一轮新增的「允许同域归一化 helper」共识与既有 openspec 规则冲突，使 `definitions.*.resolve` 包装被合理化。
  - 公共 `base` 能力被特化扩张，`base.quantity.generic` 的实际 `add` 在 design 中被标为 `existing`。
  - 门禁只验证渲染行为与明显语法，不检查重复片段、符号存在性、注释复述实现与制品一致性，退化可通过 `/opsx:verify`。
- 已确认治理约束：
  - 新增或修改规则条款时必须同时合并或删除旧条款；规则只写约束、边界与反例，不写逐行实现流程。
  - `design.md` 的 Decision 不逐行描述模板调用序列与分支顺序，只写类型/异常边界和关键取舍，并限制单 Decision 长度。
  - 撤回上一轮三条错误共识：不得再要求「多形态字段归一化必须声明独立 dependency 并要求抽 helper」，也不得把「三段式超过 2 处」作为强制抽模板的机械条件；是否抽取按既有规则由复用价值和是否违反「不得以额外 include、序列化/反序列化换取表面缩短」判断。
  - `definitions.crossVersionObjectReference.resolve` 与 `definitions.metricTarget.resolve` 违背既有 openspec 规则（`helm-templates.md` 简化与改动边界、`template-snippets.md` 多类型字段规整与必填 Map 委托）：把分派、简写解析、子模板渲染和 YAML 往返合并进 include，调用方又重复 `fromYaml`/错误/空结果检查，并在解析前重复检查原始字符串。处理方式不是新增禁令，而是按既有规则移除 resolve 包装，调用方按「多类型字段规整」内联分派与解析，或仅保留纯字符串解析 helper 且调用方只做一次 YAML 保护。
  - `definitions.quantity` 保留：只做 Quantity 校验并返回文本，不包含渲染与 YAML 往返，被多个调用点复用。
  - `/opsx:code` 只负责编写 write boundary 内的正式代码并更新实施 task checkbox，不执行写后静态检查。
  - 新资源所需通用校验与归一化先放在 `api-resources/Definitions` 所属定义内；两个及以上 API 组共用才提升到 `base`；`base` 新增能力在 design 标 `add` 且 `source` 为无。
  - define 内字段注释只写字段名、官方 API 类型与一句话职责；整体契约只写输出范围、类型/异常边界与委托关系，不复述取值→解析→校验→中断流程。
  - 本轮规则清理只覆盖 `rules/helm-templates.md`、`rules/tasks.md`、`rules/designs.md`、`references/template-snippets.md` 与 `/opsx:code`；治理修复与 HPA 代码返工全部在当前 change 原地完成。
- 当前 change 返工项：
  - 移除 `definitions.crossVersionObjectReference.resolve` 与 `definitions.metricTarget.resolve`，以及 design/tasks/代码中对应依赖与调用。
  - `scaleTargetRef`、`describedObject`、各 metric source 的 `target` 按既有规则在调用方完成 map/string 分派与一次 YAML 保护。
  - 回退上一轮为 resolve 增加的 helper 相关规则表述，并恢复 draft 中撤回的三条错误共识对应的 design/tasks 约束。

## 非目标

- 不渲染 `status`。

## 验收

- 模板与 definitions 覆盖上述所有类型、必填项、互斥项、数值范围、枚举与正则校验。
- 各抽象 string 输入按「期望输入格式」解析，非法或空输入按约定报错。
- `autoscaling.horizontalPodAutoscaler` 固定渲染 `apiVersion`、`kind`，仅渲染 `metadata` 与 `spec`，不渲染 `status`。
- `metadata` 与 `spec` 均透传 `.`，`minReplicas` 显式 `0` 值被渲染且校验不超过 `maxReplicas`。
- `metrics` 与 `policies` 回收的数据去重去空；`policies` 最终为空时中断。
- `metricSpec` 的 `type` 与来源字段、`metricTarget` 的 `type` 与目标字段均严格对应并在不匹配时中断。

## 开放问题

- 无。
