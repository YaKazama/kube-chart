---
updated_at: "2026-12-09T10:00:16Z"
---

# core.service 顶层模板规格

## Purpose

为库 Chart 提供 `v1/Service` 顶层渲染入口，统一处理完整资源上下文与服务字段 map 两种调用形态。

## ADDED Requirements

### Requirement: core.service 调用形态与归一化

系统 MUST 提供命名模板 `core.service`，接受两种调用形态：完整上下文 `.`（服务字段位于 `.Context`，或位于 `.Context.service`），以及服务字段 map 直接作为 `.`。

当 `.Context` 为 map 时，系统 MUST 将非空的 `.Context.service` 覆盖合并进 `.Context`：同名键由 `.Context.service` 覆盖，嵌套 map 递归合并，合并结果 MUST 替换 `.Context` 供后续渲染使用。`.Context.service` 缺失或为空时 MUST 不合并；`.Context.service` 存在且不是 map 时 MUST 中断渲染。

`.Context` 内的 `serviceAlias` MUST 与 `service` 一同参与读取，非空别名 MUST 优先于 `service`；别名缺失或为空时 MUST 回退 `service`。

当 `.Context` 缺失或不是 map 时，系统 MUST 直接使用 `.` 自身，不执行合并。

合并结果 MUST 写回根上下文的 `Context` 键。合并 MUST NOT 修改调用方原有 `.Context` 来源对象；`.Values`、`.Files` 等其他键 MUST 保持原样。

归一化后 `.Context` 中保留的 `service` 子键与其他无关键 MUST NOT 进入 Service 输出。

#### Scenario: 完整上下文含 .Context.service

- **WHEN** 调用上下文为 `.`，`.Context` 为 map 且 `.Context.service` 为非空 map
- **THEN** `.Context.service` 覆盖合并进 `.Context`，同名标量由 `.Context.service` 覆盖，嵌套 map 递归合并
- **AND** `metadata` 与 `spec` 读取合并后的 `.Context`

#### Scenario: .Context.service 缺失或为空

- **WHEN** `.Context` 为 map 且 `.Context.service` 缺失或为空
- **THEN** 不执行合并，`.Context` 保持原样

#### Scenario: 直接传入服务字段 map

- **WHEN** 调用上下文为 `.` 且不含 `Context` 键
- **THEN** 直接使用 `.` 自身，不发生合并

#### Scenario: serviceAlias 与 service 并存

- **WHEN** `.Context` 同时提供非空 `serviceAlias` 与非空 `service`
- **THEN** 以 `serviceAlias` 参与合并，`service` 被忽略

#### Scenario: .Context.service 非 map

- **WHEN** `.Context` 为 map 且 `.Context.service` 存在但不是 map
- **THEN** 渲染中断

### Requirement: core.service 输出与 spec 委托

系统 MUST 渲染单个 `v1/Service`：`apiVersion` 固定为 `v1`，`kind` 固定为 `Service`，`metadata` 委托 `definitions.objectMeta` 渲染，`spec` 委托命名模板 `core.serviceSpec` 渲染。系统 MUST NOT 输出 `status`、文档分隔符或其他资源。

`metadata` 缺少 `name` 时 MUST 由 `definitions.objectMeta` 中断渲染。

`spec` MUST 通过 `include "core.serviceSpec" . | fromYaml` 恢复为 map 后输出，调用 `core.serviceSpec` 时上下文 MUST 为归一化后的 `.`。恢复结果为空时 MUST 以 `[core.service] spec: core.serviceSpec returned empty output` 中断；恢复失败时 MUST 以 `[core.service] spec: core.serviceSpec returned invalid YAML` 中断。

#### Scenario: spec 非空

- **WHEN** `core.serviceSpec` 返回非空 YAML map
- **THEN** 输出包含 `apiVersion`、`kind`、`metadata` 与 `spec`，且 `spec` 内容与返回值一致

#### Scenario: spec 为空

- **WHEN** `core.serviceSpec` 返回空输出
- **THEN** 渲染以 `[core.service] spec: core.serviceSpec returned empty output` 中断

#### Scenario: spec 非法 YAML

- **WHEN** `core.serviceSpec` 返回无法解析为 map 的内容
- **THEN** 渲染以 `[core.service] spec: core.serviceSpec returned invalid YAML` 中断

## 非目标

- 不创建 `core.serviceSpec` 的实现。
- 不定义 ServiceSpec 各字段的渲染规则与默认值。
