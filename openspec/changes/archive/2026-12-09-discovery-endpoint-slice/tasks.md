# discovery.endpointSlice 任务

## 实施

- [x] T1 `templates/api-resources/Discovery/_EndpointSlice.tpl`（writable-scopes：新增文件中的 `define "discovery.endpointSlice"` 及字段处理）：新增 `discovery.endpointSlice` 模板，渲染固定 `apiVersion`/`kind`、`addressType`、`endpoints`、`metadata` 与 `ports`；对应 `Decision: 资源头部与上下文身份`、`Decision: addressType 归一化`、`Decision: endpoints 回收`、`Decision: ports 回收`。

## 验证

- [x] V1 `templates/api-resources/Discovery/_EndpointSlice.tpl` 最小与完整有效输入：在 `/tmp/sd-kube-chart/` 新建最小 application Chart，使用 `definitions.endpoint` fixture（fixture 仅证明本模板调用行为），执行 `helm template`，验证字段顺序、固定字段、`metadata`、`addressType` 大小写归一化、`endpoints` 缺失/空为 `[]`、endpoints/ports 去重去空及 ports 渲染；对应 `Decision: 资源头部与上下文身份`、`Decision: addressType 归一化`、`Decision: endpoints 回收`、`Decision: ports 回收`。
- [x] V2 `templates/api-resources/Discovery/_EndpointSlice.tpl` 关键失败输入：在 `/tmp/sd-kube-chart/` 新建的最小 application Chart 中，使用 `definitions.endpoint` fixture，执行 `addressType` 缺失/为空/非法、endpoints/ports 非列表、endpoints 元素非 map、ports string 非法、ports 元素非 map/string 的 `helm template` 失败场景；对应 `Requirement: addressType`、`Requirement: endpoints`、`Requirement: ports`。
- [x] V3 `templates/api-resources/Discovery/_EndpointSlice.tpl` 数量边界：在 `/tmp/sd-kube-chart/` 新建的最小 application Chart 中，使用 `definitions.endpoint` fixture，执行 endpoints 去重后 1000 个与 1001 个、ports 去重后 100 个与 101 个的 `helm template` 场景；对应 `Requirement: endpoints`、`Requirement: ports`。
