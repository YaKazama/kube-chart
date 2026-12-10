# networking.ipAddress 任务

## 实施

- [x] T1 `templates/base/_env.tpl`（writable-scopes：新增键 `K8S.PARENT_REFERENCE`）：在 `K8S` 段新增 `PARENT_REFERENCE: "^([^/\\s]*)/([^/\\s]+)/([^/\\s]*)/([^/\\s]+)$"`；对应 `Decision: 正则常量归属`。
- [x] T2 `templates/base/_k8s.tpl`（writable-scopes：`define "base.name"` 内 `ip` 相关分支、未知模式消息与该模板整体契约注释）：新增 `ip` 模式的 `trim | lower` 标准化、`%` 拒绝、`NET.IPV4`/`NET.IPV6` 校验与未知模式消息更新；对应 `Decision: base.name 的 ip 模式`。
- [x] T3 `templates/api-resources/Definitions/_ObjectMeta.tpl`（writable-scopes：`define "definitions.objectMeta"` 内名称模式选择、namespace 排除条件与该模板整体契约注释）：新增 `IPAddress` → `ip` 名称模式与 namespace 排除；对应 `Decision: definitions.objectMeta 的 IPAddress 身份`。
- [x] T4 `templates/api-resources/Definitions/_ParentReference.tpl`（writable-scopes：新增文件中的 `define "definitions.parentReference"` 及其字段处理）：新增 `definitions.parentReference`，按 `group`、`name`、`namespace`、`resource` 顺序渲染并完成必填与 RFC 校验；对应 `Decision: definitions.parentReference 字段渲染`。
- [x] T5 `templates/api-resources/Networking/_IPAddressSpec.tpl`（writable-scopes：新增文件中的 `define "networking.ipAddressSpec"` 及其字段处理）：新增 `networking.ipAddressSpec`，实现 `parentRef` 取值、形态分派、简写归一化与委托渲染；对应 `Decision: IPAddressSpec 的 parentRef 形态分派`、`Decision: 正则常量归属`。
- [x] T6 `templates/api-resources/Networking/_IPAddress.tpl`（writable-scopes：新增文件中的 `define "networking.ipAddress"` 及其字段处理）：新增 `networking.ipAddress`，渲染固定头部、`metadata` 与 `spec`，并校验 `metadata` 含 `name`；对应 `Decision: 顶层资源头部与上下文身份`。

## 验证

- [x] V1 `base.name` 的 `ip` 模式与 `K8S.PARENT_REFERENCE` 常量：在 `/tmp/sd-kube-chart/` 新建最小 application Chart 并加载真实 `templates/base/_env.tpl` 与 `templates/base/_k8s.tpl`，执行 `helm template` 覆盖 `192.0.2.10`、`2001:DB8::1`、首尾空白、`192.0.2.256`、`192.0.02.1`、`demo-app`、`fe80::1%eth0`、空字符串，并回归 `name`、`rbac`、`apiservice`、`clustertrustbundle`、`label` 的代表性取值；对应 `Requirement: 名称校验的 ip 模式`。
- [x] V2 `definitions.objectMeta` 的 IPAddress 身份：在 `/tmp/sd-kube-chart/` 最小 application Chart 中加载真实 `templates/api-resources/Definitions/_ObjectMeta.tpl`，执行 `helm template` 验证 `name: 2001:DB8::1` 输出小写且无 `namespace`、`name: demo-app` 中断、`Deployment` 身份行为不变；对应 `Requirement: definitions.objectMeta 对 IPAddress 的 namespace 与名称校验`。
- [x] V3 `definitions.parentReference` 直接调用：在 `/tmp/sd-kube-chart/` 最小 application Chart 中加载真实模板，执行 `helm template` 验证四字段顺序、可选字段省略、必填字段缺失、`name` 非 RFC1035、`namespace` 非 RFC1123、非字符串标量中断、对象或数组字段中断与未知键忽略；对应 `Requirement: 渲染 ParentReference`。
- [x] V4 `networking.ipAddressSpec` 的 `parentRef` 形态与失败：在 `/tmp/sd-kube-chart/` 最小 application Chart 中加载真实模板与依赖，执行 `helm template` 覆盖对象形态、`/services//web`、`/services/default/web`、`apps/statefulsets/default/db`、带首尾空白简写，以及段数非法、必填段为空、段内含空白、非对象非字符串、缺失与纯空白；对应 `Requirement: 渲染 IPAddressSpec`、`Requirement: parentRef 字符串简写归一化`。
- [x] V5 `networking.ipAddress` 顶层渲染：在 `/tmp/sd-kube-chart/` 最小 application Chart 中加载真实模板与依赖，执行 `helm template` 验证最小有效输入与完整输入的固定头部、字段顺序、`metadata` 无 `namespace`、`metadata` 带 `labels`/`annotations`，以及 `name` 缺失与 `parentRef` 缺失的失败场景；对应 `Requirement: 渲染 networking.k8s.io/v1 IPAddress`。
