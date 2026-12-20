---
updated_at: "2026-12-20T10:02:29Z"
---

# Gateway API GatewayClass 模板规格

## Purpose

为 `gateway.networking.k8s.io/v1` 的 `GatewayClass` 提供 Helm library Chart 渲染能力，使调用方能够以扁平字段或原生对象配置策略，并输出符合 Gateway API v1.7 的集群级资源。

## ADDED Requirements

### Requirement: GatewayClass 资源入口与扁平 Spec 渲染

系统 MUST 渲染 `apiVersion` 固定为 `gateway.networking.k8s.io/v1`、`kind` 固定为 `GatewayClass` 的顶层资源，并在与 `metadata` 同层接受 `GatewayClassSpec` 的 `controllerName`、`parametersRef` 与 `description` 字段后输出为 `spec`。系统 MUST NOT 要求输入提供 `spec` 外层键，MUST NOT 渲染 `status`。`GatewayClass` 为集群级资源，系统 MUST NOT 渲染 `metadata.namespace`，输入 `namespace` 时忽略。

#### Scenario: 最小资源渲染

- **WHEN** 调用方提供平铺的 `name` 与 `controllerName` 输入且不包含 `spec` 外层键
- **THEN** 渲染结果包含固定 `apiVersion`、`kind`、`metadata` 与 `spec`，`spec` 下包含 `controllerName`，且不包含 `status` 与 `metadata.namespace`

#### Scenario: 集群级 namespace 省略

- **WHEN** 调用方在输入中提供 `namespace`
- **THEN** `metadata` 不输出 `namespace` 字段

#### Scenario: 必填内容缺失

- **WHEN** `controllerName` 或 metadata 所需名称缺失、为空或类型非法
- **THEN** 渲染中断并报告对应字段错误

### Requirement: controllerName 与 description 校验

系统 MUST 要求 `controllerName` 为必填字符串，去除首尾空白后长度 MUST 为 1～253 字符且 MUST 符合 Gateway API v1.7 `GatewayController` 的域前缀路径格式，并保留原拼写输出；类型非法、为空、格式或长度不符时 MUST 中断渲染。`description` MUST 为可选字符串，去除首尾空白后最长 64 字符；缺失、`null`、空字符串或仅空白时 MUST 省略，类型非法或超过 64 字符时 MUST 中断渲染。

#### Scenario: controllerName 与 description 渲染

- **WHEN** 调用方提供合法的 `controllerName` 与 `description`
- **THEN** 渲染结果的 `spec` 下包含对应的 `controllerName` 与 `description`，且 `controllerName` 保留原拼写

#### Scenario: description 省略

- **WHEN** `description` 缺失、为 `null`、空字符串或仅空白字符串
- **THEN** 渲染结果不包含 `description` 字段

#### Scenario: controllerName 非法

- **WHEN** `controllerName` 缺失、类型非法、为空、超过 253 字符或不是域前缀路径格式
- **THEN** 渲染中断并报告 `controllerName` 字段错误

#### Scenario: description 非法

- **WHEN** `description` 类型非法或去除首尾空白后超过 64 字符
- **THEN** 渲染中断并报告 `description` 字段错误

### Requirement: parametersRef 原生对象与抽象字符串

系统 MUST 接受 `parametersRef` 为原生 `ParametersReference` 对象或抽象字符串 `<name>[#namespace]/<kind>/<group>`，并 MUST 使等价输入渲染结果一致。`parametersRef` 缺失、为 `null` 或仅空白字符串时 MUST 省略该字段；原生对象为空对象、非对象非字符串类型或抽象字符串格式不匹配时 MUST 中断渲染。抽象字符串的 `group` 段必填，核心 API 组使用尾随空段表示，例如 `params/ConfigMap/`；`#namespace` 可选。

#### Scenario: 原生对象与抽象字符串结果一致

- **WHEN** `parametersRef` 分别以原生对象与等价抽象字符串 `<name>[#namespace]/<kind>/<group>` 提供
- **THEN** 两种输入渲染出相同的 `parametersRef` 字段内容

#### Scenario: 核心 API 组与可选 namespace

- **WHEN** 抽象字符串使用尾随空段 `params/ConfigMap/` 或带 namespace 的 `params#infra/ConfigMap/`
- **THEN** 渲染结果分别输出 `group` 为空字符串、可选 `namespace` 为 `infra` 的 `ParametersReference`

#### Scenario: parametersRef 省略

- **WHEN** `parametersRef` 缺失、为 `null` 或仅空白字符串
- **THEN** 渲染结果不包含 `parametersRef` 字段

#### Scenario: 非法 parametersRef 中断

- **WHEN** `parametersRef` 为空对象、类型非法，或抽象字符串不符合 `<name>[#namespace]/<kind>/<group>` 格式
- **THEN** 渲染中断并报告 `parametersRef` 或对应简写错误

### Requirement: ParametersReference 字段校验与归一化

系统 MUST 按 Gateway API v1.7 `ParametersReference` 校验并渲染 `group`、`kind`、`name` 与可选 `namespace`。`group` MUST 为必填字符串，允许空字符串（核心 API 组）或最长 253 字符的 DNS 子域名，非空值转小写输出；`kind` MUST 为必填字符串，1～63 字符、字母开头且仅含字母、数字与内部连字符，保留原拼写；`name` MUST 为必填字符串，1～253 字符，保留原拼写；`namespace` MUST 为可选字符串，1～63 字符的单个 DNS 标签，非空值转小写输出。必填字段缺失、类型非法、超长或字段格式不符时 MUST 中断渲染。

#### Scenario: 核心 API 组空 group 渲染

- **WHEN** `ParametersReference.group` 为空字符串
- **THEN** 渲染结果输出 `group: ""`、`kind` 与 `name`

#### Scenario: 大小写归一化

- **WHEN** `group` 或 `namespace` 包含大写字母
- **THEN** 渲染结果中对应的 `group` 与 `namespace` 转为小写，`kind` 与 `name` 保留原拼写

#### Scenario: 字段校验失败

- **WHEN** `group`、`kind`、`name` 缺失或为空，`group`、`kind`、`name`、`namespace` 类型非法、超长或格式不符
- **THEN** 渲染中断并报告对应字段错误

## 非目标

- 不修改既有 Gateway API 模板的可观察行为。
- 不渲染 `GatewayClass.status`。
- 不校验 `parametersRef` 指向资源在集群中的存在性、实际 scope、类型支持或参数内容；`namespace` 与被引用资源 scope 的对应关系由调用方保证。
- 不实现 `GatewayClass` 之外的其他 Gateway API 资源。
