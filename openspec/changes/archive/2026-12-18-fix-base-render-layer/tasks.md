# 修正 base.render 模板分层归属任务

## 实施

- [x] T1 `templates/_render.tpl`：新建并定义 `chart.render`，保留原参数校验、`.Context` 注入与委托逻辑，失败前缀统一为 `[chart.render]`；对应 Decision `迁移目标与命名`、`失败信息前缀`。
- [x] T2 `templates/base/_render.tpl`：删除原 `base.render` 实现，不保留别名；对应 Decision `迁移目标与命名`。
- [x] T3 `examples/README.md`：将 `base.render` 区段、示例与失败前缀说明更新为 `chart.render`；对应 Decision `文档与规则同步`。
- [x] T4 `openspec/rules/helm-templates.md`：补充 `templates/` 根目录 `chart.<能力>` 命名空间与依赖边界条款；对应 Decision `根目录模板命名与依赖边界`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/fix-base-render-layer/` fixture：最小 application Chart 仅加载 `templates/_render.tpl` 与目标模板 fixture，以 `(list "fixture.target" . .Values.Deployment)` 调用 `chart.render`，`helm template` 输出目标模板渲染且 `.Context` 为注入值。
- [x] V2 `/tmp/sd-kube-chart/fix-base-render-layer/` fixture：分别传入 map、list、string、整数、`true` 与假值（`false`、`0`、空字符串、空集合），以及省略第 3 参数与 nil，输出保持类型、假值注入或跳过写入。
- [x] V3 `/tmp/sd-kube-chart/fix-base-render-layer/` fixture：传入非 slice、非法项数、空或非 string 模板名、非 map 上下文，`helm template` 中断并输出 `[chart.render]` 前缀失败信息。
