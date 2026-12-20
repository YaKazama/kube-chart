# Gateway API BackendTLSPolicy 模板任务

## 实施

- [x] T1 `templates/base/_env.tpl`：在 `GATEWAY` 下新增 `BACKEND_TLS_POLICY` 常量子树，覆盖 `TARGET_REF`、`VALIDATION`、`LOCAL_OBJECT_REFERENCE`、`SUBJECT_ALT_NAME`、`PRECISE_HOSTNAME`、`ABSOLUTE_URI` 与 `ANNOTATION_KEY`。
- [x] T2 `templates/extensions/gateway-api/Definitions/_LocalObjectReference.tpl`：新增 `gateway-api.definitions.localObjectReference` 与 `.normalize`，处理 `<group>/<kind>/<name>` 抽象引用及核心组空首段。
- [x] T3 `templates/extensions/gateway-api/Definitions/_SubjectAltName.tpl`：新增 `gateway-api.definitions.subjectAltName` 与 `.normalize`，处理类型枚举、条件必填字段及 `<type>:<hostname|uri>` 解析。
- [x] T4 `templates/extensions/gateway-api/Definitions/_LocalPolicyTargetReferenceWithSectionName.tpl`：新增 `gateway-api.definitions.localPolicyTargetReferenceWithSectionName` 与 `.normalize`，处理 `<name>[#sectionName]/<kind>/<group>` 抽象引用及尾随空组。
- [x] T5 `templates/extensions/gateway-api/Definitions/_BackendTLSPolicyValidation.tpl`：新增 `gateway-api.definitions.backendTLSPolicyValidation` 与 `.normalize`，处理两种抽象 validation 格式、`System` 枚举、互斥必填与子结构委托。
- [x] T6 `templates/extensions/gateway-api/PolicySecurity/_BackendTLSPolicySpec.tpl`：新增 `gateway-api.policySecurity.backendTLSPolicySpec`，提级渲染 `targetRefs`、`validation` 与 `options`，处理混写、去空去重、数量限制与同一 target 选择冲突。
- [x] T7 `templates/extensions/gateway-api/PolicySecurity/_BackendTLSPolicy.tpl`：新增 `gateway-api.policySecurity.backendTLSPolicy`，固定资源身份并委托 `definitions.objectMeta` 与 `gateway-api.policySecurity.backendTLSPolicySpec` 渲染。

## 验证

- [x] V1 `BackendTLSPolicy 资源入口与字段提级`：在最小 application Chart 中通过 `helm template` 渲染最小有效平铺输入与缺失必填输入；预期最小输入输出固定 `apiVersion`/`kind`/`metadata`/`spec` 且无 `status`，缺失时中断。加载真实 `templates/base`、`definitions.objectMeta` 与新建模板，不使用 fixture 替代。
- [x] V2 `targetRefs 原生对象与抽象字符串`、`targetRefs 同一目标选择冲突`：渲染原生、抽象与混写等价场景；预期结果一致，覆盖尾随空 group、去空去重、1/16 上限、0/17 中断、同一 target 混用整资源与 `sectionName` 中断及不同 `sectionName` 并存。加载真实新模板与 `base.env`。
- [x] V3 `validation 输入形式与互斥必填`、`SubjectAltName 条件字段与 subject 映射`：渲染原生对象与两种抽象字符串；预期等价，覆盖 `System` 大小写归一与非法值、两者同缺/同存中断、`hostname` 缺失或非法、`subject` 空白分隔、`Hostname`/`URI` 条件字段与缺失/非法、类型枚举归一、去重与 5 项上限。加载真实新模板与 `base.env`。
- [x] V4 `caCertificateRefs 与 LocalObjectReference 简写`、`spec options 渲染`：渲染原生与抽象引用及 `options` 场景；预期等价，覆盖核心组空首段 `/ConfigMap/ca`、去空去重、8 项上限与非法格式、`options` 空省略、16 项上限及非法键/值/类型中断。加载真实新模板与 `base.env`。
- [x] V5 正则边界：使用真实 `base.env` 覆盖典型匹配、尾随空 group、空核心组段、缺省 `@`、空 `subject ()`/`@()` 可选捕获、不匹配字符串与非法输入类型；预期按规格渲染或中断。
