---
updated_at: "2026-12-01T09:33:06Z"
---

# apps.DaemonSet 规格

## Purpose

提供只渲染单个 Kubernetes `apps/v1` DaemonSet 的 `apps.daemonSet` 模板，以及只输出 `selector` 与 `template` 的 `apps.daemonSetSpec` 模板；对象元数据、LabelSelector 与 PodTemplateSpec 委托既有共享结构模板。

## ADDED Requirements

### Requirement: DaemonSet 资源输出

`apps.daemonSet` MUST 按 Kubernetes API 字段顺序输出单个 `apps/v1` DaemonSet 的 `apiVersion`、`kind`、`metadata` 与 `spec`，其中 `apiVersion` MUST 固定为 `apps/v1`，`kind` MUST 固定为 `DaemonSet`。模板 MUST 直接从当前上下文取值，调用方 MUST NOT 需要提供原生 `apiVersion`、`kind`、`metadata`、`spec` 等外层包装。模板 MUST NOT 输出 `status`、YAML 文档分隔符或其他独立资源。

#### Scenario: 渲染单个 DaemonSet

- **WHEN** 调用方以可写 map 作为 `.` 调用 `apps.daemonSet`，且 metadata 与 spec 子模板返回可恢复为 map 的 YAML
- **THEN** 渲染结果按顺序包含值为 `apps/v1` 的 `apiVersion`、值为 `DaemonSet` 的 `kind`、`metadata` 与 `spec`
- **AND** 渲染结果只包含这一个 DaemonSet，不包含 `status` 或 `---`

### Requirement: 资源身份标识

`apps.daemonSet` MUST 在调用 metadata 子模板前，将当前 map 上下文的 `_kind` 原地设置为字符串 `DaemonSet`；已有 `_kind` MUST 被覆盖。

#### Scenario: metadata 观察到 DaemonSet 身份

- **WHEN** 调用 `apps.daemonSet` 传入的 map 不含 `_kind`，或含其他 `_kind` 值
- **THEN** metadata 子模板接收父模板当前的同一个上下文
- **AND** 其观察到的 `._kind` 为 `DaemonSet`

### Requirement: metadata 与 spec 委托及失败边界

`apps.daemonSet` MUST 将当前 map 上下文传给 `definitions.objectMeta` 与 `apps.daemonSetSpec`，并把两者恢复为非空 map 后分别输出为 `metadata` 与 `spec`。解析错误、空输出或非 map 结果 MUST 立即失败并指出对应字段；子模板自身失败 MUST 由 Helm 传播。

#### Scenario: 子模板返回有效 map

- **WHEN** metadata 与 spec 子模板返回可恢复为非空 map 的 YAML
- **THEN** 对应 map 分别渲染为 DaemonSet 的 `metadata` 与 `spec`

#### Scenario: metadata 输出无效或为空

- **WHEN** `definitions.objectMeta` 返回无效 YAML、`null` 或空 map
- **THEN** 渲染立即失败，错误消息指出 `[apps.daemonSet] metadata:`

#### Scenario: spec 输出无效或为空

- **WHEN** `apps.daemonSetSpec` 返回无效 YAML、`null` 或空 map
- **THEN** 渲染立即失败，错误消息指出 `[apps.daemonSet] spec:`

#### Scenario: 子模板自身失败

- **WHEN** metadata 或 spec 子模板在渲染期间直接失败
- **THEN** Helm 传播该失败，不输出部分 DaemonSet

### Requirement: DaemonSetSpec 字段范围

`apps.daemonSetSpec` MUST 只输出 `selector` 与 `template`，并保持二者在官方 DaemonSetSpec 中的相对顺序，即 `selector` 先于 `template`。模板 MUST NOT 输出 `minReadySeconds`、`revisionHistoryLimit`、`updateStrategy`、`status` 或其他字段；这些输入 MUST 被静默忽略且不导致失败。

#### Scenario: 只渲染必填字段

- **WHEN** 入参同时包含 `selector`、`template` 以及 `minReadySeconds`、`revisionHistoryLimit`、`updateStrategy`
- **THEN** 渲染结果只包含 `selector` 与 `template`，且 `selector` 在 `template` 之前
- **AND** 其余字段不出现在输出中，也不触发失败

### Requirement: selector 必填与标签合并

`apps.daemonSetSpec` MUST 要求 `selector` 存在且可恢复为 map：缺失或 `null` MUST 以 `[apps.daemonSetSpec] selector:` 失败，不可恢复为 map 的输入 MUST 中断渲染。清洗后 MUST 只保留 `matchLabels`、`matchExpressions` 及其同名别名字段。模板 MUST 以 `selector` 自身标签为高优先级，用基础标签补齐 `matchLabels`，再委托 `definitions.labelSelector` 渲染；该依赖返回空结果或无效 YAML 时 MUST 失败。

#### Scenario: selector 缺失

- **WHEN** 入参不含 `selector`，或 `selector` 为 `null`
- **THEN** 渲染失败，错误消息指出 `[apps.daemonSetSpec] selector:`

#### Scenario: selector 不可恢复为 map

- **WHEN** 入参 `selector` 为标量或数组
- **THEN** 渲染中断，不输出部分 DaemonSet

#### Scenario: 显式空 selector 使用基础标签

- **WHEN** 入参为 `selector: {}`，且当前上下文可生成基础标签
- **THEN** 渲染包含由基础标签补齐的 `selector.matchLabels`

#### Scenario: selector 标签优先

- **WHEN** `selector.matchLabels` 与基础标签存在同名键
- **THEN** 输出使用 `selector.matchLabels` 的值

#### Scenario: matchExpressions 透传

- **WHEN** `selector.matchExpressions` 提供字符串简写或原生选择器对象
- **THEN** 归一化后由 `definitions.labelSelector` 渲染为 `selector.matchExpressions`

### Requirement: template 必填透传

`apps.daemonSetSpec` MUST 将原始上下文只读传给 `core.podTemplateSpec`，并要求其返回非空 map。返回值无效或为空时 MUST 失败并指出 `template` 字段；子模板自身失败 MUST 由 Helm 传播。

#### Scenario: template 正常渲染

- **WHEN** 当前上下文包含合法的 Pod 模板字段
- **THEN** 渲染结果包含由 `core.podTemplateSpec` 生成的 `template`

#### Scenario: template 输出无效或为空

- **WHEN** `core.podTemplateSpec` 返回无效 YAML 或空 map
- **THEN** 渲染失败，错误消息指出 `[apps.daemonSetSpec] template:`

#### Scenario: Pod 模板字段自身失败

- **WHEN** Pod 模板所需字段缺失，例如未提供 `containers`
- **THEN** Helm 传播子模板失败，不输出 DaemonSet

## 非目标

- 不实现 DaemonSetSpec 的 `minReadySeconds`、`revisionHistoryLimit` 与 `updateStrategy` 字段。
- 不实现 `updateStrategy.rollingUpdate` 的 `maxSurge` 与 `maxUnavailable`。
- 不处理 values Schema。
- 不新增示例与用户文档。
