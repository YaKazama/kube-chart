# Gateway API TCPRoute 任务

## 实施

- [x] T1 `templates/base/_env.tpl`：在 `GATEWAY` 下新增 `TCP_ROUTE.RULE` 常量（全量锚定、大小写不敏感的规则简写表达式），不修改 `UDP_ROUTE.RULE` 与其余常量。
- [x] T2 `templates/extensions/gateway-api/_TCPRouteSpec.tpl`：新建 `extensions.gateway-api.tcpRouteSpec`，实现 `parentRefs`、`useDefaultGateways`、`rules`（含 `name` 与 `backendRefs`）的归一化、校验与输出。
- [x] T3 `templates/extensions/gateway-api/_TCPRoute.tpl`：新建 `extensions.gateway-api.tcpRoute`，固定 `apiVersion`/`kind` 与资源身份，委托 `definitions.objectMeta` 与 `extensions.gateway-api.tcpRouteSpec`，校验空输出与解析错误。
- [x] T4 `examples/TCPRoute.yaml`：新建与 `examples/UDPRoute.yaml` 对等的 TCPRoute 示例，包含 values 结构说明、字符串简写与原生数组两份等价的可复制示例。

## 验证

- [x] V1 真实依赖最小与完整有效渲染：在 `/tmp/sd-kube-chart/gateway-tcp-route/` 的最小 application Chart 中本地引用工作区 `kube-chart`，执行 `helm dependency update` 后用 `helm template` 分别渲染最小 TCPRoute、`examples/TCPRoute.yaml` 的字符串简写与原生数组示例及扩展输入（多父引用字符串/对象混写、混合大小写 `useDefaultGateways`、大小写与首尾空白规则名、多后端权重）；预期字段顺序为 `apiVersion`、`kind`、`metadata`、`spec`，无 `status` 与文档分隔符，默认字段省略，`All|None` 使用官方拼写，规则名小写归一化，父引用按输入顺序且同父选择组合正确，两份示例输出等价。fixture 仅提供父 Chart、入口模板与 values，模板与基础能力均使用工作区真实源码。
- [x] V2 真实依赖失败边界：在同一真实依赖的 application Chart 中用 `helm template` 覆盖 `rules` 缺失/为空/非字符串或非单元素对象数组、`backendRefs` 缺失/数量不在 1～16/数组元素非对象/后端引用非法、`parentRefs` 超 32/非数组/同父选择组合不一致/选择器重复/引用非法、`useDefaultGateways` 非法枚举、规则名非法，以及顶层 metadata/spec 缺失或无效 YAML；预期每项以对应模板前缀或校验信息失败并退出非零，不使用依赖替代品。
- [x] V3 规则简写常量与 UDPRoute 回归：通过真实 `templates/base/_env.tpl` 的 `GATEWAY.TCP_ROUTE.RULE` 在真实依赖的 application Chart 中验证典型匹配（`resolve -> tcp-stable:9000#9, tcp-canary:9000#1`）、边界匹配（无规则名、大小写与空白）、可选捕获为空、不匹配（含 `>`、悬空箭头、空值）与非法输入类型；并以 `examples/UDPRoute.yaml` 用 `helm template` 渲染 UDPRoute 基线，预期输出与改动前一致且 `templates/extensions/gateway-api/_UDPRoute.tpl`、`templates/extensions/gateway-api/_UDPRouteSpec.tpl` 无版本控制差异。
