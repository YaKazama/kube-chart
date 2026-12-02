# batch.cronJobSpec 与 definitions.jobTemplateSpec 设计

## 技术目标

- capability：`batch.cronJobSpec`
- artifact-type：Kubernetes 结构命名模板
- target：`templates/api-resources/Batch/_CronJobSpec.tpl`

## 设计决策

### Decision: CronJobSpec 字段顺序与可选字段

- requirements：`batch.cronJobSpec 字段渲染`
- choice：以 `.` 为上下文，通过 `base.get` 解析并按 API 参考顺序实现 `concurrencyPolicy`、`failedJobsHistoryLimit`、`jobTemplate`、`schedule`、`startingDeadlineSeconds`、`successfulJobsHistoryLimit`、`suspend`、`timeZone`；可选字段仅在提供时输出，显式 `0` 照常输出。
- rationale：draft 要求官方顺序与全部字段；顺序与本地 v1.36 API 镜像及现有 `apps.deploymentSpec` 的字段顺序约定一致；上下文采用 `release/v1.34` 同名模板的透传模型，字段由 `base.get` 解析，不要求嵌套 `spec`。

### Decision: schedule 正则校验

- requirements：`batch.cronJobSpec 字段渲染`
- choice：在 `base.env` 新增 `BATCH.CRON_JOB.SCHEDULE`；`schedule` 经 `base.string.normalize` 与 `trim` 后使用 `mustRegexMatch` 校验，缺失或失败中断。正则接受 7 个时间宏与 `@reboot`，允许首尾空白；5 字段支持数字、月份/星期名称、范围、列表与正整数步长，名称大小写由 `(?i:...)` 在 Go RE2 中处理。
- rationale：draft 明确要求正则校验；工程规则要求正则常量集中定义于 `base.env`；表达式采用用户确认的参考正则。
- pattern（`_env.tpl` 中的 YAML 双引号标量）：

```yaml
BATCH:
  CRON_JOB:
    # 7 个时间宏与 @reboot，或 5 字段 Linux crontab；名称支持范围、列表与步长，步长为正整数
    SCHEDULE: "^[ \\t]*(?:@(?:yearly|annually|monthly|weekly|daily|midnight|hourly|reboot)|(?:(?:\\*|[0-5]?[0-9](?:-[0-5]?[0-9])?)(?:/[1-9][0-9]*)?)(?:,(?:\\*|[0-5]?[0-9](?:-[0-5]?[0-9])?)(?:/[1-9][0-9]*)?)*[ \\t]+(?:(?:\\*|(?:[01]?[0-9]|2[0-3])(?:-(?:[01]?[0-9]|2[0-3]))?)(?:/[1-9][0-9]*)?)(?:,(?:\\*|(?:[01]?[0-9]|2[0-3])(?:-(?:[01]?[0-9]|2[0-3]))?)(?:/[1-9][0-9]*)?)*[ \\t]+(?:(?:\\*|(?:0?[1-9]|[12][0-9]|3[01])(?:-(?:0?[1-9]|[12][0-9]|3[01]))?)(?:/[1-9][0-9]*)?)(?:,(?:\\*|(?:0?[1-9]|[12][0-9]|3[01])(?:-(?:0?[1-9]|[12][0-9]|3[01]))?)(?:/[1-9][0-9]*)?)*[ \\t]+(?:(?:\\*|(?:0?[1-9]|1[0-2]|(?i:jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec))(?:-(?:0?[1-9]|1[0-2]|(?i:jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)))?)(?:/[1-9][0-9]*)?)(?:,(?:\\*|(?:0?[1-9]|1[0-2]|(?i:jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec))(?:-(?:0?[1-9]|1[0-2]|(?i:jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)))?)(?:/[1-9][0-9]*)?)*[ \\t]+(?:(?:\\*|(?:0?[0-7]|(?i:sun|mon|tue|wed|thu|fri|sat))(?:-(?:0?[0-7]|(?i:sun|mon|tue|wed|thu|fri|sat)))?)(?:/[1-9][0-9]*)?)(?:,(?:\\*|(?:0?[0-7]|(?i:sun|mon|tue|wed|thu|fri|sat))(?:-(?:0?[0-7]|(?i:sun|mon|tue|wed|thu|fri|sat)))?)(?:/[1-9][0-9]*)?)*)[ \\t]*$"
```

### Decision: concurrencyPolicy 枚举

- requirements：`batch.cronJobSpec 字段渲染`
- choice：`concurrencyPolicy` 经 `base.string.normalize` 后非空时经 `base.string.enum` 归一化为 `Allow`、`Forbid`、`Replace`，再以 `base.field` 的允许值列表渲染。
- rationale：工程规则要求枚举先归一化再校验；缺失时不输出，由 API 默认值生效。

### Decision: 数值字段

- requirements：`batch.cronJobSpec 字段渲染`
- choice：`failedJobsHistoryLimit` 与 `successfulJobsHistoryLimit` 使用 `base.int` 与 `base.int.range` 校验 `0..2147483647`；`startingDeadlineSeconds` 校验 `>= 0`；三者均以 `base.int` 渲染，显式 `0` 输出。
- rationale：字段为 integer 且官方语义允许 `0`；历史保留数量为 int32 范围，`startingDeadlineSeconds` 为 int64。

### Decision: suspend 与 timeZone

- requirements：`batch.cronJobSpec 字段渲染`
- choice：`suspend` 仅接受原生 boolean，缺失不输出；`timeZone` 经 `base.string.normalize` 与 `trim` 后非空时以带引号字符串输出。
- rationale：与 `apps.deploymentSpec.paused` 的原生 boolean 处理一致；`timeZone` 格式由 API 校验，本层只处理类型与空值。

### Decision: jobTemplate 委托

- requirements：`batch.cronJobSpec 字段渲染`
- choice：以当前上下文 `.` 直接调用 `definitions.jobTemplateSpec`，不再读取 `jobTemplate` 键或合并上下文；`fromYaml` 后校验解析错误与非空，以 `base.field` 和 `base.map` 渲染。
- rationale：与 `batch.cronJob`、`release/v1.34` 的透传调用模型一致；`jobTemplate` 必填由子模板输出非空保证。

### Decision: JobTemplateSpec 结构与资源身份

- requirements：`definitions.jobTemplateSpec 渲染`
- choice：入口设置 `_kind` 为 `JobTemplateSpec`；`metadata` 以当前上下文委托 `definitions.objectMeta` 并在空输出时省略；`spec` 以同一上下文调用 `batch.jobSpec`，返回空输出时中断。
- rationale：与 `release/v1.34` 的 `definitions.JobTemplateSpec` 一致；`_kind` 使 `definitions.objectMeta` 采用 JobTemplateSpec 的注解、标签来源并省略名称字段。

### Decision: batch.jobSpec 不可用依赖

- requirements：`batch.jobSpec 调用契约`
- choice：只以当前上下文调用 `batch.jobSpec`，不在本 change 创建；验证时在临时 Chart 中提供同名 fixture，返回合法 JobSpec map。
- rationale：draft 明确 `batch.jobSpec` 只占位、不创建；fixture 结果只证明调用方行为。

### Decision: batch.cronJob spec 透传

- requirements：`batch.cronJob 资源渲染`
- choice：`batch.cronJob` 不再解析 `spec` 键或合并上下文，直接以当前上下文调用 `batch.cronJobSpec`，返回非法 YAML 或空 map 时中断。
- rationale：与 `release/v1.34` 和现有 Deployment 调用模型一致；`spec` 必填由子模板必填字段与父级非空校验共同保证。

## 依赖契约

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`consume`
- input：可写 map 上下文，包含 `_kind`、`jobAnnotations`、`jobLabels` 等 metadata 字段。
- output：ObjectMeta YAML 字段片段；非法入参中断渲染。
- ownership：依赖层负责 metadata 字段的来源选择、校验与渲染；本层只设置 `_kind` 并决定空输出省略。

### Dependency: `definitions.jobTemplateSpec`

- availability：`existing`
- source：`templates/api-resources/Definitions/_JobTemplateSpec.tpl`
- operation：`add`
- input：当前上下文。
- output：包含 `metadata`（可选）与 `spec`（必填）的 YAML 字段片段；必填缺失或非法时中断。
- ownership：本 change 新增并实现该模板；`batch.cronJobSpec` 只负责透传委托与输出校验。

### Dependency: `batch.jobSpec`

- availability：`unavailable`
- source：`无`
- operation：`consume`
- input：当前上下文。
- output：合法 JobSpec map；本 change 不提供实现。
- ownership：未来 change 负责实现；本 change 只按契约调用，验证使用同名 fixture。

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`update`
- input：任意占位值。
- output：包含新增 `BATCH.CRON_JOB.SCHEDULE` 的常量 Map。
- ownership：依赖层声明常量结构；本层只新增该键与注释，不改动既有常量。

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list <上下文> <字段路径> [强制类型] [合并模式] [必填]`。
- output：字段 YAML 字符串；必填路径缺失或为空时中断。
- ownership：依赖层负责来源优先级、别名与必填判定；本层提供字段路径与必填标志。

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：YAML 标量原文。
- output：解码后的 string 或空字符串；非标量中断。
- ownership：依赖层负责 YAML 标量解码；本层负责 trim 与后续校验。

### Dependency: `base.string.enum`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`list <字符串> <允许值列表>`。
- output：允许值列表中的官方拼写；未命中中断。
- ownership：依赖层负责大小写不敏感归一化；本层负责提供允许值列表。

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` 返回值。
- output：布尔字符串 `"true"` 或 `"false"`。
- ownership：依赖层只识别错误 map 形态；本层负责生成失败消息。

### Dependency: `base.int`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：整数、整值 float64 或整数字符串。
- output：十进制数字字符串；非法输入中断。
- ownership：依赖层负责整数归一化与 int64 范围校验。

### Dependency: `base.int.range`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：`list <数值> [最小值] [最大值]`。
- output：校验通过的数值；越界中断。
- ownership：依赖层只执行区间校验；本层提供字段范围。

### Dependency: `base.bool`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：bool 或字符串 `true`/`false`。
- output：布尔字符串；非法输入中断。
- ownership：依赖层负责布尔类型校验；本层先校验原生 boolean 文本。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list <key> <值> [渲染模板] [允许值列表]`。
- output：YAML 键值对；渲染结果为空时不输出。
- ownership：依赖层负责序列化与枚举校验；本层负责值与渲染模板选择。

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：map。
- output：YAML 字符串；非 map 中断。
- ownership：依赖层负责 map 类型门禁与序列化；本层只作为 `base.field` 的渲染模板参数。

## 代码边界

### `templates/base/_env.tpl`

- access：`write`
- operations：`update` 新增 `BATCH.CRON_JOB.SCHEDULE` 常量与注释。
- writable-scopes：`APPS` 与 `API_GROUP` 之间新增的 `BATCH` 段；不改动既有常量。

### `templates/api-resources/Definitions/_JobTemplateSpec.tpl`

- access：`write`
- operations：`add` 定义 `definitions.jobTemplateSpec`。
- writable-scopes：新增文件全部内容。

### `templates/api-resources/Batch/_CronJobSpec.tpl`

- access：`write`
- operations：`update` 以完整实现替换 `batch.cronJobSpec` 占位定义。
- writable-scopes：该文件全部内容。

### `templates/api-resources/Batch/_CronJob.tpl`

- access：`write`
- operations：`update` 将 spec 块改为透传当前上下文委托 `batch.cronJobSpec`，空输出时中断。
- writable-scopes：`batch.cronJob` 的 spec 渲染块与对应契约注释。

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`read`
- operations：`consume`

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume`

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume`

### `templates/base/_validate.tpl`

- access：`read`
- operations：`consume`

### `templates/base/_types.tpl`

- access：`read`
- operations：`consume`

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume`

## 验证设计

- 最小有效输入：当前上下文包含 `name` 与 `schedule: "@reboot"`，fixture `batch.jobSpec` 返回合法 map；输出顺序为 `jobTemplate`、`schedule`，`jobTemplate` 含 `metadata` 与 `spec`。
- 较完整有效输入：当前上下文包含 8 个字段，`schedule` 为 `0 9 * * mon-fri/2`，`concurrencyPolicy: "forbid"`，历史保留数量为 `0` 和 `3`，`startingDeadlineSeconds: 0`，`suspend: true`，`timeZone: "Asia/Shanghai"`；输出顺序与官方顺序一致，枚举归一化为 `Forbid`，显式 `0` 输出。
- 关键失败输入：`schedule` 缺失、`schedule: "60 * * * *"`、`schedule: "@sometimes"`、`schedule: "* * * * * *"` 均中断。
- 关键失败输入：`concurrencyPolicy: "Sometimes"`、`failedJobsHistoryLimit: -1`、`suspend: "true"`、fixture `batch.jobSpec` 返回空输出均中断。
