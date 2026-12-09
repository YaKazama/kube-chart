---
change-id: core-service
updated_at: "2026-12-09T10:00:16Z"
---

# core.service 顶层模板

## 目标

- 新增顶层命名模板 `core.service`，作为 Service 资源的统一渲染入口。

## 需求

- 模板名称为 `core.service`。
- 输出 `apiVersion: v1`、`kind: Service`、`metadata` 与 `spec`，资源身份固定为 `Service`（`_kind`、`_rkind`）。
- `metadata` 委托 `definitions.objectMeta` 渲染。
- `spec` 通过 `include "core.serviceSpec" . | fromYaml` 恢复为 map 后渲染；`spec` 子模板名称为 `core.serviceSpec`，本次只用名称占位，不创建。
- `core.serviceSpec` 的调用上下文仍为 `.`。
- `spec` 为空时中断渲染。
- 支持两种调用形态：完整上下文 `.`（服务字段位于 `.Context` 或 `.Context.service`），以及 `.Context.service` 服务字段 map 直接作为 `.`。
- `.Context` 缺失或不是 map 时，直接使用 `.` 自身（支持直接传入服务字段 map 的形态）。
- `.Context` 存在时，将 `.Context.service` 覆盖合并进 `.Context` 并写回 `.Context`；`.Context.service` 缺失或为空时不合并，不是 map 时中断渲染。
- `.Context` 内的 `serviceAlias` 与 `service` 一同参与读取，非空别名优先于 `service`。
- 上述覆盖合并即归一化，由 `core.service` 内部完成；直接传入服务字段 map 的形态无需额外包装。
- 归一化后保留 `.Context` 中的 `service` 子键与其他无关键；`core.serviceSpec` 只读取已定义字段，其余静默忽略。
- 合并结果写回根上下文的 `Context` 键；不得修改调用方原有 `.Context` 来源对象，`.Values`、`.Files` 等其他键保持原样。
- 失败消息遵循 `[模板名] 字段路径: 错误原因`：解析失败为 `[core.service] spec: core.serviceSpec returned invalid YAML`，空输出为 `[core.service] spec: core.serviceSpec returned empty output`。

## 期望输入格式

- 格式一：独立 Service 资源，上下文为 `.`，`.Context` 指向该 Service 的配置。
- 格式二：上下文为 `.Context.service`，即服务字段 map 直接作为上下文；主要用于 Deployment 等资源一并定义 service 的场景。
- 两种格式都正确；Deployment 等配套场景由父 Chart 传整个 `.` 时，按同一归一化规则处理。

## 约束

- 仅接受上述两种调用上下文形态。
- `core.serviceSpec` 本次只作名称占位，不在正式模板中创建。
- 验收时以同名最小 fixture 替代 `core.serviceSpec`，并假设其返回结果正确；fixture 结果不代表真实依赖集成通过。

## 非目标

- 不创建 `core.serviceSpec` 的具体实现。
- 不定义 ServiceSpec 各字段的渲染规则。

## 验收

- `core.service` 可通过 `.` 或 `.Context.service` 调用。
- 两种调用形态下 `core.serviceSpec` 均接收 `.`，并在上下文自身或 `.Context` 处读到服务字段。
- `.Context.service` 同名键覆盖 `.Context`，嵌套 map 递归合并，其他键保持原样；合并结果写回根上下文的 `Context` 键，来源对象不被修改。
- `serviceAlias` 优先于 `service`，两者并存时以别名参与合并。
- 归一化后残留的 `service` 子键与无关字段不进入 Service 输出。
- `core.serviceSpec` 以同名最小 fixture 替代：fixture 回显收到的上下文，用于证明两种调用形态归一化后读到相同服务字段。
- fixture 可通过上下文标记返回空输出与非法 YAML，用于覆盖 `[core.service] spec: core.serviceSpec returned empty output` 与 `returned invalid YAML` 两条失败分支。
- 验收结论明确区分 fixture 行为与 `core.serviceSpec` 真实实现集成。

## 开放问题

- 无。
