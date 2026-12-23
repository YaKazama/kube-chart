---
change-id: cloud-tencent-tke-servcie-config
updated_at: "2026-12-23T14:26:32Z"
---

# 腾讯云 TKE TkeServiceConfig 模板支持

## 目标

- 为 library Chart 提供腾讯云 TKE `TkeServiceConfig`（`cloud.tencent.com/v1alpha1`）原生资源模板支持，按上一轮模板名整理结果创建模板。
- 输出覆盖 [tmp-draft.md](../../../tmp-draft.md) §4.2 的完整字段结构。

## 需求

- 按 `templates/cloud/tencent/Tke/ServiceConfig`、`templates/cloud/tencent/Tke/Definitions` 划分目录：`_TkeServiceConfig.tpl`、`_TkeServiceConfigSpec.tpl` 放 `Tke/ServiceConfig`，其余模板放 `Tke/Definitions`。
- 模板名从 `tencent` 开始并包含目录层级段：
  - `Tke/ServiceConfig/_TkeServiceConfig.tpl` → `tencent.tke.serviceConfig.tkeServiceConfig`、`_TkeServiceConfigSpec.tpl` → `tencent.tke.serviceConfig.tkeServiceConfigSpec`。
  - `Tke/Definitions/_LoadBalancer.tpl` → `tencent.tke.definitions.loadBalancer`、`_L7Listener.tpl` → `tencent.tke.definitions.l7Listener`、`_L4Listener.tpl` → `tencent.tke.definitions.l4Listener`、`_Domain.tpl` → `tencent.tke.definitions.domain`、`_DomainRule.tpl` → `tencent.tke.definitions.domainRule`、`_Session.tpl` → `tencent.tke.definitions.session`、`_L7HealthCheck.tpl` → `tencent.tke.definitions.l7HealthCheck`、`_L4HealthCheck.tpl` → `tencent.tke.definitions.l4HealthCheck`、`_ProxyProtocol.tpl` → `tencent.tke.definitions.proxyProtocol`。
- 只接受原生格式输入，不提供字符串简写。
- `spec.loadBalancer.l7Listeners[].domains[].domain` 的显式空字符串必须渲染为 `domain: ""`，不得省略或按缺失失败；空串表示使用 VIP 作为域名。
- 模板只渲染 `TkeServiceConfig` 资源本体：`apiVersion`、`kind`、`metadata`、`spec`，按 `tmp-draft.md` §4.2 字段顺序输出。
- 不渲染 `status`。
- 字段必填/可选、枚举、版本说明与校验边界以 `tmp-draft.md` §4.2 为准。
- `metadata` 复用 `definitions.objectMeta`；`l7HealthCheck` 与 `l4HealthCheck` 因字段不同拆分为两个模板；`session` 结构一致共用。

## 期望输入格式

- 只接受原生格式。
- `l7Listeners`、`l4Listeners` 与 `metadata` 字段同层输入，不读取 `loadBalancer` 包装键。

## 约束

- 模板命名遵循 [cloud 规则](../../rules/helm-layout/cloud.md)（`<小写厂商>.<能力>`）。
- 按 Kubernetes 官方字段表/`tmp-draft.md` 字段顺序渲染。
- `templates/cloud/tencent/Tke/ServiceConfig/` 只放资源本体与 spec，其余结构放 `templates/cloud/tencent/Tke/Definitions/`。

## 非目标

- 不处理 Ingress 注解渲染（`ingress.cloud.tencent.com/*` 由 Ingress 的 `annotations` 原样承载）。
- 不实现 `tmp-draft.md` 之外的其他腾讯云资源模板。
- 不实现或渲染 `status`。

## 验收

- `templates/cloud/tencent/Tke/ServiceConfig/` 与 `templates/cloud/tencent/Tke/Definitions/` 下提供 `tmp-draft.md` §4.2 对应模板文件与 `define` 名称。
- 原生输入渲染出的 YAML 字段顺序与 `tmp-draft.md` §4.2 一致，不含 `status`。
- 必填、枚举、互斥等失败边界按 `tmp-draft.md` §4.2 中断渲染。

## 开放问题

- 无
