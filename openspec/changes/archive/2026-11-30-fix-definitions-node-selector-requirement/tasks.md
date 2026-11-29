# 移除 definitions.nodeSelectorRequirement 空输入守卫任务

## 实施

- [x] T1 `templates/api-resources/Definitions/_NodeSelectorRequirement.tpl`：在 `definitions.nodeSelectorRequirement` 契约注释与 define 块内删除首层 `{{- if . }}` 与对应闭合 `{{- end }}`，主体左移 2 空格，并把注释中的空 map 行为改为触发 key 必填失败；对应 `Decision: 删除空输入守卫并同步契约注释`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/`：最小 application Chart 以 `{key: gpu, operator: Exists}` 调用 `helm template`，仅输出 key 与 operator；对应 `渲染 Exists 需求`。
- [x] V2 `/tmp/sd-kube-chart/`：以 In、values 与别名入参调用 `helm template`，输出按 key、operator、values 顺序包含三个字段且 values 逐项保留；对应 `渲染 In 需求`。
- [x] V3 `/tmp/sd-kube-chart/`：以空 map 调用 `helm template`，命令失败且错误为 `[base.get] 'key': required field is missing or empty`；对应 `空 map 入参`。
- [x] V4 `/tmp/sd-kube-chart/`：分别以缺少 operator、非法 operator、Exists 携带 values 执行 `helm template`，均失败且错误包含对应字段；对应 `必填字段缺失`、`operator 非合法枚举`、`values 违反 operator 约束`。
