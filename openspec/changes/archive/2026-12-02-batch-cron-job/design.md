# batch.cronJob 与 batch.cronJobSpec 设计

## 技术目标

- capability：`batch.cronJob`
- artifact-type：Kubernetes 资源命名模板
- target：`templates/api-resources/Batch/_CronJob.tpl`

## 设计决策

### Decision: 资源身份与字段顺序

- requirements：`batch.cronJob 资源渲染`
- choice：入口设置 `_kind` 为 `CronJob`，固定输出 `apiVersion: "batch/v1"`、`kind: "CronJob"`，随后依次渲染 `metadata`、`spec`，不输出 `status`。
- rationale：字段顺序遵循 Kubernetes 官方 CronJob API；固定资源身份与 `_kind` 约定与 `apps.deployment`、`apps.statefulSet` 一致。

### Decision: metadata 委托

- requirements：`batch.cronJob 资源渲染`
- choice：调用 `definitions.objectMeta`，`fromYaml` 后校验解析错误与非空，再以 `base.field` 和 `base.map` 渲染。
- rationale：规格要求复用 `definitions.objectMeta`；校验方式沿用现有资源模板的必填 map 委托模式。

### Decision: spec 必填与占位委托

- requirements：`batch.cronJob 资源渲染`
- choice：先用 `base.get` 必填模式校验入参 `spec` 缺失或为空；随后以 `.` 调用 `batch.cronJobSpec`，`fromYaml` 后校验解析错误，不校验子模板输出是否非空，再以 `base.field` 和 `base.map` 渲染。
- rationale：规格要求 `spec` 必填且子模板只占位；占位子模板输出为空，若沿用子模板输出非空校验会导致所有渲染失败。空 map 经 `base.map` 渲染为 `{}`。

### Decision: batch.cronJobSpec 占位

- requirements：`batch.cronJobSpec 占位契约`
- choice：新增空占位定义，只保留中文整体契约注释，不读取任何键、不输出任何字段。
- rationale：规格明确要求占位；命名空间 `batch.` 与文件 `_CronJobSpec.tpl` 对齐 Kubernetes API 组结构文件命名。

## 依赖契约

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`consume`
- input：可写 map 上下文，包含 `_kind`、`name` 及 `definitions.objectMeta` 契约声明的 metadata 字段。
- output：ObjectMeta YAML 字段片段；非法入参中断渲染。
- ownership：依赖层负责 annotations、generateName、labels、name、namespace 的来源选择、校验与渲染；本层只设置 `_kind`，校验返回 YAML 并渲染 `metadata` 键。

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list <上下文> "spec" "" "" true`。
- output：`spec` 的 YAML 字符串；路径缺失或为空时中断渲染。
- ownership：依赖层负责来源优先级、别名与必填判定；本层提供字段路径并依赖其结果中断缺失场景。

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` 返回值。
- output：布尔字符串 `"true"` 或 `"false"`。
- ownership：依赖层只识别错误 map 形态；本层负责判定并生成失败消息。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list <key> <已恢复值> "base.map"`。
- output：YAML 键值对；渲染结果为空时不输出。
- ownership：依赖层负责键值序列化与输出格式；本层负责传入恢复后的 map。

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：map，允许空 map。
- output：YAML 字符串；空 map 输出 `{}`；非 map 中断渲染。
- ownership：依赖层负责 map 类型门禁与序列化；本层只作为 `base.field` 的渲染模板参数使用。

### Dependency: `batch.cronJobSpec`

- availability：`unavailable`
- source：`无`
- operation：`add`
- input：与 `batch.cronJob` 相同的可写 map 上下文，`.` 透传。
- output：占位实现返回空字符串；不读取字段、不中断渲染。
- ownership：本 change 在代码边界指定文件新增空占位定义；`CronJobSpec` 字段处理不在本 change 实现。

## 代码边界

### `templates/api-resources/Batch/_CronJob.tpl`

- access：`write`
- operations：`add` 定义 `batch.cronJob`。
- writable-scopes：新增文件全部内容。

### `templates/api-resources/Batch/_CronJobSpec.tpl`

- access：`write`
- operations：`add` 定义 `batch.cronJobSpec` 占位模板。
- writable-scopes：新增文件全部内容。

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`read`
- operations：`consume`

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume`

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume`

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume`

### `templates/base/_types.tpl`

- access：`read`
- operations：`consume`

## 验证设计

- 最小有效输入：上下文包含 `name` 与非空 `spec`，输出依次包含 `apiVersion: "batch/v1"`、`kind: "CronJob"`、`metadata` 和 `spec: {}`，且不包含 `status`。
- 较完整有效输入：上下文补充 `labels`、`annotations`、`namespace` 与任意 `spec`、`status` 内容，`metadata` 与 `definitions.objectMeta` 输出一致，`status` 不输出。
- 关键失败输入：缺少 `spec` 或 `spec` 为空 map 时 `helm template` 中断；占位子模板返回空不导致失败。
