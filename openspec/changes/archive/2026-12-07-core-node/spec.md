---
updated_at: "2026-12-07T03:12:33Z"
---

# core.node 规格

## Purpose

提供以调用方上下文渲染单个 Kubernetes Node 资源的命名模板 `core.node`。

## ADDED Requirements

### Requirement: Node 资源输出

系统 MUST 通过 `core.node` 接收调用方提供的可写 map 上下文 `.`，固定输出 `apiVersion: "v1"` 和 `kind: "Node"`，并按 `apiVersion`、`kind`、`metadata`、`spec` 的相对顺序渲染顶层字段。系统 MUST 忽略输入中的 `status` 及规格未定义的字段，输出单个资源 YAML，且模板自身不输出文档分隔符。

#### Scenario: 固定资源身份与字段顺序

- **WHEN** 调用方以有效上下文调用 `core.node`，依赖返回有效字段片段，输入同时包含其他 `apiVersion`、`kind`、`status` 和未定义字段
- **THEN** 输出的资源身份固定为 `v1` 与 `Node`，已输出顶层字段的相对顺序为 `apiVersion`、`kind`、`metadata`、`spec`，输入的 `status` 和未定义字段被忽略，模板自身不输出文档分隔符

### Requirement: Node 元数据范围

系统 MUST 按 Node 的集群级资源身份渲染 `metadata`，省略 `metadata.namespace`，并避免把内部资源身份控制字段写入输出。元数据输出为非法 YAML 或无法恢复为对象时，系统 MUST 中断渲染。

#### Scenario: 集群级元数据

- **WHEN** 调用方提供有效名称、标签和注解，并同时提供 namespace 与内部资源身份控制字段
- **THEN** 输出包含对应的 Node 元数据，省略 `metadata.namespace` 和内部资源身份控制字段

#### Scenario: 元数据输出非法

- **WHEN** 元数据依赖返回非法 YAML 或无法恢复为对象的内容
- **THEN** 渲染中断

### Requirement: NodeSpec 上下文委托

系统 MUST 使用名称 `core.nodeSpec` 委托生成 `spec` 字段内容，并将当前上下文 `.` 原样传递给该子模板，保留调用方提供的业务字段。子模板返回的 NodeSpec YAML 对象片段 MUST 嵌入 `spec` 下，返回非法 YAML 或无法恢复为对象的内容时 MUST 中断渲染。

#### Scenario: 透传当前上下文

- **WHEN** 调用方提供包含顶层字段及嵌套配置的有效上下文，`core.nodeSpec` 返回有效 NodeSpec 对象片段
- **THEN** `core.nodeSpec` 接收到当前上下文 `.`，调用方提供的业务字段保持可见，其返回片段作为 `spec` 的内容输出

#### Scenario: NodeSpec 输出非法

- **WHEN** `core.nodeSpec` 返回非法 YAML 或无法恢复为对象的内容
- **THEN** 渲染中断

## 非目标

- 实现 `core.nodeSpec` 或创建同名占位 `define`。
- 渲染 Node 的 `status`。
