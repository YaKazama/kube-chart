---
change-id: core-config-map
updated_at: "2026-12-05T14:38:33Z"
---

# core.configMap

## 目标

- 新增核心能力 `core.configMap`，渲染单个 `v1` ConfigMap。

## 需求

- 能力以根上下文 `.` 调用。
- `apiVersion` 固定为 `v1`，`kind` 固定为 `ConfigMap`；输入中的同名字段不生效，其余字段可选。
- metadata 完全委托 `definitions.objectMeta` 处理；`name`、`fullname`、`generateName` 的优先级和名称生成规则遵循该共享能力；`labels`、`annotations`、`namespace` 等其余 metadata 字段可选。
- 在根上下文加入内部私有控制字段 `_rkind` 与 `_kind`，取值均为 `ConfigMap`，且不进入输出；委托 metadata 前移除 `_pkind`。
- 支持 `data`、`binaryData` 两个对象字段；两个字段的值都必须是 string，非 string 值中断。
- `data` / `binaryData` 的键必须非空，且只能由 ASCII 字母、数字、`-`、`_`、`.` 组成，不得以 `..` 开头；键非法时中断。
- `binaryData` 的每个值在 `binaryData` 最终渲染时进行 Base64 编码；内联值和 `binaryDataFileRefs` 解析值使用同一编码路径。
- 支持 `dataFileRefs`、`binaryDataFileRefs`；只使用 containers 的 `filePath` / `fieldPaths` 语义，不引入配置级 `key`。
- `dataFileRefs` / `binaryDataFileRefs` 的形态、路径边界、字段提取、合并顺序、来源优先级和失败行为与 containers 下的 `*FileRefs` 保持一致；有效结果优先于内联字段，无有效结果时回退内联字段。
- `dataFileRefs` / `binaryDataFileRefs` 的解析结果必须是对象，否则中断。
- metadata 字段、`data`、`binaryData` 或 `*FileRefs` 的类型非法时立即中断并报错。
- `immutable`（boolean，可选）按布尔值输出。

## 期望输入格式

- 调用方以 `.` 作为上下文，直接提供扁平 ConfigMap 字段（如 `name`、`labels`、`annotations`、`namespace`、`data`、`binaryData`）。
- `dataFileRefs`、`binaryDataFileRefs` 的条目形态与 containers 下的 `*FileRefs` 相同，仅使用 `filePath` / `fieldPaths`。

## 约束

- `binaryData` 的 Base64 编码优先复用现有公共模板。

## 决策

- 键校验：测试确认现有 `K8S.DATA_KEY` 只覆盖字符集，不能拒绝 `..` 前缀；采用新的完整 ConfigMap 键正则，并已在 Helm 中验证全部有效/无效键用例。
- `binaryData` 编码：内联值与 `binaryDataFileRefs` 解析值统一在 `binaryData` 最终渲染时编码。
- 文件引用：不引入配置级 `key`，只使用 containers 的 `filePath` / `fieldPaths` 语义。
- metadata：完全委托 `definitions.objectMeta` 处理名称与通用字段；`core.configMap` 不重复判断 name。

## 非目标

- 不渲染 `status`、文档分隔符或 ConfigMap 以外的资源。
- 不为 `data` 的值做 Base64 编码。
- 不校验 ConfigMap 在集群中是否存在。
- 不校验 `data` 与 `binaryData` 的键是否重叠。
- 不支持配置级 `key` 的 `*FileRefs` 语义。

## 验收

- 最小输入仅提供 `name` 时，输出固定的 `apiVersion`、`kind` 和 `metadata.name`。
- `name` / `fullname` / `generateName` 均缺失或 metadata 字段类型非法时渲染中断。
- 输出字段顺序为 `apiVersion`、`kind`、`binaryData`、`data`、`immutable`、`metadata`。
- metadata 名称遵循 `definitions.objectMeta` 的 `name` / `fullname` / `generateName` 规则。
- `data`、`binaryData` 正常输出，`binaryData` 的值为 Base64 文本。
- `data` / `binaryData` 出现非 string 值、非法键或非对象时渲染中断。
- 键为 `.` 时通过；键以 `..` 开头时渲染中断。
- `dataFileRefs` / `binaryDataFileRefs` 能从 Chart 内文件解析并优先于内联字段；无有效结果时回退内联字段。
- `dataFileRefs` / `binaryDataFileRefs` 解析结果中的值同样必须是 string；解析结果不是对象时渲染中断。
- 非法类型、非法路径或文件内容不满足要求时渲染中断。

## 开放问题

<!-- 无。 -->
