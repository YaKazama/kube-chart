# fix-discovery-endpoint-slice 任务

## 实施

- [x] T1 `templates/api-resources/Discovery/_EndpointSlice.tpl`（writable-scopes：整体契约注释中 endpoints/ports 相关描述、`endpoints` 处理块与 `ports` 的 array 读取部分）：移除 `endpoints`/`ports` 的 `if` 空值守卫，直接使用 `fromYamlArray`；endpoints 保留 `definitions.endpoint` 逐元素处理、去空、去重和 1000 上限，并将空值分支简化为无条件 `base.field` + `base.slice`；ports 保留现有处理；对应 `Decision: array 解析与 endpoints 处理`、`Decision: 写入范围`。

## 验证

- [x] V1 `templates/api-resources/Discovery/_EndpointSlice.tpl` 最小有效输入：在 `/tmp/sd-kube-chart/` 新建最小 application Chart，加载真实 library 模板，使用 `definitions.endpoint` fixture；验证 endpoints/ports 缺失或为空 array 时输出 `endpoints:` 后换行缩进的 `[]`、无 ports、不中断；对应 `Decision: array 解析与 endpoints 处理`、`Decision: 写入范围`。
- [x] V2 `templates/api-resources/Discovery/_EndpointSlice.tpl` endpoints 原有处理：map 元素经 `definitions.endpoint` 渲染，重复对象去重、空结果去空；1000 个通过、1001 个中断；非 array 或元素非 map 时中断；对应 `Requirement: endpoints`。
- [x] V3 `templates/api-resources/Discovery/_EndpointSlice.tpl` ports 行为：map/string 混用、重复对象和空结果按既有规则归一化、去重、去空；100 个通过、101 个中断；非 array、非法 string 或元素非 map/string 时中断；对应 `Requirement: ports`。
