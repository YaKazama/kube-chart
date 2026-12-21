# Gateway API ListenerSet 支持任务

## 实施

- [x] T1 `templates/extensions/gateway-api/Definitions/_ParentGatewayReference.tpl`：新增 `gateway-api.definitions.parentGatewayReference` 与 `gateway-api.definitions.parentGatewayReference.normalize`，按 `group`、`kind`、`name`、`namespace` 官方顺序完成原生对象校验、归一化与渲染，并实现 `<name>[@namespace][/kind][/group]` 抽象简写解析（拒绝 `:port`/`#sectionName` 段）。
- [x] T2 `templates/extensions/gateway-api/Definitions/_ListenerEntry.tpl`：新增 `gateway-api.definitions.listenerEntry`，以原生对象输入复用 `gateway-api.definitions.listener` 渲染并校验子模板输出。
- [x] T3 `templates/extensions/gateway-api/Infrastructure/_ListenerSetSpec.tpl`：新增 `gateway-api.infrastructure.listenerSetSpec`，按 `parentRef`、`listeners` 顺序实现 `parentRef` 原生对象/抽象简写分支与 `listeners` 必填、原生格式、1～64 项、顺序保持及归一化名称唯一性约束。
- [x] T4 `templates/extensions/gateway-api/Infrastructure/_ListenerSet.tpl`：新增 `gateway-api.infrastructure.listenerSet`，固定 `apiVersion`/`kind`，委托 `definitions.objectMeta` 与 `gateway-api.infrastructure.listenerSetSpec`，忽略并排除 `status`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/gateway-api-listener-set`（`helm template`，真实依赖为本 Chart 正式模板，fixture 仅为最小 application Chart 与 values）：渲染最小与较完整 ListenerSet（`parentRef` 含原生对象与抽象简写及 `edge`、`edge@infra/Gateway/gateway.networking.k8s.io`、`/Kind/`、`//` 等正常路径，含全部可选字段及 1/64 项 listeners 边界），断言官方字段顺序、归一化、嵌套约束、默认值不补全且不含 `status`；覆盖 `ListenerSet 资源渲染`、`ListenerSetSpec 字段渲染`、`parentRef 抽象简写`、`ParentGatewayReference 字段渲染`、`ListenerEntry 字段渲染` 的正常路径。
- [x] V2 `/tmp/sd-kube-chart/gateway-api-listener-set`（`helm template`，真实依赖为本 Chart 正式模板，fixture 仅为最小 application Chart 与 values）：对 `parentRef` 缺失、抽象简写非法（空白、含 `:port`/`#sectionName` 段、`/` 后缺少 kind、不匹配格式、非法输入类型）、`listeners` 及嵌套对象使用字符串简写、必填缺失、`listeners` 0/65 项与名称重复、ParentGatewayReference 字段非法输入断言渲染失败；覆盖 `parentRef 抽象简写`、`原生格式约束`、`ListenerSetSpec 字段渲染`、`ParentGatewayReference 字段渲染` 的失败边界。
- [x] V3 `/tmp/sd-kube-chart/gateway-api-listener-set`（`helm template`，真实依赖为本 Chart 正式模板，fixture 仅为最小 application Chart 与 values）：对 ListenerEntry 的 `name`/`hostname`/`port`/`protocol` 非法、HTTPS/TLS 缺少 `tls`、HTTP/TCP/UDP 提供 `tls`、非 HTTP/HTTPS 提供 `filters` 及嵌套数组上限越界输入断言渲染失败；覆盖 `ListenerEntry 字段渲染` 与 `原生格式约束` 的失败边界。
