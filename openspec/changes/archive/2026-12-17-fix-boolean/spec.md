---
updated_at: "2026-12-17T03:32:00Z"
---

# 统一 boolean 类型检查与显式 false 渲染规格

## Purpose

统一 `templates/` 下所有模板的 boolean 字段类型检查与渲染行为，使显式 `false` 保留输出、大小写变体归一化为小写布尔值，并统一未设置值与字段缺失时省略输出。

## ADDED Requirements

### Requirement: boolean 字段类型检查与归一化

系统 MUST 对 `templates/` 下所有模板中的 boolean 字段统一执行大小写不敏感的类型检查：接受原生布尔值 `true` / `false`，以及任意大小写的 `true` / `false` 字符串；归一化结果 MUST 在最终 YAML 中渲染为小写 `true` 或 `false`。除原生布尔值与合法布尔字符串以外的标量、对象或数组 MUST 中断渲染。该规则 MUST 适用于 map 字段、字符串简写捕获字段与模板间传递的布尔值。

#### Scenario: 原生布尔值

- **WHEN** boolean 字段取值为原生 `true` 或 `false`
- **THEN** 分别渲染为 `true` 或 `false`

#### Scenario: 大小写变体归一化

- **WHEN** boolean 字段取值为 `"True"`、`"TRUE"`、`"False"` 或 `"FALSE"` 等大小写变体字符串
- **THEN** 分别渲染为小写 `true` 或 `false`

#### Scenario: 非法值中断

- **WHEN** boolean 字段取值为 `"abc"`、`"1"`、数字、对象或数组
- **THEN** 中断渲染

#### Scenario: 跨模板统一

- **WHEN** 此前仅接受原生布尔或小写字面量的字段（如 `apps.deploymentSpec.paused`、`batch.jobSpec.manualSelector`、`batch.jobSpec.suspend`、`batch.cronJobSpec.suspend`、`definitions.windowsSecurityContextOptions.hostProcess`）取值为大小写变体字符串
- **THEN** 按统一规则归一化为小写布尔值输出

### Requirement: 显式 false 字段渲染

系统 MUST 在 values 或上下文中显式提供 `false`（原生布尔或任意大小写字符串 `false`）时保留对应字段并渲染为 `false`，不得省略或改写。该规则 MUST 覆盖此前仅在 `true` 时输出的字段：`core.podSpec` 的 `automountServiceAccountToken`、`hostIPC`、`hostNetwork`、`hostPID`、`setHostnameAsFQDN`、`shareProcessNamespace`，以及 `definitions.windowsSecurityContextOptions` 的 `hostProcess`。其他已支持显式 `false` 的字段 MUST 保持输出。布尔互斥或冲突判断 MUST 仅在字段实际为 `true` 时触发，显式 `false` MUST NOT 被视为启用；既有基于字段存在性的适用性判定保持不变。

#### Scenario: core.podSpec 显式 false 渲染

- **WHEN** `core.podSpec` 的 `automountServiceAccountToken`、`hostIPC`、`hostNetwork`、`hostPID`、`setHostnameAsFQDN`、`shareProcessNamespace` 显式取值为 `false` 或大小写变体字符串 `"False"`
- **THEN** 对应字段均输出为 `false`

#### Scenario: hostProcess 显式 false 渲染

- **WHEN** `definitions.windowsSecurityContextOptions` 的 `hostProcess` 显式取值为 `false` 或 `"FALSE"`
- **THEN** 输出 `hostProcess: false`

#### Scenario: 互斥判断仅因 true 触发

- **WHEN** `hostPID` 与 `shareProcessNamespace` 同时显式为 `false`，或 `hostnameOverride` 非空且 `hostNetwork` / `setHostnameAsFQDN` 显式为 `false`
- **THEN** 不触发互斥或冲突中断；对应字段为 `true` 时仍按既有规则中断

#### Scenario: 既有显式 false 字段保持输出

- **WHEN** 既有字段（如 `core.configMap.immutable`、`definitions.endpointConditions.ready`、`definitions.volumeMount.readOnly`、`apps.deploymentSpec.paused`）显式取值为 `false`
- **THEN** 对应字段渲染为 `false`

### Requirement: 未设置值省略

系统 MUST 将 `null`、空字符串与仅空白字符串视为未设置。对所有 boolean 字段（包括 `apps.deploymentSpec.paused`），当字段缺失或取值为 `null`、空字符串、仅空白字符串时，MUST NOT 输出该字段且 MUST NOT 因此中断渲染；不保留任何缺失默认值特例。

#### Scenario: 可选字段未设置省略

- **WHEN** `core.podSpec.hostIPC`、`definitions.configMapEnvSource.optional`、`definitions.volumeMount.readOnly`、`batch.jobSpec.suspend`、`batch.cronJobSpec.suspend`、`definitions.windowsSecurityContextOptions.hostProcess`、`storage.storageClass.allowVolumeExpansion` 等可选 boolean 字段取值为 `null`、`""` 或仅空白字符串
- **THEN** 不输出对应字段且不中断渲染

#### Scenario: paused 缺失与未设置省略

- **WHEN** `apps.deploymentSpec.paused` 缺失、为 `null`、空字符串或仅空白字符串
- **THEN** 不输出 `paused` 字段且不中断渲染

#### Scenario: paused 显式值

- **WHEN** `apps.deploymentSpec.paused` 显式取值为 `false`、`"False"`、`true` 或 `"TRUE"`
- **THEN** 分别渲染为 `paused: false`、`paused: false`、`paused: true` 与 `paused: true`

#### Scenario: 字段缺失保持省略

- **WHEN** 任意 boolean 字段缺失
- **THEN** 不输出对应字段

### Requirement: 字符串简写 boolean 处理

系统 MUST 使字符串简写中的 boolean 段与 map 字段遵循相同的类型检查、大小写归一化、显式 `false` 渲染与未设置省略规则。简写支持范围包括 `definitions.volumeMount` 的字符串简写、`definitions.volume` 的 configMap / secret / csi / fc / nfs / persistentVolumeClaim 字符串简写、`definitions.iscsiVolumeSource` 的字符串简写，以及 `core.persistentVolumeSpec` 的 fc / nfs / iscsi 字符串简写。显式 `false` 段 MUST 渲染为 `false`；缺失或空白可选段 MUST 省略；非法布尔段 MUST 中断渲染。

#### Scenario: volumeMount 简写显式 false

- **WHEN** `definitions.volumeMount` 字符串简写中 `readOnly` 位置段（如 `data, /data, cache-v1, False`）取值为 `false`、`FALSE` 或 `"False"`
- **THEN** 输出 `readOnly: false`

#### Scenario: volume 简写显式 false

- **WHEN** `definitions.volume` 的 configMap / secret 简写 `optional` 段，或 csi / fc / nfs / persistentVolumeClaim 简写 `readOnly` 段显式取值为 `false`
- **THEN** 对应 `optional` 或 `readOnly` 输出为 `false`

#### Scenario: iscsi 简写显式 false

- **WHEN** `definitions.iscsiVolumeSource` 或 `core.persistentVolumeSpec` 的 iscsi 字符串简写中的 `readOnly`、`chapAuthDiscovery`、`chapAuthSession` 段显式取值为 `false` 或大小写变体
- **THEN** 对应字段输出为 `false`

#### Scenario: 简写非法布尔段

- **WHEN** 字符串简写中的布尔位置不是合法的 `true` / `false` 形式
- **THEN** 中断渲染

## 非目标

- 不处理 values 与 Schema（含 `values.schema.yaml`、`values.schema.json`）中的 boolean 校验，schema 暂不处理。
- 不新增字段，不改变字段顺序与非 boolean 字段的取值、渲染或失败边界。
- 不保留任何 boolean 字段缺失时的隐式默认渲染（包括 `paused` 缺失默认 `false`）；统一为未设置省略与显式 `false` 输出。
- 不补齐 Kubernetes API 默认值，不输出 `status`。
