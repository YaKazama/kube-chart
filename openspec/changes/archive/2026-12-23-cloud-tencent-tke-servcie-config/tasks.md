# 腾讯云 TKE TkeServiceConfig 模板支持任务

## 实施

- [x] T1 `templates/cloud/tencent/Tke/Definitions/_Session.tpl`：新增 `tencent.tke.definitions.session`，按 `enable`、`sessionExpireTime` 顺序完成必填布尔、整数字段与 L4 范围校验。
- [x] T2 `templates/cloud/tencent/Tke/Definitions/_L7HealthCheck.tpl`：新增 `tencent.tke.definitions.l7HealthCheck`，按官方顺序完成 L7 健康检查字段、枚举、范围与 `intervalTime`/`timeout` 约束。
- [x] T3 `templates/cloud/tencent/Tke/Definitions/_L4HealthCheck.tpl`：新增 `tencent.tke.definitions.l4HealthCheck`，按官方顺序完成 L4 健康检查字段、`checkType=HTTP` 要求 `httpVersion`、范围与 `timeout` 约束。
- [x] T4 `templates/cloud/tencent/Tke/Definitions/_ProxyProtocol.tpl`：新增 `tencent.tke.definitions.proxyProtocol`，完成可选 `enable` 布尔字段渲染。
- [x] T5 `templates/cloud/tencent/Tke/Definitions/_DomainRule.tpl`：新增 `tencent.tke.definitions.domainRule`，按 `url`、`forwardType`、`session`、`scheduler`、`healthCheck` 顺序完成字段校验与 `forwardType`/`checkType` 约束，并委托 `session`、`l7HealthCheck`。
- [x] T6 `templates/cloud/tencent/Tke/Definitions/_Domain.tpl`：新增 `tencent.tke.definitions.domain`，完成必填 `domain`（显式空字符串渲染 `domain: ""`）、`http2` 与 `rules` 数组边界，并委托 `domainRule`。
- [x] T7 `templates/cloud/tencent/Tke/Definitions/_L7Listener.tpl`：新增 `tencent.tke.definitions.l7Listener`，按官方顺序完成字段、枚举、端口范围、`keepaliveEnable`/`snatEnable` 约束，并委托 `domain`。
- [x] T8 `templates/cloud/tencent/Tke/Definitions/_L4Listener.tpl`：新增 `tencent.tke.definitions.l4Listener`，按官方顺序完成字段、枚举、`idleConnectTimeout` 协议约束，并委托 `session`、`l4HealthCheck`、`proxyProtocol`。
- [x] T9 `templates/cloud/tencent/Tke/Definitions/_LoadBalancer.tpl`：新增 `tencent.tke.definitions.loadBalancer`，完成 `l7Listeners`/`l4Listeners` 至少一个非空与原生对象数组校验，并委托两个监听器模板。
- [x] T10 `templates/cloud/tencent/Tke/ServiceConfig/_TkeServiceConfigSpec.tpl`：新增 `tencent.tke.serviceConfig.tkeServiceConfigSpec`，透传上下文并展平 `loadBalancer`，将 `l7Listeners`/`l4Listeners` 提升至与 `metadata` 同层后委托 `loadBalancer`。
- [x] T11 `templates/cloud/tencent/Tke/ServiceConfig/_TkeServiceConfig.tpl`：新增 `tencent.tke.serviceConfig.tkeServiceConfig`，固定 `apiVersion`/`kind`，设置资源身份，委托 `definitions.objectMeta` 与 `tkeServiceConfigSpec`，忽略并排除 `status`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/cloud-tencent-tke-servcie-config`（`helm template`，真实依赖为本 Chart 正式模板，fixture 仅为最小 application Chart 与 values）：渲染最小与较完整 TkeServiceConfig（顶层 `l7Listeners`/`l4Listeners`、显式 `domain: ""`、全部可选字段、枚举归一化与边界值），断言官方字段顺序、不补全默认值且不含 `status`；覆盖各 Requirement 的正常路径。
- [x] V2 `/tmp/sd-kube-chart/cloud-tencent-tke-servcie-config`（`helm template`）：对必填缺失、对象字段字符串简写、数组元素非对象、枚举与数值范围非法、`keepaliveEnable`/`snatEnable` 冲突、`intervalTime`/`timeout` 冲突、`forwardType`/`checkType` 冲突、`checkType=HTTP` 缺少 `httpVersion`、`httpCheckDomain` 为空、仅以 `loadBalancer` 包装键提供监听器与顶层 `l7Listeners`/`l4Listeners` 均缺失或为空断言渲染失败；覆盖对应 Requirement 的失败边界。
