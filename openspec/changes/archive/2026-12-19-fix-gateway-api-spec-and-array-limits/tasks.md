# 修复 gateway-api 模板 spec 取值与数组限制任务

## 实施

- [x] T1 `templates/extensions/gateway-api/Definitions/_ParentReference.tpl`：将 `gateway-api.definitions.parentReference` 改为仅接收 ParentReference 对象 map，并新增 `gateway-api.definitions.parentReference.normalize` 完成字符串简写到对象 map 的归一化，更新契约注释与示例。
- [x] T2 `templates/extensions/gateway-api/Definitions/_BackendRef.tpl`：将 `gateway-api.definitions.backendRef` 改为仅接收 BackendRef 对象 map，并新增 `gateway-api.definitions.backendRef.normalize` 完成字符串简写到对象 map 的归一化，更新契约注释与示例。
- [x] T3 `templates/extensions/gateway-api/Routing/_TCPRouteSpec.tpl`：删除 `spec` 键提取并直读 `.`；实现 `parentRefs`、`rules`、`backendRefs` 的字符串简写归一化调用、去空、去重与上限校验；失败字段路径去除 `spec.` 前缀并更新契约注释与示例。
- [x] T4 `templates/extensions/gateway-api/Routing/_UDPRouteSpec.tpl`：删除 `spec` 键提取并直读 `.`；实现 `parentRefs`、`rules`、`backendRefs` 的字符串简写归一化调用、去空、去重与上限校验；失败字段路径去除 `spec.` 前缀并更新契约注释与示例。
- [x] T5 `templates/extensions/gateway-api/Routing/_TLSRouteSpec.tpl`：删除 `spec` 键提取并直读 `.`；实现 `parentRefs`、`hostnames`、`rules`、`backendRefs` 的字符串简写归一化调用、去空、去重与上限校验；失败字段路径去除 `spec.` 前缀并更新契约注释与示例。
- [x] T6 `templates/extensions/gateway-api/Routing/_TCPRoute.tpl`：将调用上下文直接透传委托 `gateway-api.routing.tcpRouteSpec`，不解析 `spec` 键；将契约注释与示例更新为扁平透传上下文。
- [x] T7 `templates/extensions/gateway-api/Routing/_UDPRoute.tpl`：将调用上下文直接透传委托 `gateway-api.routing.udpRouteSpec`，不解析 `spec` 键；将契约注释与示例更新为扁平透传上下文。
- [x] T8 `templates/extensions/gateway-api/Routing/_TLSRoute.tpl`：将调用上下文直接透传委托 `gateway-api.routing.tlsRouteSpec`，不解析 `spec` 键；将契约注释与示例更新为扁平透传上下文。

## 验证

- [x] V1 `helm template` TCPRoute/TLSRoute/UDPRoute 渲染：在最小 application Chart 中以合法扁平上下文（Spec 字段与 metadata 字段同层）渲染三种 Route，验证 Spec 模板从 `.` 直读、输出字段顺序与 `useDefaultGateways` 行为；验证上下文缺少必填 `rules` 以及直接调用 Spec 模板仅传 `spec` 包装输入时中断，真实依赖为 Chart 内 `base.*`、`definitions.objectMeta` 与 gateway-api 模板。
- [x] V2 引用简写与 Definitions 输入：渲染含 parentRefs/backendRefs 字符串简写、各后缀形态与显式零权重的场景，验证对象归一化与字段输出；验证非法简写、`/` 后缺少 kind、越界端口/权重、引用缺少 `name`、核心组 Service 缺少 `port` 以及直接向 Definitions 传字符串或 `ref` 包装 map 时中断。
- [x] V3 数组去空、去重与上限：在最小 application Chart 中验证 `parentRefs` 重复选择器去重保留首次、默认值等价去重、同一父资源 `sectionName`/`port` 使用不一致中断、去重后 32 项上限；验证 `rules` 单规则契约、`backendRefs` 空项丢弃/去重/16 项上限及数组写法字符串元素中断；真实依赖为 Chart 内模板，无 fixture。
- [x] V4 TLSRoute hostnames 清洗：验证大小写与空白归一化、空项丢弃、去重、1～1024 项上下限、通配符首标签与 IPv4 拒绝；验证转小写后输出顺序与首项保留；真实依赖为 Chart 内模板，无 fixture。
