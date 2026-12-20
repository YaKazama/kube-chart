---
change-id: gateway-api-gateway-class
updated_at: "2026-12-20T10:01:52Z"
---

# Gateway API GatewayClass 模板

## 目标

- 为 `gateway.networking.k8s.io/v1` 的 `GatewayClass` 提供 Helm library Chart 模板渲染能力。
- `GatewayClass` 涉及的模板若不存在，本次一并创建。

## 需求

- 覆盖 `GatewayClass` 顶层资源及其 `spec` 涉及的模板，模板若不存在则一并创建。
- `GatewayClass` 固定渲染 `apiVersion: gateway.networking.k8s.io/v1` 与 `kind: GatewayClass`，`metadata` 委托既有 `definitions.objectMeta` 渲染，`spec` 必填；不渲染 `status`。
- `GatewayClass` 为集群级资源，`metadata.namespace` 不输出。
- `spec` 字段提级到与 `metadata` 同层输入，values 中不出现 `spec` 外层键，与 `apps.deployment` 及既有扁平输入模板一致；渲染输出包含 `spec`。
- `GatewayClassSpec` 字段：
  - `controllerName` 必填，为 `GatewayController` 域前缀路径，1～253 字符；按官方模式校验并保留原拼写。
  - `parametersRef` 可选，接受原生 `ParametersReference` 对象或抽象字符串；两种形式等价输入渲染结果一致。
  - `description` 可选字符串，最长 64 字符；缺失、null 或空白时省略。
- `parametersRef` 接受原生对象或抽象字符串；抽象字符串格式为 `<name>[#namespace]/<kind>/<group>`。
- `ParametersReference` 字段：
  - `group` 必填，允许空字符串（核心 API 组）或 DNS 子域名，最长 253 字符；非空值转小写。
  - `kind` 必填，1～63 字符、字母开头，保留原拼写。
  - `name` 必填，1～253 字符，保留原拼写。
  - `namespace` 可选，1～63 字符单个 DNS 标签，转小写。
- `parametersRef` 抽象字符串的 `group` 必填；为空字符串（核心 API 组）时使用尾随空段，如 `params/ConfigMap/`；`#namespace` 可选。
- 必填、可选、校验与归一化以 Gateway API v1.7 官方文档分析结论为准；必填缺失、类型非法、超长或字段格式非法时中断渲染。
- 参考 Gateway API v1.7 规范：
  - <https://gateway-api.sigs.k8s.io/reference/api-spec/1.7/spec/#gatewayclass>
  - <https://gateway-api.sigs.k8s.io/reference/api-spec/1.7/spec/#gatewayclassspec>
  - <https://gateway-api.sigs.k8s.io/reference/api-spec/1.7/spec/#gatewaycontroller>
  - <https://gateway-api.sigs.k8s.io/reference/api-spec/1.7/spec/#parametersreference>

## 期望输入格式

<!-- 只填写用户明确指定的本次特殊限制。 -->

- `parametersRef` 抽象字符串：`<name>[#namespace]/<kind>/<group>`；`group` 必填，为空字符串时使用尾随空段，如 `params/ConfigMap/`。

## 约束

- 模板归属按分析确定：
  - `Infrastructure`：`gateway-api.infrastructure.gatewayClass`、`gateway-api.infrastructure.gatewayClassSpec`。
  - `Definitions`：`gateway-api.definitions.parametersReference`、`gateway-api.definitions.parametersReference.normalize`。
- 复用既有 `definitions.objectMeta` 与 `base` 能力，不重复实现；将 `GatewayClass` 纳入 `definitions.objectMeta` 的集群级资源处理，使 `metadata.namespace` 不输出。
- 涉及的子模板与孙模板按 Gateway API v1.7 官方文档解析确定，覆盖 `GatewayClass`、`GatewayClassSpec`、`ParametersReference` 与既有 `ObjectMeta`。
- 不处理 `status`。

## 非目标

- 不修改既有 Gateway API 模板的行为。
- 不渲染 `GatewayClass.status`。
- 不校验 `parametersRef` 指向资源的存在性、实际 scope、类型支持或参数内容；`namespace` 与被引用资源 scope 的对应关系由调用方保证。

## 验收

- `GatewayClass` 资源入口、Spec 与官方文档涉及的全部缺失关联模板均已创建并可渲染；集群级 `metadata` 不输出 `namespace`。
- `spec` 字段扁平输入，values 中无需 `spec` 外层键，渲染输出包含 `spec`；`controllerName` 必填并按官方模式校验，`description` 可选且最长 64 字符。
- `parametersRef` 原生对象与 `<name>[#namespace]/<kind>/<group>` 抽象字符串渲染结果一致，并满足官方文档规定的必填、可选、校验与归一化要求；空 group 使用尾随空段表示。
- 不渲染 `GatewayClass.status`。

## 开放问题

- 无。
