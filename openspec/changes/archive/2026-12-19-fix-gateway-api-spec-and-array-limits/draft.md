---
change-id: fix-gateway-api-spec-and-array-limits
updated_at: "2026-12-19T15:30:30Z"
---

# 修复 gateway-api 模板 spec 取值与数组限制

## 目标

- 修复 `templates/extensions/gateway-api` 下模板的 spec 取值方式，改为与 `deploymentSpec` 一致，直接从 `.` 读取字段。
- 补齐 `templates/extensions/gateway-api` 下所有 array 类型字段的去重、去空与元素数量上限限制。

## 需求

- `templates/extensions/gateway-api` 下的 Spec 模板不再读取 `spec` 键；Route 模板将调用上下文直接作为 Spec 模板的 `.` 透传，Spec 字段与 metadata 字段同层扁平输入，Spec 模板如 `deploymentSpec` 一样直接从 `.` 读取字段。
- `templates/extensions/gateway-api` 下的模板，所有 array 类型的字段均需具备去重、去空、数组元素上限限制。
- 最终的去重、去空以及向下传递上下文前的归一化由各父级模板保证；模板内部只关注字段的校验、渲染、枚举归一化等。
- 数组去重、去空使用 Helm 既有函数实现；array 字段元素超过上限时统一中断报错。
- 实现方式按 `templates/api-resources` 目录下模板的既有模式处理。
- 涉及的 Spec 模板为 `gateway-api.routing.tcpRouteSpec`、`gateway-api.routing.tlsRouteSpec`、`gateway-api.routing.udpRouteSpec`；需检查的 array 字段包括 `parentRefs`、`hostnames`、`rules`、`backendRefs`。
- 数组数量上限按 Gateway API v1.7 规格：`parentRefs` 最多 32 项，`hostnames` 1～1024 项，`rules` 最多 1 项，`backendRefs` 1～16 项；`rules` 保持当前单条规则简写/单元素数组契约。
- Spec 模板以传入上下文为 `.`，Spec 字段位于顶层；失败消息字段路径不含 `spec.` 前缀，注释与示例同步更新为扁平字段直接输入。
- 字符串简写归一化上移到 Spec 父模板，`gateway-api.definitions.parentReference` 与 `gateway-api.definitions.backendRef` 仅接收已归一化的对象 map。
- `parentRefs` 重复父资源选择器经归一化后去重并保留首次出现；同一父资源 `sectionName` 与 `port` 使用不一致仍中断报错。
- `rules` 数组写法中的 `backendRefs` 仅接受对象；规则字符串简写中的后端项由 Spec 父模板归一化为对象 map。

## 非目标

- 暂不涉及 `templates/extensions/gateway-api` 之外模板的改造。

## 验收

- `templates/extensions/gateway-api` 下的 Spec 模板不再提取 `spec` 键，直接从 `.` 读取字段；Route 模板直接透传调用上下文，不读取或校验 `spec` 键。
- `templates/extensions/gateway-api` 下每个 array 类型字段均具有去重、去空与元素数量上限处理，超过上限时中断报错。
- `gateway-api.definitions.parentReference` 与 `gateway-api.definitions.backendRef` 仅接收对象 map，字符串简写由 Spec 父模板完成归一化。

## 开放问题

- 无。
