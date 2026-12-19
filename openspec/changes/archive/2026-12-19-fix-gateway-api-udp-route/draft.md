---
change-id: fix-gateway-api-udp-route
updated_at: "2026-12-19T09:47:32Z"
---

# 修复 gateway-api.routing.udpRoute 约束问题

## 目标

- 检查并修复 `gateway-api.routing.udpRoute` 及子模板、孙模板不符合 openspec 约束的内容。

## 需求

- 检查与修复范围为 `gateway-api.routing.udpRoute` 及其调用链中所有用到的模板，包括共享模板与基础模板（如 `gateway-api.routing.udpRouteSpec`、`gateway-api.definitions.parentReference`、`gateway-api.definitions.backendRef`、`definitions.objectMeta` 与 `base.*` 等）。
- 无预先指定的不符合项清单，按当前 openspec 规则与参考资料中的约束逐项检查。
- 以当前 openspec 规则与参考资料中的约束为检查与修复依据。

## 非目标

- 不调整 `gateway-api.routing.udpRoute` 调用链之外、未被引用的模板。

## 验收

- `gateway-api.routing.udpRoute` 及其调用链中所有用到的模板不再存在不符合 openspec 约束的内容。
- 原本符合 openspec 约束的合法输入行为保持不变。
