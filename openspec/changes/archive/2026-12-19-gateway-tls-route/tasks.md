# Gateway API TLSRoute 任务

## 实施

- [x] T1 `templates/base/_env.tpl`：在 `GATEWAY` 下新增 `TLS_ROUTE.RULE` 与 `HOSTNAME` 常量，不修改 `UDP_ROUTE`、`TCP_ROUTE` 与其余常量。
- [x] T2 `templates/extensions/gateway-api/Routing/_TLSRouteSpec.tpl`：新建 `gateway-api.routing.tlsRouteSpec`，实现 `parentRefs`、`useDefaultGateways`、`hostnames`、`rules`（含 `name` 与 `backendRefs`）的归一化、校验与输出。
- [x] T3 `templates/extensions/gateway-api/Routing/_TLSRoute.tpl`：新建 `gateway-api.routing.tlsRoute`，固定 `apiVersion`/`kind` 与资源身份，委托 `definitions.objectMeta` 与 `gateway-api.routing.tlsRouteSpec`，校验空输出与解析错误。
- [x] T4 `examples/TLSRoute.yaml`：新建与 `examples/TCPRoute.yaml`、`examples/UDPRoute.yaml` 对等的 TLSRoute 示例，包含 values 结构说明、字符串简写与原生数组两份等价的可复制示例。

## 验证

- [x] V1 真实依赖最小与完整有效渲染：在 `/tmp/sd-kube-chart/gateway-tls-route/` 的最小 application Chart 中本地引用工作区 `kube-chart`，执行 `helm dependency update` 后用 `helm template` 分别渲染最小 TLSRoute、`examples/TLSRoute.yaml` 的字符串简写与原生数组示例及扩展输入（多父引用字符串/对象混写、混合大小写 `useDefaultGateways`、大小写与首尾空白主机名和规则名、多后端权重）；预期资源顶层字段顺序为 `apiVersion`、`kind`、`metadata`、`spec`，`spec` 与嵌套 map 字段按字典序排列（如 `hostnames`、`parentRefs`、`rules`、`useDefaultGateways`，与 TCPRoute、UDPRoute 基线一致），无 `status` 与多余文档分隔符，默认字段省略，主机名与规则名小写归一化，`All|None` 使用官方拼写，父引用按输入顺序且同父选择组合正确，两份示例输出等价。
- [x] V2 真实依赖失败边界：在同一真实依赖的 application Chart 中用 `helm template` 覆盖 `hostnames` 缺失/空/非数组/非字符串元素/空元素/超 253 字符/IP/非法通配符/超 1024 项，`rules` 缺失/为空/非字符串或非单元素对象数组、`backendRefs` 缺失/数量不在 1～16/数组元素非对象/后端引用非法、`parentRefs` 超 32/非数组/同父选择组合不一致/选择器重复/引用非法、`useDefaultGateways` 非法枚举、规则名非法，以及顶层 metadata/spec 缺失或无效 YAML；预期每项以对应模板前缀或校验信息失败并退出非零，不使用依赖替代品。
- [x] V3 规则简写常量与回归：通过真实 `templates/base/_env.tpl` 的 `GATEWAY.TLS_ROUTE.RULE` 在真实依赖的 application Chart 中验证典型匹配（`tls -> tls-stable:443#9, tls-canary:443#1`）、边界匹配（无规则名、大小写与空白）、可选捕获为空、不匹配（含 `>`、悬空箭头、空值）与非法输入类型；并以 `examples/TCPRoute.yaml`、`examples/UDPRoute.yaml` 用 `helm template` 渲染 TCPRoute 与 UDPRoute 基线，预期输出与改动前一致且既有 TCPRoute、UDPRoute 模板无版本控制差异。
