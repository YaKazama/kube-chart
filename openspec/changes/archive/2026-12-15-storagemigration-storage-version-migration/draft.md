---
change-id: storagemigration-storage-version-migration
updated_at: "2026-12-15T13:32:42Z"
---

# storagemigration.storageVersionMigration

## 目标

- 新增顶层模板 `storagemigration.storageVersionMigration` 及其相关模板。
- 让 `storagemigration.storageVersionMigration` 的 `metadata` 通过 `definitions.objectMeta` 渲染且不输出 `namespace`。

## 需求

- `storagemigration.storageVersionMigration` 为顶层模板，字段顺序按 Kubernetes API：`apiVersion`、`kind`、`metadata`、`spec`。
- `apiVersion` 固定为 `storagemigration.k8s.io/v1beta1`，`kind` 固定为 `StorageVersionMigration`。
- `metadata` 以当前上下文透传 `.` 委托 `definitions.objectMeta`；结果必须是非空合法 map，允许仅提供 `generateName`，不额外强制 `metadata.name`。
- `definitions.objectMeta` 按资源身份不为 `StorageVersionMigration` 输出 `namespace`。
- `spec` 可选，为空时不渲染。
- 涉及模板：
  - `storagemigration.storageVersionMigration`
  - `storagemigration.storageVersionMigrationSpec`
  - `definitions.groupResource`
- `storagemigration.storageVersionMigrationSpec` 仅渲染 `resource`（GroupResource）；`resource` 缺失、为 `null`、空字符串或仅空白时不输出，`spec` 为空且顶层不渲染。
- `resource` 已提供但为空 map `{}`、类型既非 map 也非 string，或字符串简写格式不匹配时中断渲染。
- `definitions.groupResource` 仅渲染 `group` 与 `resource`（string），顺序为 `group`、`resource`；不校验枚举或额外格式。
- `definitions.groupResource` 的 `group` 与 `resource` 必填，缺失、`null` 或非 string 中断；显式空字符串允许并渲染为 `""`。
- `group` 与 `resource` 按 YAML 标量语义解码并 trim；空白值渲染为 `""`，非空值统一双引号输出。
- `definitions.groupResource` 的非空值按 `base.get` 的四层来源与同级别名规则取值，低优先级非空值仍可回退命中；同源内空别名仍回退规范键。
- 当 `base.get` 未取得有效非空值时，若传入 `definitions.groupResource` 的直接上下文 map 存在非 `null` 的 `group`/`groupAlias` 或 `resource`/`resourceAlias`，该字段渲染为 `""`；否则按必填缺失中断。
- 显式空字符串不阻止低优先级非空值回退；低优先级来源中的空字符串仍按 `base.get` 未命中处理，不作为直接上下文显式空值渲染依据。

## 期望输入格式

- `storagemigration.storageVersionMigrationSpec.resource` 支持原生 GroupResource map 或抽象 string。
- 原生 map 的字段 `group`、`resource` 为 string；显式空字符串 `""` 需要渲染。
- 抽象 string 格式为 `<resource> <group>`：
  - 固定 2 段，资源在前、API group 在后。
  - 段间使用一个或多个空格或逗号分隔，可混用；首尾空白忽略。
  - 空段仅接受 `""` 或 `''`；两段均为空值允许。
  - 非空段为不含空格或逗号的裸 token；非空段不接受引号包裹，也不支持引号内含空格或逗号。
  - 少于/多于 2 段、存在未加引号的空段、非空段带引号或无法分割为 2 段时中断。

## 约束

- API group 目录使用 `templates/api-resources/Storagemigration`。
- 为避免 `metadata` 输出 `namespace`，修改共享模板 `definitions.objectMeta` 的集群级资源排除列表，不在顶层模板中 `omit "namespace"`。
- 复用现有 `base.env` 的 `SPLIT.SPACE_COMMA` 解析 `resource` 简写，不新增 `base.env` 常量；不修改 `base.get`，直接上下文键存在性判定由 `definitions.groupResource` 自身完成。
- `storagemigration.storageVersionMigration` 不读取、不校验、不输出 `status`。

## 非目标

- 不渲染 `status`。
- 不校验 `group` 或 `resource` 的 Kubernetes 名称格式，也不引入未在 API 中定义的枚举。

## 验收

- `storagemigration.storageVersionMigration` 为顶层模板，固定输出 `apiVersion: "storagemigration.k8s.io/v1beta1"` 和 `kind: "StorageVersionMigration"`。
- `metadata` 经 `definitions.objectMeta` 渲染，StorageVersionMigration 身份下不输出 `namespace`；允许仅提供 `generateName`。
- 顶层不输出 `status`，输入中存在 `status` 时忽略。
- `storagemigration.storageVersionMigrationSpec` 在 `resource` 缺失、`null`、空字符串或仅空白时返回空内容，顶层不渲染 `spec`。
- `storageVersionMigrationSpec.resource` 支持 GroupResource map 与 `<resource> <group>` 抽象 string；空 map `{}`、类型非法或简写格式不匹配时中断。
- 抽象 string 的空段可通过 `""` 或 `''` 表示，非空段为裸 token；非空段带引号、引号内含分隔符、非法段数或未加引号的空段中断。
- `definitions.groupResource` 渲染 `group` 与 `resource`，两者必填、默认 trim、始终双引号输出；直接上下文存在非 `null` 的规范键或同级别名且无有效非空值时渲染为 `""`，否则必填缺失中断。
- `definitions.groupResource` 非空值遵守四层来源与别名优先级，显式空值不阻止低优先级非空值回退；低优先级来源的空值按未命中处理。

## 开放问题

- 无。
