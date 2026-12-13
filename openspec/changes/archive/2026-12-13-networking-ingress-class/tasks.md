# networking.ingressClass 任务

## 实施

- [x] T1 `templates/api-resources/Definitions/_IngressClassParametersReference.tpl`（writable-scopes：新增文件中的 `define "definitions.ingressClassParametersReference"` 及其字段处理）：新增 `definitions.ingressClassParametersReference`，按 `apiGroup`、`kind`、`name`、`namespace`、`scope` 顺序渲染，完成解码、必填判断、`scope` 枚举归一化与 `namespace` 互斥校验；对应 `Decision: definitions.ingressClassParametersReference 字段渲染与互斥校验`。
- [x] T2 `templates/api-resources/Definitions/_ObjectMeta.tpl`（writable-scopes：`define "definitions.objectMeta"` 内 namespace 排除条件与该模板整体契约注释）：在 namespace 排除列表中新增 `IngressClass` 并同步整体契约注释的排除范围说明；对应 `Decision: definitions.objectMeta 的 IngressClass 身份`。
- [x] T3 `templates/api-resources/Networking/_IngressClassSpec.tpl`（writable-scopes：新增文件中的 `define "networking.ingressClassSpec"` 及其字段处理）：新增 `networking.ingressClassSpec`，实现 `controller` 取值校验、`parameters` 缺失/空值判断、对象与抽象字符串形态分派、抽象字符串拆分与位置消歧，并委托 `definitions.ingressClassParametersReference`；对应 `Decision: IngressClassSpec 的 controller 与 parameters 形态分派`、`Decision: parameters 抽象字符串拆分与位置消歧`。
- [x] T4 `templates/api-resources/Networking/_IngressClass.tpl`（writable-scopes：新增文件中的 `define "networking.ingressClass"` 及其字段处理）：新增 `networking.ingressClass`，渲染固定头部、`metadata` 与 `spec`，并校验 `metadata` 含 `name`；对应 `Decision: 顶层资源头部与上下文身份`。

## 验证

- [x] V1 `definitions.ingressClassParametersReference` 字段与互斥：在 `/tmp/sd-kube-chart/` 新建最小 application Chart 并加载真实模板，执行 `helm template` 验证五字段顺序、可选字段省略、`scope` 大小写规范化、`scope: Namespace` 缺 `namespace`、`scope: Cluster` 或缺失却提供 `namespace`、显式空字符串、非法 `scope`、非字符串标量、必填缺失与未知键忽略；对应 `Requirement: 渲染 IngressClassParametersReference`。
- [x] V2 `definitions.objectMeta` 的 `IngressClass` 身份：在 `/tmp/sd-kube-chart/` 最小 application Chart 中加载真实 `templates/api-resources/Definitions/_ObjectMeta.tpl`，执行 `helm template` 验证 `IngressClass` 身份下输入含 `namespace` 时输出无 `namespace`，并回归其他资源身份的 `namespace` 行为；对应 `Requirement: definitions.objectMeta 对 IngressClass 的 namespace 处理`。
- [x] V3 `networking.ingressClassSpec` 的 `parameters` 形态与失败：在 `/tmp/sd-kube-chart/` 最小 application Chart 中加载真实模板与依赖，执行 `helm template` 覆盖对象形态、2 至 5 段抽象字符串、逗号/空格/混合分隔符、首尾空白，以及 1 段、6 段、第 3 段为 scope 且存在第 5 段、空字符串、纯空白、空对象、数字、布尔、数组和 `controller` 缺失；对应 `Requirement: 渲染 IngressClassSpec`、`Requirement: parameters 抽象字符串归一化`。
- [x] V4 `networking.ingressClass` 顶层渲染：在 `/tmp/sd-kube-chart/` 最小 application Chart 中加载真实模板与依赖，执行 `helm template` 验证最小有效输入与完整输入的固定头部、字段顺序、`metadata` 无 `namespace`、无 `status`、`metadata` 带 `labels`/`annotations`，以及 `name` 缺失与 `controller` 缺失的失败场景；对应 `Requirement: 渲染 networking.k8s.io/v1 IngressClass`。
