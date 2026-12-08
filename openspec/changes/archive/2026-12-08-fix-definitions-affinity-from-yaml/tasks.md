# 修复 definitions affinity 的错误 fromYaml 用法任务

## 实施

- [x] T1 `templates/api-resources/Definitions/_Affinity.tpl`：把 `definitions.affinity` 中 `nodeAffinity`、`podAffinity`、`podAntiAffinity` 三处改为 `base.get` 输出直接 `fromYaml`，移除 `| trim` 与 `if $_xxxRaw` 预检，保留 `base.isFromYamlError` 检查和非空判断；对应 `Decision: 直接解析 base.get 输出` 与 `Decision: 保持字段委托与失败信息不变`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/`：仅配置 `nodeAffinity.required` 的合法输入渲染出对应字段；对应 `Decision: 直接解析 base.get 输出`。
- [x] V2 `/tmp/sd-kube-chart/`：三类 affinity 同时配置（含 `*Alias`）时完整输出且与修改前一致；对应 `Decision: 保持字段委托与失败信息不变`。
- [x] V3 `/tmp/sd-kube-chart/`：`nodeAffinity` 传入字符串或列表时渲染失败为 `[definitions.affinity] nodeAffinity: must be map type`；对应 `Decision: 直接解析 base.get 输出`。
- [x] V4 `/tmp/sd-kube-chart/`：三类字段均缺失或为空时渲染结果不输出 `affinity`；对应 `Decision: 保持字段委托与失败信息不变`。
