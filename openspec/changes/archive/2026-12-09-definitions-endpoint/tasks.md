# definitions.endpoint 任务

## 实施

- [x] T1 `templates/api-resources/Definitions/_ForNode.tpl`：新增 `definitions.forNode`，接受原生 map，读取可选 `name`；空 `name` 不输出，非空 `name` 按 `1123sub` 校验并以 `base.field` 输出单个字段片段；写入新文件全部内容。对应 `Decision: ForNode 与 ForZone 名称校验`。
- [x] T2 `templates/api-resources/Definitions/_ForZone.tpl`：新增 `definitions.forZone`，执行与 `definitions.forNode` 同构的 map 入参、`name` 判空、`1123sub` 校验与单字段渲染；写入新文件全部内容。对应 `Decision: ForNode 与 ForZone 名称校验`。
- [x] T3 `templates/api-resources/Definitions/_EndpointConditions.tpl`：新增 `definitions.endpointConditions`，按 `ready`、`serving`、`terminating` 顺序处理布尔字段，显式 `false` 输出 `false`；写入新文件全部内容。对应 `Decision: conditions 布尔处理`。
- [x] T4 `templates/api-resources/Definitions/_EndpointHints.tpl`：新增 `definitions.endpointHints`，解析 `forNodes`/`forZones` 数组，string 元素归一化为 `name` map，map 元素直接使用，逐元素委托 `definitions.forNode` 与 `definitions.forZone`；回收非空结果后去重、限制 8 项并以 `base.slice` 渲染；写入新文件全部内容。对应 `Decision: hints 清洗与委托`。
- [x] T5 `templates/api-resources/Definitions/_Endpoint.tpl`：新增 `definitions.endpoint`，按固定顺序编排 `addresses`、`conditions`、`deprecatedTopology`、`hints`、`hostname`、`nodeName`、`targetRef`、`zone`，实现 string array addresses 清洗校验、可选字段跳过与 targetRef 解析；写入新文件全部内容。对应 `Decision: 模板拆分与调用编排`、`Decision: addresses 归一化与校验`、`Decision: 可选标量与 map 字段渲染`、`Decision: targetRef 解析与委托`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小有效：在新建的最小 application Chart 中仅传入合法 `addresses` 并执行 `helm template`，断言只渲染 `addresses` 字段且为合法 IP 数组。对应 `Endpoint 字段片段渲染`。
- [x] V2 `/tmp/sd-kube-chart/` 完整有效：传入全部字段、conditions 显式 `false`、含 string array 与 map array 及重复/空 `name` 的 hints、targetRef string 与 string array addresses，执行 `helm template` 并断言字段顺序、去重去空、最多 8 项与委托结果。对应 `Endpoint 字段片段渲染`、`EndpointConditions 字段片段渲染`、`EndpointHints 归一化与委托`、`ForNode 与 ForZone 字段片段渲染`、`targetRef 归一化与委托`。
- [x] V3 `/tmp/sd-kube-chart/` 关键失败：分别构造缺失/非数组/非法 addresses、非法 hostname、超过 8 项 hints、非空非法 name、非 string name、非法 targetRef string、非 map conditions/hints 与非 string/非 map 的 hints 元素，执行 `helm template` 并断言中断且命中对应模板前缀。对应上述 Requirement 的失败 Scenario。
