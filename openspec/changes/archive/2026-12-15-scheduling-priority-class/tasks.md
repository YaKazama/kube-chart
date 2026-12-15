# scheduling.priorityClass 任务

## 实施

- [x] T1 `templates/base/_types.tpl`（writable-scopes：紧邻 `base.int` 与 `base.int.positive` 之间新增的 `base.signedInt` 契约注释与 `define` 块）：新增 `base.signedInt`，实现有符号整数文本、符号与前导零归一、int64 闭区间校验与十进制文本返回，并实现 `[base.signedInt]` 失败前缀；对应 `Decision: base.signedInt 契约与实现边界`。
- [x] T2 `openspec/references/core-capabilities.md`（writable-scopes：`## YAML 标量归一化` 节新增的 `base.signedInt` 条目）：在 `base.scalar.int` 之后登记 `base.signedInt` 的入参、归一化、int64 闭区间与返回文本边界；对应 `Decision: integer 字符串规则对齐`。
- [x] T3 `templates/api-resources/Definitions/_ObjectMeta.tpl`（writable-scopes：头部行为说明的 `namespace` 条目，以及 `define "definitions.objectMeta"` 内 `namespace` 输出的 `has $effectiveKind` 排除条件）：在 `namespace` 排除列表新增 `"PriorityClass"` 并同步整体契约注释；对应 `Decision: definitions.objectMeta 的 PriorityClass namespace 排除`、`Requirement: definitions.objectMeta 对 PriorityClass 的 namespace 处理`。
- [x] T4 `templates/api-resources/Scheduling/_PriorityClass.tpl`（writable-scopes：新增文件全部内容）：新增 `scheduling.priorityClass`，设置 `_rkind`/`_kind` 与移除 `_pkind`，输出固定 `apiVersion`、`kind`，按 `description`、`globalDefault`、`metadata`、`preemptionPolicy`、`value` 顺序实现字段处理与失败前缀；对应 `Decision: 目标文件与命名模板归属`、`Decision: 顶层资源身份、固定头部与字段顺序`、`Decision: description、globalDefault 与 preemptionPolicy 处理`、`Decision: value 必填归一化与范围校验`、`Decision: 失败消息归属`。
- [x] T5 `openspec/rules/values-schema.md`（writable-scopes：integer 字段字符串规则所在条目）：把 integer 字符串规则对齐为无符号纯数字字符串并注明带符号字符串仅由 `base.signedInt` 的有符号字段接受，并以 `rg` 确认该条目与 `openspec/references/core-capabilities.md` 的 `base.signedInt` 条目均已存在；对应 `Decision: integer 字符串规则对齐`、`Requirement: integer 字符串规则对齐`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小 Chart（加载真实 `templates/base/_types.tpl` 与 `templates/base/_env.tpl`）：调用 `base.signedInt` 验证 `"0012"`、`"+3"`、`"-007"`、`"-0"`、`"+0"`、`"  -42  "`、原生整数、无小数 `float64`、int64 上下界，以及小数、越界、空串、空白串、仅符号、非数字、bool、数组、map 的 `[base.signedInt]` 失败；对应 `Requirement: base.signedInt 有符号整数归一化`。
- [x] V2 `/tmp/sd-kube-chart/` 最小 Chart（加载真实 `definitions.objectMeta` 及其真实依赖）：验证 `PriorityClass` 身份下输入 `namespace` 时输出不含 `namespace`，并回归其他资源身份的 `namespace` 输出不变；对应 `Requirement: definitions.objectMeta 对 PriorityClass 的 namespace 处理`。
- [x] V3 `/tmp/sd-kube-chart/` 最小 Chart（加载真实 `scheduling.priorityClass` 与真实依赖）：验证最小输入、完整输入（含 `description` 空白、`globalDefault: false`、`preemptionPolicy: never`、`value: "-5"`、`metadata` 全字段）的字段顺序、归一化与 `metadata` 无 `namespace`；验证名称缺失、`globalDefault` 非法、`preemptionPolicy` 非法、`value` 缺失、`null`、空串、空白串、越界、小数与非法类型的失败；对应 `Requirement: 渲染 scheduling.k8s.io/v1 PriorityClass`、`Requirement: PriorityClass 可选字段渲染`、`Requirement: PriorityClass value 校验与渲染`。
