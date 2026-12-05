# batch.job 设计

## 技术目标

- capability：`batch.job`
- artifact-type：`Helm 命名模板`
- target：`templates/api-resources/Batch/_Job.tpl` 中的 `batch.job`

## 设计决策

### Decision: 顶层资源结构参考 apps.deployment

- requirements：`渲染 batch/v1 Job 顶层资源`
- choice：新增 `batch.job`，固定渲染 `apiVersion: "batch/v1"` 与 `kind: "Job"`，随后依次渲染 `metadata` 与 `spec`；不输出 `status`、文档分隔符或其他资源。
- rationale：`apps.deployment` 是用户指定的参考结构；`Job` 在该结构中属于顶层资源，字段顺序与固定身份由模板自身收口。

### Decision: 委托既有 metadata 与 JobSpec 能力

- requirements：`渲染 batch/v1 Job 顶层资源`
- choice：在调用子模板前将 `_kind` 与 `_rkind` 原地设置为 `Job`；以 `.` 透传当前上下文调用 `definitions.objectMeta` 与 `batch.jobSpec`，对返回字符串使用 `fromYaml` 恢复并通过 `base.isFromYamlError` 排除解析错误，空结果中断，非空结果交 `base.field` 以 `base.map` 渲染。
- rationale：复用既有 metadata 与 JobSpec 能力，避免重复字段逻辑；`_rkind=Job` 同时让下游 PodSpec 沿用该资源身份的 `restartPolicy` 默认值与枚举边界。

## 依赖契约

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`consume`
- input：当前可写 map 上下文；`_kind` 与 `_rkind` 已设置为 `Job`，其余 metadata 输入按该模板契约平铺。
- output：ObjectMeta YAML 字段片段；无法生成非空 metadata 时由依赖层中断。
- ownership：依赖层负责 metadata 字段取值、名称、标签、注解与类型校验；本层负责 YAML 解析错误保护和非空校验。

### Dependency: `batch.jobSpec`

- availability：`existing`
- source：`templates/api-resources/Batch/_JobSpec.tpl`
- operation：`consume`
- input：当前可写 map 上下文，JobSpec 与 Pod 字段平铺；`containers` 必填以生成非空 `template`。
- output：JobSpec YAML 字段片段；`containers` 缺失、`template` 为空或依赖层失败时中断。
- ownership：依赖层负责 JobSpec 字段取值、类型、枚举、范围与字段顺序；本层负责 YAML 解析错误保护和非空校验。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list "metadata" <map> "base.map"` 与 `list "spec" <map> "base.map"`。
- output：以对应 key 开头的 YAML 字段片段；输入为空时不输出。
- ownership：依赖层负责字段渲染与 map 类型门禁；本层只在解析结果非空后调用。

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` 的返回值。
- output：布尔字符串 `"true"` 或 `"false"`。
- ownership：依赖层只识别 Helm 的 YAML 解析错误形态；本层据结果决定中断或继续。

## 代码边界

### `templates/api-resources/Batch/_Job.tpl`

- access：`write`
- operations：`add batch.job`
- writable-scopes：`batch.job` 命名模板及其紧邻契约注释

### `templates/api-resources/Apps/_Deployment.tpl`

- access：`read`
- operations：`consume`（顶层资源结构与失败边界参考）

### `templates/api-resources/Batch/_JobSpec.tpl`

- access：`read`
- operations：`consume`（JobSpec 渲染依赖）

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`read`
- operations：`consume`（ObjectMeta 渲染依赖）

## 验证设计

- 最小有效场景：在 `/tmp/sd-kube-chart/` 新建最小 application Chart，加载 `batch.job` 与真实依赖；输入 `name` 与含 `name`、`image` 的 `containers`（不含 `restartPolicy`），执行 `helm template`，断言顶层字段顺序为 `apiVersion`、`kind`、`metadata`、`spec`，`spec.template.spec.restartPolicy` 为 `Never`，且无 `status`。
- 较完整有效场景：加入 `namespace`、`labels`、`annotations`、`podAnnotations` 与 `completions`、`parallelism`、`backoffLimit`、`ttlSecondsAfterFinished`、`suspend`，并在输入中额外提供 `status`；断言扩展字段按 API 顺序渲染且 `status` 不进入输出。
- 关键失败场景：分别省略 `name` 与 `generateName`、省略 `containers`、提供空 `containers`；断言 `helm template` 失败且不产生部分 Job 输出。
- fixture 边界：使用真实 `definitions.objectMeta`、`batch.jobSpec` 及基础模板；该隔离 Chart 只证明当前模板行为，不替代 `/opsx:ck:publish`。
