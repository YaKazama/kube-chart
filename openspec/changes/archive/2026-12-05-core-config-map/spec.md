---
updated_at: "2026-12-05T14:38:33Z"
---

# core.configMap 规格

## Purpose

新增 `core.configMap` 能力，供父 Chart 渲染单个 `core/v1` ConfigMap。

## ADDED Requirements

### Requirement: 资源标识与 metadata

系统 MUST 将输入上下文中的 metadata 字段（`name`、`fullname`、`generateName`、`labels`、`annotations`、`namespace` 等）以及可选的 `data`、`binaryData`、`immutable` 渲染为单个 `v1` ConfigMap，并固定输出 `apiVersion: "v1"` 与 `kind: "ConfigMap"`。

#### Scenario: 最小有效输入

- **WHEN** 输入仅包含 `name`
- **THEN** 输出包含 `apiVersion: "v1"`、`kind: "ConfigMap"` 和对应 `metadata.name` 的 ConfigMap

#### Scenario: 输入中的固定字段被忽略

- **WHEN** 输入同时包含自定义 `apiVersion` 或 `kind`
- **THEN** 输出仍使用 `v1` 与 `ConfigMap`，输入值不生效

系统 MUST 将 metadata 完全委托给共享 ObjectMeta 渲染规则；`name`、`fullname`、`generateName` 的优先级和名称生成规则，以及 `labels`、`annotations`、`namespace` 的校验和默认值均由该共享能力负责；无法生成名称或 metadata 字段非法时中断。

#### Scenario: 无可用名称来源

- **WHEN** `name`、`fullname`、`generateName` 均缺失或无法生成有效名称
- **THEN** 渲染中断并报告 metadata 名称错误

#### Scenario: generateName 作为名称来源

- **WHEN** 输入提供 `generateName` 和非空 `labels`，但未提供 `name` 或 `fullname`
- **THEN** 输出 `metadata.generateName`，不输出 `metadata.name`

#### Scenario: metadata 通用字段

- **WHEN** 输入提供 `labels`、`annotations` 或 `namespace`
- **THEN** 输出按共享 ObjectMeta 规则渲染对应字段

#### Scenario: 输出字段顺序

- **WHEN** 输入同时包含 `binaryData`、`data`、`immutable` 和 metadata 字段
- **THEN** 输出顺序为 `apiVersion`、`kind`、`binaryData`、`data`、`immutable`、`metadata`

### Requirement: data 与 binaryData

系统 MUST 支持可选的 `data` 与 `binaryData` 对象字段；字段缺失、为 null 或空字符串时按未提供处理；存在时必须为对象，且每个值必须为 string，否则渲染中断。空对象不输出对应字段。

#### Scenario: data 输出

- **WHEN** 输入提供合法的 `data` 对象
- **THEN** 输出 `data`，键和字符串值原样保留，不对值做 Base64 编码

#### Scenario: binaryData 输出

- **WHEN** 输入提供合法的 `binaryData` 对象
- **THEN** 输出 `binaryData`，每个字符串值按 Base64 编码后输出

#### Scenario: 非法值类型

- **WHEN** `data` 或 `binaryData` 是非 null 的非对象值，或任一值不是 string
- **THEN** 渲染中断并报告对应字段错误

### Requirement: 键校验

系统 MUST 校验 `data` 与 `binaryData` 的所有键：键必须非空，只能由 ASCII 字母、数字、`-`、`_`、`.` 组成，且不得以 `..` 开头；不满足时渲染中断。

#### Scenario: 合法键

- **WHEN** 键为 `foo`、`foo.bar`、`-foo`、`.foo`、`.` 或 `foo..bar`
- **THEN** 渲染继续，键按原样输出

#### Scenario: 非法键

- **WHEN** 键为空、包含字符集之外的字符，或以 `..` 开头（例如 `..foo`、`..`、`...`）
- **THEN** 渲染中断并报告键错误

### Requirement: 文件引用

系统 MUST 支持可选的 `dataFileRefs` 与 `binaryDataFileRefs`，其条目语义与 containers 下的 `*FileRefs` 一致：条目可为数组或 map，`filePath` 必填且必须是从 Chart 根目录可读取的相对路径，`fieldPaths` 可选；不得逃逸 Chart 根目录。

#### Scenario: 文件引用优先

- **WHEN** `dataFileRefs` 或 `binaryDataFileRefs` 产生 YAML 对象
- **THEN** 使用解析结果作为对应字段，忽略内联 `data` 或 `binaryData`

#### Scenario: 空对象结果

- **WHEN** 文件引用产生空对象
- **THEN** 对应字段不输出，且不回退内联字段

#### Scenario: 回退内联字段

- **WHEN** `dataFileRefs` 或 `binaryDataFileRefs` 没有产生结果
- **THEN** 使用内联 `data` 或 `binaryData`

#### Scenario: 文件引用失败

- **WHEN** `filePath` 缺失、为空、为绝对路径、逃逸 Chart 根目录、文件缺失、文件为空、文件不是 YAML map、字段路径未命中，或解析结果为非 null 的非对象值
- **THEN** 渲染中断并报告对应文件引用错误

#### Scenario: 文件引用值编码

- **WHEN** `binaryDataFileRefs` 产生对象
- **THEN** 其中的字符串值与内联 `binaryData` 一样在最终 `binaryData` 渲染时进行 Base64 编码

### Requirement: immutable

系统 MUST 支持可选的 `immutable` 布尔字段；`true` 和 `false` 均按布尔值输出，缺失时不输出，非布尔值中断。

#### Scenario: 显式 false

- **WHEN** 输入提供 `immutable: false`
- **THEN** 输出 `immutable: false`

#### Scenario: 非法 immutable

- **WHEN** `immutable` 不是布尔值或 `true`/`false` 字面量
- **THEN** 渲染中断

## 非目标

- 不输出 `status`、文档分隔符或其他资源。
- 不为 `data` 的值做 Base64 编码。
- 不校验 ConfigMap 在集群中是否存在。
- 不校验 `data` 与 `binaryData` 的键是否重叠。
- 不引入配置级 `key` 的 `*FileRefs` 语义。
