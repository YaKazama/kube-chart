# batch.cronJob 与 batch.cronJobSpec 任务

## 实施

- [x] T1 `templates/api-resources/Batch/_CronJobSpec.tpl`：新增 `batch.cronJobSpec` 空占位定义与中文整体契约注释；对应 Decision「batch.cronJobSpec 占位」。
- [x] T2 `templates/api-resources/Batch/_CronJob.tpl`：新增 `batch.cronJob`，设置 `_kind`，按序渲染 `apiVersion`、`kind`、`metadata`、`spec`，并在委托前完成 `spec` 必填校验；对应 Decision「资源身份与字段顺序」「metadata 委托」「spec 必填与占位委托」。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小 Chart：`name` 与非空 `spec` 输入 → 输出 `apiVersion: "batch/v1"`、`kind: "CronJob"`、`metadata`、`spec: {}`，且无 `status`。
- [x] V2 `/tmp/sd-kube-chart/` 较完整输入：补充 `labels`、`annotations`、`namespace` 与任意 `status` → `metadata` 与 `definitions.objectMeta` 输出一致、`status` 不输出。
- [x] V3 `/tmp/sd-kube-chart/` 关键失败：缺少 `spec` 与 `spec: {}` 两种输入 → `helm template` 中断并提示 `spec` 必填缺失或为空。
