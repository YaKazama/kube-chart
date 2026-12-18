# 修正 base.render 模板分层归属设计

## 技术目标

- capability：`chart.render`
- artifact-type：naming-template
- target：`templates/_render.tpl` 中的 `chart.render`

## 设计决策

### Decision: 迁移目标与命名

- requirements：`chart.render 入口调用与 .Context 注入`
- choice：将原 `base.render` 实现整体迁移到 `templates/_render.tpl`，改名 `chart.render`，删除原 `templates/base/_render.tpl`，不保留别名。
- rationale：根目录对应父 Chart 跨目录调度层；`base` 只能依赖自身且公共模板只渲染数据。

### Decision: 失败信息前缀

- requirements：`chart.render 参数校验`
- choice：全部 `fail` 前缀同步改为 `[chart.render]`，继续复用原 5 项参数校验分支。
- rationale：规则要求失败消息前缀与模板名一致。

### Decision: 根目录模板命名与依赖边界

- requirements：`chart.render 入口调用与 .Context 注入`
- choice：`templates/` 根目录模板使用 `chart.<能力>` 命名空间，可调用平级目录模板，不被 `base` 调用。
- rationale：与分层图一致，消除 `base` 反向依赖。

### Decision: 文档与规则同步

- requirements：`chart.render 入口调用与 .Context 注入`
- choice：[examples/README.md](../../examples/README.md) 同步名称、示例与失败前缀；[helm-templates.md](../../rules/helm-templates.md) 补充根目录 `chart.<能力>` 命名空间与依赖边界条款。
- rationale：保持用户文档与规则和实现一致；归档 change 保持只读。

## 依赖契约

- 无直接模板依赖；仅使用 Helm、Go Template 与 Sprig 内置函数。

## 代码边界

### `templates/_render.tpl`

- access：write
- operations：add `chart.render`
- writable-scopes：整文件（新建）

### `templates/base/_render.tpl`

- access：write
- operations：remove `base.render`
- writable-scopes：整文件

### `examples/README.md`

- access：write
- operations：update `base.render` → `chart.render` 区段、示例与失败前缀
- writable-scopes：`base.render` 相关段落（含标题、示例、失败前缀）

### `openspec/rules/helm-templates.md`

- access：write
- operations：update 分层与依赖、目录文件与命名空间条款
- writable-scopes：`templates/` 根目录 `chart.<能力>` 命名空间与依赖边界条款

## 验证设计

- 最小有效场景：`/tmp/sd-kube-chart/fix-base-render-layer/` 最小 Chart 仅加载 `templates/_render.tpl` 与目标模板 fixture，以 `(list "fixture.target" . .Values.Deployment)` 调用 `chart.render`，验证 `.Context` 注入与目标模板输出。
- 较完整有效场景：分别传入 map、list、字符串、整数、布尔 `true` 与假值（`false`、`0`、空字符串、空集合），以及省略第 3 参数与 nil，验证类型保持、假值注入与跳过写入。
- 关键失败场景：非 slice、项数非法、模板名为空或非 string、上下文非 map 时中断并输出 `[chart.render]` 前缀错误。
- 真实依赖：仅加载 `templates/_render.tpl`；目标模板为 fixture。
