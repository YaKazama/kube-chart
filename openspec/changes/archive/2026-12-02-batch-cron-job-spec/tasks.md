# batch.cronJobSpec 与 definitions.jobTemplateSpec 任务

## 实施

- [x] T1 `templates/base/_env.tpl`：新增 `BATCH.CRON_JOB.SCHEDULE` 正则常量与注释（7 个时间宏与 `@reboot`，5 字段名称/范围/列表/步长）；对应 Decision「schedule 正则校验」。
- [x] T2 `templates/api-resources/Definitions/_JobTemplateSpec.tpl`：新增 `definitions.jobTemplateSpec`，设置 `_kind`，按序渲染可选 `metadata` 与必填 `spec`；对应 Decision「JobTemplateSpec 结构与资源身份」。
- [x] T3 `templates/api-resources/Batch/_CronJobSpec.tpl`：以完整实现替换占位定义，通过 `base.get` 解析并按官方顺序渲染 8 个字段，`jobTemplate` 透传委托；对应 Decision「CronJobSpec 字段顺序与可选字段」「schedule 正则校验」「concurrencyPolicy 枚举」「数值字段」「suspend 与 timeZone」「jobTemplate 委托」。
- [x] T4 `templates/api-resources/Batch/_CronJob.tpl`：spec 块改为透传当前上下文委托 `batch.cronJobSpec`，空输出时中断；对应 Decision「batch.cronJob spec 透传」。

## 验证

- [ ] V1 `/tmp/sd-kube-chart/` 最小 Chart：当前上下文含 `name`、`schedule: "@reboot"`，fixture `batch.jobSpec` 返回 map → 输出顺序与字段成立。
- [ ] V2 `/tmp/sd-kube-chart/` 较完整输入：8 字段、`schedule: "0 9 * * mon-fri/2"`、小写枚举、历史保留数量 `0`、`startingDeadlineSeconds: 0`、`suspend: true`、`timeZone` → 名称范围与步长通过、枚举归一化、显式 `0` 与顺序成立。
- [x] V3 `/tmp/sd-kube-chart/` schedule 失败：缺失、`60 * * * *`、`@sometimes`、6 字段 → `helm template` 中断。
- [ ] V4 `/tmp/sd-kube-chart/` 其他失败：非法 `concurrencyPolicy`、负历史值、字符串 `suspend`、fixture 返回空输出 → `helm template` 中断。
