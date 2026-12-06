---
change-id: core-limit-range
updated_at: "2026-12-06T17:38:46Z"
---

# 新增 core.limitRange 模板

## 目标

- 为 library Chart 新增 `core.limitRange` 命名模板，渲染 Kubernetes `LimitRange` 资源。
- 同步新增 `core.limitRangeSpec` 与 `definitions.limitRangeItem`，分别承载 `spec` 与 `spec.limits[]` 的渲染。

## 需求

- `core.limitRange` 的上下文为 `.`，按 Kubernetes 官方文档字段顺序渲染 `apiVersion`、`kind`、`metadata`、`spec`。
- `metadata` 复用 `definitions.objectMeta`，必填；metadata 字段（`name`、`fullname`、`labels`、`annotations`、`namespace` 等）直接位于上下文根，不使用嵌套 `metadata` 对象。
- `spec` 复用 `core.limitRangeSpec`，必填；`spec` 是唯一嵌套字段。
- `core.limitRangeSpec` 的上下文透传 `.`：
  - `limits` 必填，类型为 array；最终渲染结果为空（含空数组）时中断渲染。
  - 数组元素交给 `definitions.limitRangeItem` 渲染；渲染结果按整体去重并保留首次出现顺序。
- `definitions.limitRangeItem` 的上下文为原生 map（`limits` 取值后的元素），直接按键访问，不经过 `.Values`：
  - `type` 必填，严格限定为 `Container`、`Pod`、`PersistentVolumeClaim` 三类，不可自定义。
  - 其余字段均为 object，按官方文档顺序渲染 `default`、`defaultRequest`、`max`、`maxLimitRequestRatio`、`min`，最后输出 `type`。
  - 不校验入参键集合，调用方可以额外传键；渲染只输出官方字段，未知键静默忽略。
  - 每个 object 的资源键支持 `cpu`、`memory`、`ephemeral-storage`、`storage` 与扩展资源名；扩展资源键按 `<prefix>/<name>` 识别（恰好一个斜杠且两段非空），集合外的资源键静默忽略。
- 资源数量值统一委托 `base.quantity` 归一化：`cpu` 使用 cpu 类别，`memory` 使用 memory 类别，`ephemeral-storage` 与 `storage` 使用 storage 类别，扩展资源使用 extended 类别；`0` 按归一化结果原样输出，不做零值剔除。

## 期望输入格式

- 模板名固定为 `core.limitRange`、`core.limitRangeSpec`、`definitions.limitRangeItem`。
- `core.limitRange` 的上下文为可写 map，metadata 字段平铺，`spec` 为嵌套字段。
- `core.limitRangeSpec` 与 `definitions.limitRangeItem` 的上下文分别为 `.` 与原生 map。

## 约束

- 仅使用 Helm 内置函数、Go Template、Sprig 与 Helm 特有函数。
- `type` 取值由模板内固定枚举控制，不接受调用方传入其他值。
- 不复用 `definitions.resourceRequirements.field`：该模板仅服务容器 `resources`（经 `definitions.resourceRequirements` 被 `definitions.container.struct` 与 `core.podSpec` 使用），与 volumes 和 LimitRange 无关。
- volumes 相关模板仅包含卷简写正则（`K8S.VOLUME.*`），不存在资源名校验正则；本 change 不新增资源名正则。

## 非目标

- 不新增其他核心资源类型模板，不修改已有模板行为。
- 不涉及用户文档、values Schema 或样例更新。

## 验收

- 在最小 application Chart 中调用 `core.limitRange` 时，可渲染出结构合法的 `LimitRange`。
- 缺少名称字段（`name`、`fullname`、`generateName` 均无）或 `spec`、`limits`、`type` 缺失时渲染失败。
- `limits` 为空数组或最终无有效条目时渲染失败。
- 重复的 `limits` 项按渲染结果去重，只保留首次出现。
- `type` 传入 `Container`、`Pod`、`PersistentVolumeClaim` 以外的值时渲染失败。
- 允许集合内的资源键按对应类别归一化后渲染，数量 `0` 可输出；集合外的资源键静默忽略。
- 扩展资源键按 `<prefix>/<name>` 形态识别。

## 开放问题

- 无。
