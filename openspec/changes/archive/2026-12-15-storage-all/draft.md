---
change-id: storage-all
updated_at: "2026-12-15T10:45:05Z"
---

# 存储类资源模板

## 目标

- 实现 StorageClass 与 VolumeAttributesClass 两个集群级资源模板，并补齐其引用的 topology definitions 模板。

## 需求

- StorageClass 使用 `storage.storageClass` 作为 values 入口。
  - 字段按以下顺序渲染：`apiVersion`、`kind`、`allowVolumeExpansion`、`allowedTopologies`、`metadata`、`mountOptions`、`parameters`、`provisioner`、`reclaimPolicy`、`volumeBindingMode`。
  - `apiVersion` 固定为 `storage.k8s.io/v1`，`kind` 固定为 `StorageClass`。
  - `allowVolumeExpansion`（boolean，可选）：按 YAML 标量语义解码并校验；缺失、`null` 或空白不输出，显式 `false` 也输出。
  - `allowedTopologies`（TopologySelectorTerm array，可选）：缺失、`null`、空数组或清洗后无有效 term 时不渲染。
  - `metadata`（ObjectMeta，必填）：透传 `.`，由 `definitions.objectMeta` 渲染，且不渲染 `namespace`。
  - `mountOptions`（string array，可选）：只接受 string array，不接受字符串拆分简写；元素必须为 string，经 trim、去空、去重后非空时输出。
  - `parameters`（object，可选）：map[string]string；非 map 中断，键必须为 string，值必须为 string，空 map 不输出；不限制空键、数量与大小。
  - `provisioner`（string，必填）：必填非空。
  - `reclaimPolicy`（string，可选）：大小写不敏感归一化为 `Delete`、`Recycle` 或 `Retain`。
  - `volumeBindingMode`（string，可选）：大小写不敏感归一化为 `Immediate` 或 `WaitForFirstConsumer`。
- VolumeAttributesClass 使用 `storage.volumeAttributesClass` 作为 values 入口。
  - 字段按以下顺序渲染：`apiVersion`、`kind`、`driverName`、`metadata`、`parameters`。
  - `apiVersion` 固定为 `storage.k8s.io/v1`，`kind` 固定为 `VolumeAttributesClass`。
  - `driverName`（string，必填）：trim 后非空；不额外校验驱动名格式。
  - `metadata`（ObjectMeta，必填）：透传 `.`，由 `definitions.objectMeta` 渲染，且不渲染 `namespace`。
  - `parameters`（object，必填）：必填非空 map[string]string；键必须为非空 string，值必须为 string；条目数不超过 512；所有键与值的 UTF-8 字节长度累计不超过 262144；允许空值。
- 两类资源均为 Cluster-scoped。
- 其他模板一并创建：
  - `definitions.topologySelectorTerm`：仅接受 map 上下文；`matchLabelExpressions`（TopologySelectorLabelRequirement array，可选）由本模板去重去空，缺失、`null`、空数组或清洗后无有效 requirement 时不输出该字段，整个 term 返回空输出。
  - `definitions.topologySelectorLabelRequirement`：仅接受 map 上下文；`key` 和 `values` 都必填；`key` 必填非空并使用 `base.labelKey` 校验标签键语法；`values` 为必填非空 string array，元素必须为 string，trim 后去空去重，清理后为空中断；不额外校验标签值语法。
  - 两个 definitions 模板统一接受 map 上下文，由父模板负责清洗。
- array 的去重去空统一由持有字段的模板处理。
- `allowedTopologies` 接受原生 array、string array，或两者条目混用的 array；允许按条目混用，每个条目独立识别，非法条目类型中断。
  - string 条目格式为 `<key> <values ...>`，分隔符为空格或逗号；第 1 段为 `TopologySelectorLabelRequirement` 的 `key`，其余内容为 `values`。
  - 每个字符串条目生成一个 `TopologySelectorTerm`，其 `matchLabelExpressions` 仅包含一个由该字符串解析出的 `TopologySelectorLabelRequirement`。

## 期望输入格式

- `allowedTopologies` 接受原生 array、string array，或两者条目混用的 array。
- string 条目格式为 `<key> <values ...>`，分隔符为空格或逗号；第 1 段为 `TopologySelectorLabelRequirement` 的 `key`，其余内容为 `values`。
- `mountOptions` 只接受 string array，不接受字符串拆分简写。

## 约束

- 按官方文档字段顺序渲染，`apiVersion`、`kind` 置前。
- `apiVersion` / `kind` 使用固定值。
- `metadata` 透传 `.`；`definitions.objectMeta` 不渲染 StorageClass 与 VolumeAttributesClass 的 `namespace`。
- 本次变更仅包含模板及必要的共享模板调整，不包含 values、Schema、示例和用户文档。

## 非目标

- 不更新 `values.yaml`、`values.schema.yaml`、示例和用户文档。

## 验收

- `storage.storageClass` 渲染为 Cluster-scoped StorageClass，`apiVersion` / `kind` 固定，字段顺序与官方文档一致，`metadata` 透传 `.` 且不渲染 `namespace`。
- StorageClass 的 `provisioner` 缺失或为空时校验失败；`allowVolumeExpansion` 显式 `false` 时输出 `false`；`reclaimPolicy` 与 `volumeBindingMode` 大小写不敏感归一化为官方枚举值；`mountOptions` 仅接受 string array 并去空去重；`parameters` 校验 string 键值类型且空 map 不输出。
- `allowedTopologies` 缺失、`null`、空数组或清洗后无有效 term 时不渲染。
- `allowedTopologies` 同时支持原生 array、string array 及条目混用；每个字符串条目按空格或逗号解析，第 1 段为 key、其余为 values，并生成仅含单个 requirement 的 `TopologySelectorTerm`；非法条目类型中断。
- `storage.volumeAttributesClass` 渲染为 Cluster-scoped VolumeAttributesClass，`apiVersion` / `kind` 固定，字段顺序与官方文档一致，`metadata` 透传 `.` 且不渲染 `namespace`。
- VolumeAttributesClass 的 `driverName` 缺失、`null` 或空白时校验失败；`parameters` 缺失、为空、键为空、键值非 string、条目数超过 512 或键值 UTF-8 累计字节超过 262144 时校验失败。
- `definitions.topologySelectorTerm` 与 `definitions.topologySelectorLabelRequirement` 接受 map 上下文并由父模板清洗；`topologySelectorTerm` 的空 `matchLabelExpressions` 不输出字段并返回空输出；`topologySelectorLabelRequirement` 的 `key` 必填并按标签键语法校验，`values` 必填非空且去空去重，清理后为空时中断。
- `definitions.objectMeta` 对 StorageClass 与 VolumeAttributesClass 不渲染 `namespace`。
- array 字段去重去空由持有字段的模板完成。

## 开放问题

- 无
