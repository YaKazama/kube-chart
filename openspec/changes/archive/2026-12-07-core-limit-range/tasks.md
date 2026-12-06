# 新增 core.limitRange 模板任务

## 实施

- [x] T1 `templates/api-resources/Definitions/_LimitRangeItem.tpl`：新增 `definitions.limitRangeItem` 与 `definitions.limitRangeItem.field`，实现 `type` 枚举校验、官方字段顺序、资源键分类与数量归一化；对应 `Decision: type 归一化`、`Decision: 资源字段渲染`、`Decision: 资源键分类与数量归一化`。
- [x] T2 `templates/api-resources/Core/_LimitRangeSpec.tpl`：新增 `core.limitRangeSpec`，必填读取 `limits`、逐项委托、去重并保证最终非空；对应 `Decision: limits 数组渲染`。
- [x] T3 `templates/api-resources/Core/_LimitRange.tpl`：新增 `core.limitRange`，固定 `apiVersion`/`kind`，在根上下文固定身份并委托 metadata 字段与 `spec`，保持官方字段顺序；对应 `Decision: 顶层结构与必填校验`、`Decision: 三层模板拆分`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小有效场景：根上下文提供 `name` 与单条仅含 `type` 的 `limits`，断言 `apiVersion`、`kind`、`metadata`、`spec` 顺序及内容。
- [x] V2 `/tmp/sd-kube-chart/` 完整有效场景：三种 `type`、五个资源字段、全部资源类别、零值、未知字段与未知资源键忽略、枚举大小写归一化，断言字段顺序。
- [x] V3 `/tmp/sd-kube-chart/` 关键失败场景：名称字段缺失、`spec`/`limits`/`type` 缺失或为空、`spec` 非 object、`limits` 非数组或空数组、`limits` 元素非 map、资源字段非 object、非法 `type`、非法数量，断言渲染中断。
- [x] V4 `/tmp/sd-kube-chart/` 去重场景：`limits` 含重复项（含仅 `type` 大小写不同），断言只输出首次出现且顺序不变。
