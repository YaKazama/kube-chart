# 修复 core.limitRange 的 spec 处理任务

## 实施

- [x] T1 `templates/api-resources/Core/_LimitRange.tpl`：`spec` 段改为 `include "core.limitRangeSpec" . | fromYaml` + `base.isFromYamlError` 判错 + `empty` 判空 + `base.field` 的 `base.map`，删除 `base.get "spec"`、`must be map type` 与 `required field is missing or empty`；整体契约注释的 `spec` 行为、边界、入参与示例按扁平形态改写；对应 `spec 段对齐参考实现`、`删除嵌套 spec 取值`、`传值恢复取值链`、`注释与示例同步`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/fix-core-limit-range-spec-verify`：根上下文扁平输入输出 `apiVersion`、`kind`、`metadata`、`spec` 四项及 `limits[0].type=Container`。
- [x] V2 同上：`limits` 仅置于 `.Context` 时正确输出 `spec.limits`。
- [x] V3 同上：`limits` 仅置于 `.Values` 时正确输出 `spec.limits`。
- [x] V4 同上：`limits` 仅置于 `spec` 键下时渲染中断。
- [x] V5 同上：同名 fixture 返回非法 YAML 时以 `[core.limitRange] spec: core.limitRangeSpec returned invalid YAML` 中断。
- [x] V6 同上：同名 fixture 返回空输出时以 `[core.limitRange] spec: core.limitRangeSpec returned empty output` 中断。
