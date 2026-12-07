---
change-id: core-persistent-volume
updated_at: "2026-12-07T14:14:33Z"
---

# 核心命名模板 core.persistentVolume

## 目标

- 新增命名模板 `core.persistentVolume`，用于渲染 Kubernetes `PersistentVolume` 资源。

## 需求

- 命名模板名称为 `core.persistentVolume`。
- 模板上下文为 `.`。
- 按 Kubernetes 官方文档中的字段顺序渲染字段。
- 不渲染 `status` 字段。
- `metadata` 复用 `definitions.objectMeta` 渲染。
- `metadata` 不得输出 `namespace`。
- spec 子模板接收与 `core.persistentVolume` 相同的 `.` 上下文。
- spec 子模板名称固定为 `core.persistentVolumeSpec`，本 change 只用该名称占位引用，不创建该子模板。

## 期望输入格式

<!-- 只填写用户明确指定的本次特殊限制。 -->

- `{{ include "core.persistentVolume" . }}`，上下文为 `.`。

## 约束

<!-- 只填写用户明确指定的本次特殊限制。 -->

- 渲染字段顺序以 Kubernetes 官方文档为准。
- `metadata` 由 `definitions.objectMeta` 单一来源渲染，不在本模板内另行拼装。

## 非目标

- 不渲染 `status` 字段。
- 不创建 `core.persistentVolumeSpec` 子模板。

## 验收

- 渲染结果包含 `PersistentVolume` 字段，且字段顺序与 Kubernetes 官方文档一致。
- 渲染结果不包含 `status` 字段。
- 渲染结果不包含 `metadata.namespace`。
- `metadata` 内容来自 `definitions.objectMeta` 的输出。

## 开放问题

- 无阻塞性开放问题。
