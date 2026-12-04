---
change-id: definitions-pod-failure-policy
updated_at: "2026-12-04T13:38:57Z"
---

# definitions.podFailurePolicy 与 JobSpec 委托收束

## 目标

- 新增 `definitions.podFailurePolicy` 定义模板，渲染 PodFailurePolicy 字段片段。
- 修正 `batch.jobSpec` 中 `podFailurePolicy`、`successPolicy`、`selector` 的 `fromYaml` 误用：删除解析前的原始输出预检，按既有先例直接恢复后检查。

## 需求

- `definitions.podFailurePolicy` 只渲染 `rules` 字段；`rules` 必填，且只接受 array。
- `rules` 最多只能有 20 个元素；缺失、空数组、超过 20 个元素或元素不是 map 时中断并指出字段。
- `rules` 的每个 map 元素逐项作为上下文委托子模板 `definitions.podFailurePolicyRule`。
- `batch.jobSpec` 的三个委托字段不再保留 `base.get` 原始输出变量和解析前的 `if` 预检，改为直接 `fromYaml` 恢复、`base.isFromYamlError` 检查后以非空 map 委托子模板；前例为 `core.persistentVolumeClaimSpec` 的 `dataSource`、`dataSourceRef`、`resources`、`selector`。
- 三个委托字段的解析失败与子模板出错消息保留 `[batch.jobSpec] <字段>` 定位。
- 恢复结果为空 map 时省略字段，与缺失、`null` 一致，不再委托子模板中断。

## 期望输入格式

- `definitions.podFailurePolicy` 的上下文为原生 map，不是 YAML 字符串。
- `rules` 为原生 array，元素为原生 map。

## 约束

- 子模板 `definitions.podFailurePolicyRule` 只用名称占位，本次不创建。
- `podFailurePolicy`、`successPolicy`、`selector` 三个委托段需要一起修改。
- 不新增或修改 `base.*` 基础模板。

## 非目标

- 不创建 `definitions.podFailurePolicyRule`。
- 不实现 PodFailurePolicyRule 的结构、action 或 condition 字段。
- 不改变 `batch.jobSpec` 其他字段的现有行为。

## 验收

- 合法的原生 map 输入渲染出包含 `rules` 的 PodFailurePolicy 片段。
- `rules` 缺失或为空数组时渲染中断并指出字段。
- `rules` 超过 20 个元素时渲染中断并指出字段。
- `rules` 不是 array、或元素不是 map 时渲染中断并指出字段。
- 三个委托字段在显式空 map 时省略字段且不中断。
- 三个委托字段收束后，合法输入、缺失输入与出错消息定位保持可判定。

## 开放问题

- 无。
