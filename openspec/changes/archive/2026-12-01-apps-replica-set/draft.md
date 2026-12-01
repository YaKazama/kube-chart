---
change-id: apps-replica-set
updated_at: "2026-12-01T13:42:22Z"
---

# 新增 apps.replicaSet 与 apps.replicaSetSpec

## 目标

- 新增 `apps.replicaSet`，渲染完整的 Kubernetes `apps/v1` ReplicaSet。
- 同时新增 `apps.replicaSetSpec`，由 `apps.replicaSet` 委托渲染必填的 `spec`。
- 将 `apps.daemonSetSpec.minReadySeconds` 的显式 `0` 处理统一为省略，与 Deployment / ReplicaSet 保持一致。

## 需求

- `apps.replicaSet` 按 `apiVersion`、`kind`、`metadata`、`spec` 输出 ReplicaSet；`metadata` 复用现有对象元数据能力。
- `apps.replicaSetSpec` 按 Kubernetes API v1.36 官方字段定义及顺序处理 `minReadySeconds`、`replicas`、`selector`、`template`。
- `apps.replicaSet` 的 `spec` 必填；`apps.replicaSetSpec` 返回空输出或无效 YAML 时中断渲染。
- `minReadySeconds` 显式 `0` 视为未设置，不输出；缺失时不输出，由 API 默认值生效。
- `replicas` 显式 `0` 有效；缺失时不输出，由 API 默认值 `1` 生效。
- `selector` 与 `template` 均必填；结构、标签合并和失败边界参考 Deployment / DaemonSet 现有实现。
- `apps.daemonSetSpec` 的 `minReadySeconds` 同步改为显式 `0` 不输出，其余取值与失败边界保持不变。

## 约束

- 上下文 `.` 透传：两个模板均直接使用调用方传入的 `.`，不引入 `Context` 注入或其他包装。
- 参考 `apps.deployment` / `apps.daemonSet` 及其 spec 子模板的既有结构。
- 复用 Deployment / DaemonSet 的现有对象元数据处理与 PodTemplateSpec 渲染路径。
- 字段顺序以官方定义为唯一依据，不按参考模板重排。

## 非目标

- `[AI 推断]` 不在本 change 内修改 values、Schema、examples 或用户文档。
- `[AI 推断]` 除上述 `apps.daemonSetSpec.minReadySeconds` 调整外，不改变 Deployment / DaemonSet 的其他行为。

## 验收

- 两个模板存在，并可通过 `helm template` 渲染出最小合法 ReplicaSet。
- 输出顺序为 `apiVersion`、`kind`、`metadata`、`spec`；`spec` 内字段顺序为 `minReadySeconds`、`replicas`、`selector`、`template`。
- `spec` 缺失、为空或子模板输出无效时渲染中断。
- `minReadySeconds: 0` 在 ReplicaSet 与 DaemonSet 输出中均被省略。
- `replicas` 缺失时不输出；显式 `0` 输出 `replicas: 0`。
- `template` 缺失或为空时渲染中断。
- 直接传入 `.` 即可完成渲染，无需构造 `Context`。

## 开放问题

<!-- 无。 -->
