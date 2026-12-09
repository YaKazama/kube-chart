---
change-id: core-service-account
updated_at: "2026-12-09T08:36:53Z"
---

# 核心能力：ServiceAccount

## 目标

- 新增顶层模板 `core.serviceAccount`，渲染 Kubernetes `ServiceAccount` 资源。

## 需求

- `core.serviceAccount` 为顶层模板，上下文为 `.`。
- `apiVersion` 与 `kind` 置于资源最前，其余字段按 Kubernetes 官方文档字段顺序渲染。
- `metadata.name` 必填：最终渲染的 `metadata` 必须包含 `name`。
- `metadata` 复用 `definitions.objectMeta` 渲染，并透传 `.`。
- `automountServiceAccountToken`（boolean，可选）存在时渲染，显式 `false` 也输出。
- `imagePullSecrets` 复用 `definitions.localObjectReference` 渲染；每项归一化后向下传递，本 change 回收结果后去重、去空。

## 期望输入格式

- `imagePullSecrets` 接受原生 array 或 string array。
- string array 时，先将每个 string 元素转换为 map 后向下传递。
- 原生 array 时，直接将 map 向下传递。
- `imagePullSecrets` 非 array，或条目既非 string 也非 map 时中断渲染。

## 约束

- `secrets` 已弃用，禁止处理；输入中出现时静默忽略，不读取、不输出、不校验。

## 非目标

- 不渲染、不兼容已弃用的 `secrets` 字段。
- 不为 `secrets` 提供输入校验或迁移提示。

## 验收

- 原生 array 形式的 `imagePullSecrets` 渲染为 `LocalObjectReference` 结构。
- string array 形式的 `imagePullSecrets` 渲染结果与等价的原生 array 一致。
- `imagePullSecrets` 的重复条目在输出中去重，名称解析为空的条目被丢弃。
- 仅有 `generateName` 而无 `name`、`fullname` 时渲染中断。
- 渲染结果中 `apiVersion`、`kind` 位于最前，其余字段符合官方文档顺序。

## 开放问题

- 无。
