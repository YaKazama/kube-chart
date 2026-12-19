# Gateway API 模板命名任务

## 实施

- [x] T1 `templates/extensions/gateway-api/Definitions/_BackendRef.tpl`：将模板定义、失败前缀与注释示例重命名为 `gateway-api.definitions.backendRef`。
- [x] T2 `templates/extensions/gateway-api/Definitions/_ParentReference.tpl`：将模板定义、失败前缀与注释示例重命名为 `gateway-api.definitions.parentReference`。
- [x] T3 `templates/extensions/gateway-api/Routing/_TCPRouteSpec.tpl`：由旧路径迁入，模板定义与失败前缀改为 `gateway-api.routing.tcpRouteSpec`，更新注释示例及对 `gateway-api.definitions.backendRef`、`gateway-api.definitions.parentReference` 的调用。
- [x] T4 `templates/extensions/gateway-api/Routing/_TCPRoute.tpl`：由旧路径迁入，模板定义与失败前缀改为 `gateway-api.routing.tcpRoute`，更新注释示例及对 `gateway-api.routing.tcpRouteSpec` 的调用。
- [x] T5 `templates/extensions/gateway-api/Routing/_UDPRouteSpec.tpl`：由旧路径迁入，模板定义与失败前缀改为 `gateway-api.routing.udpRouteSpec`，更新注释示例及对 `gateway-api.definitions.backendRef`、`gateway-api.definitions.parentReference` 的调用。
- [x] T6 `templates/extensions/gateway-api/Routing/_UDPRoute.tpl`：由旧路径迁入，模板定义与失败前缀改为 `gateway-api.routing.udpRoute`，更新注释示例及对 `gateway-api.routing.udpRouteSpec` 的调用。
- [x] T7 `templates/extensions/gateway-api/_TCPRouteSpec.tpl`：移除已迁至 `Routing/_TCPRouteSpec.tpl` 的旧文件。
- [x] T8 `templates/extensions/gateway-api/_TCPRoute.tpl`：移除已迁至 `Routing/_TCPRoute.tpl` 的旧文件。
- [x] T9 `templates/extensions/gateway-api/_UDPRouteSpec.tpl`：移除已迁至 `Routing/_UDPRouteSpec.tpl` 的旧文件。
- [x] T10 `templates/extensions/gateway-api/_UDPRoute.tpl`：移除已迁至 `Routing/_UDPRoute.tpl` 的旧文件。
- [x] T11 `examples/TCPRoute.yaml`：将文件头模板调用说明更新为 `gateway-api.routing.tcpRoute`。
- [x] T12 `examples/UDPRoute.yaml`：将文件头模板调用说明更新为 `gateway-api.routing.udpRoute`。
- [x] T13 `openspec/rules/helm-layout/extensions/gateway-api.md`：补充 Gateway API 模板命名与分组规则，覆盖 `gateway-api` 命名起点（不含 `extensions`、仅适用于 gateway-api 项目）、分组目录与官方 10 个 v1 顶级资源映射，以及共用结构归入 `Definitions` 的约定。

## 验证

- [x] V1 示例与行为回归：在 `/tmp/sd-kube-chart/fix-gateway-api-template-name/` 构造最小 application Chart，本地引用工作区 `kube-chart`，以新模板名渲染 `examples/TCPRoute.yaml` 与 `examples/UDPRoute.yaml` 的字符串简写与原生数组示例及扩展输入（多父引用、`useDefaultGateways`、规则名与多后端权重），预期输出与改动前基线一致，字段顺序与校验行为不变；fixture 仅提供父 Chart、入口模板与 values，全部模板使用真实源码。
- [x] V2 命名与失败前缀：在同一真实依赖 Chart 中验证 `Routing/` 路由模板定义名称为 `gateway-api.routing.*`、`Definitions/` 模板名称为 `gateway-api.definitions.*`，模板与示例中不存在 `extensions.gateway-api.*` 引用，旧模板名调用失败；并覆盖非法 `rules`、`parentRefs`、`backendRefs` 等输入，预期退出非零且失败前缀使用新模板名。
- [x] V3 规则文档与项目范围：检查 `openspec/rules/helm-layout.md` → `openspec/rules/helm-layout/extensions.md` 的项目专项规则 `openspec/rules/helm-layout/extensions/gateway-api.md` 已包含 Gateway API 命名起点、仅适用于 gateway-api 项目、分组目录、官方 10 个 v1 顶级资源分组映射及 `Definitions` 共用结构约定，且其他 extensions 项目命名规则未改变。
