# base.render 特殊入口模板设计

## 技术目标

- capability：`base.render`
- artifact-type：naming-template
- target：`templates/base/_render.tpl` 中的 `base.render`

## 设计决策

### Decision: 入参顺序与可选值

- requirements：`base.render 入口调用与 .Context 注入`
- choice：入参为 list [目标模板名 string, 上下文 map, 可选值]，仅允许 2 或 3 项；以 `not (kindIs "invalid" $value)` 判定，仅省略或 nil 时跳过 `set`。
- rationale：位置参数末尾可省略；假值可注入，直传值免去路径解析。

### Decision: 纯内置参数校验

- requirements：`base.render 参数校验`
- choice：使用 `kindIs`、`len`、`index` 校验 slice、项数 2/3、模板名非空 string、上下文 map，失败统一 `[base.render]` 前缀 `fail`。
- rationale：无外部模板依赖，入口校验自包含且尽早失败。

### Decision: 注入 .Context 后委托目标模板

- requirements：`base.render 入口调用与 .Context 注入`
- choice：目标模板名由调用方传入，直接 `set $ctx "Context"`（不拷贝上下文），随后 `include` 该模板并透传同一上下文。
- rationale：独立模板文件间上下文不共享，同模板内重复使用由调用方保证；入口只做注入。

## 依赖契约

- 无直接模板依赖；仅使用 Helm、Go Template 与 Sprig 内置函数。

## 代码边界

### `templates/base/_render.tpl`

- access：write
- operations：add `base.render`
- writable-scopes：整文件（新建）

## 验证设计

- 最小有效场景：在 `/tmp/sd-kube-chart/base-render*` 最小 Chart 中以 `(list "fixture.target" . .Values.Deployment)` 调用 `base.render`，验证 `.Context` 注入与目标模板输出。
- 较完整有效场景：分别传入 map、list、字符串、整数、布尔 `true` 与假值（`false`、`0`、空字符串、空集合），以及省略第 3 参数与 nil，验证类型保持、假值注入与跳过写入。
- 关键失败场景：非 slice、项数非法、模板名为空或非 string、上下文非 map 时中断并输出 `[base.render]` 前缀错误。
- 真实依赖：仅加载 `templates/base/_render.tpl`；目标模板为 fixture。
