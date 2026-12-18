# base.render 特殊入口模板任务

## 实施

- [x] T1 `templates/base/_render.tpl`：新建并定义 `base.render`，校验 list 项数 2/3、目标模板名非空 string 与上下文 map，值非 nil 时 `set` 注入 `.Context` 后 `include` 目标模板，省略或 nil 跳过写入；对应 Decision `入参顺序与可选值`、`纯内置参数校验`、`注入 .Context 后委托目标模板`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/base-render/` fixture：最小 application Chart 仅加载 `templates/base/_render.tpl` 与目标模板 fixture，以 `(list "fixture.target" . .Values.Deployment)` 调用 `base.render`，`helm template` 输出目标模板渲染且 `.Context` 为注入值。
- [x] V2 `/tmp/sd-kube-chart/base-render/` fixture：分别传入 map、list、string、整数、`true` 与假值（`false`、`0`、空字符串、空集合），以及省略第 3 参数与 nil，输出保持类型、假值注入或跳过写入。
- [x] V3 `/tmp/sd-kube-chart/base-render/` fixture：传入非 slice、非法项数、空或非 string 模板名、非 map 上下文，`helm template` 中断并输出 `[base.render]` 前缀失败信息。
