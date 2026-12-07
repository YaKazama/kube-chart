---
change-id: core-node
updated_at: "2026-12-07T05:38:23Z"
---

# core.node

## 目标

- 定义用于渲染 Kubernetes Node 资源的命名模板 `core.node`。

## 需求

- `core.node` 接收上下文 `.`。
- 渲染 Node 字段时遵循 Kubernetes 官方文档中的顺序。
- `spec` 将上下文 `.` 原样传递给 `core.nodeSpec`。
- Node 作为集群级资源渲染 metadata 时不输出 `namespace`。
- metadata 或 `core.nodeSpec` 返回非法 YAML 或空对象时中断渲染。

## 非目标

- 不渲染 `status`。
- `core.nodeSpec` 仅以名称占位，本次不创建该子模板。

## 验收

- Node 输出的顶层字段相对顺序与官方文档一致，且不包含 `status`。
- `spec` 的子模板占位名称为 `core.nodeSpec`，传递的上下文为原始 `.`。
