# storagemigration.storageVersionMigration 任务

## 实施

- [x] T1 `templates/api-resources/Definitions/_GroupResource.tpl`：新增 `definitions.groupResource`，按 `group`、`resource` 顺序完成 `base.get` 取值、`base.string.normalize` 解码与 trim、空值/空白值与直接上下文键存在性判定、`quote` 加 `base.rawString` 经 `base.field` 双引号输出及必填/非 string 中断，并补齐契约注释；对应 `Decision: GroupResource 字段闭环与显式空值处理`、`GroupResource 字段解析与渲染`。
- [x] T2 `templates/api-resources/Definitions/_ObjectMeta.tpl`：在 `definitions.objectMeta` 的 namespace 排除条件与契约注释排除清单中加入 `StorageVersionMigration`，其余逻辑不变；对应 `Decision: objectMeta namespace 排除`、`ObjectMeta 对 StorageVersionMigration 省略 namespace`。
- [x] T3 `templates/api-resources/Storagemigration/_StorageVersionMigrationSpec.tpl`：新增 `storagemigration.storageVersionMigrationSpec`，实现 `resource` 的 `base.get` 读取与空输出短路、`fromYaml` map/string 分支、空 map 中断、字符串解码 trim 与 `SPLIT.SPACE_COMMA` 的 `mustRegexSplit` 两段解析（空段仅 `""`/`''`、非空段拒绝引号、非法段数/空段中断）、构造 map 委托 `definitions.groupResource` 并检查错误/空结果后以 `base.field` 配 `base.map` 输出，补齐契约注释；对应 `Decision: StorageVersionMigrationSpec resource 归一化`、`StorageVersionMigration spec 的 resource 归一化`。
- [x] T4 `templates/api-resources/Storagemigration/_StorageVersionMigration.tpl`：新增 `storagemigration.storageVersionMigration`，设置 `_kind`/`_rkind` 为 `StorageVersionMigration` 并移除 `_pkind`，固定输出 `apiVersion: "storagemigration.k8s.io/v1beta1"` 与 `kind: "StorageVersionMigration"`，按顺序委托 `definitions.objectMeta` 渲染 `metadata`（检查解析错误与非空、不额外检查 `name`）与 `storagemigration.storageVersionMigrationSpec` 渲染可选 `spec`（检查错误、空结果省略），不输出 `status`，补齐契约注释；对应 `Decision: StorageVersionMigration 顶层字段闭环`、`StorageVersionMigration 顶层资源渲染`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 新建最小 application Chart（真实依赖 `base/*`、本次新增模板与 `definitions/_ObjectMeta.tpl`）：执行最小有效场景，`storageVersionMigration` 仅含 `metadata.name` 与原生 `resource` map（`group`、`resource`），验证固定 `apiVersion`/`kind`、`metadata` 输出、`spec.resource` 字段与无 `status`；验证 `definitions.groupResource` 直接上下文的常规双引号输出。对应验证设计最小有效输入。
- [x] V2 同一隔离 Chart 执行较完整有效场景：顶层输入含 `status`、`namespace`、`labels`、`annotations`、仅 `generateName` 加有效 `labels` 以及空格/逗号/混用/首尾空白/`""` 与 `''` 空段的 `resource` 简写；验证 `status` 忽略、metadata 不输出 `namespace`、允许 `generateName`；验证 `definitions.groupResource` 的 `.Values`/`.Context` 优先级、别名优先级、空别名回退、显式空字符串不阻止低优先级回退、直接上下文空值/空白值/空别名与低优先级空白值渲染 `""`。对应验证设计较完整有效输入。
- [x] V3 同一隔离 Chart 执行关键失败场景：`resource` 空 map `{}`、数字/列表/布尔类型、1 段/3 段简写、未加引号空段、非空段带引号或引号内含分隔符；`definitions.groupResource` 缺失/null/非 string 字段与直接上下文无键时的低优先级空字符串；顶层 metadata 无效输入；验证全部中断渲染。对应验证设计关键失败输入。
