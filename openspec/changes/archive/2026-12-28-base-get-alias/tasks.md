# base.get 显式别名映射表任务

## 实施

- [x] T1 `templates/base/_get.tpl`：在 `base.get` 中实现 `_alias` 映射表读取、同源优先级、候选回退、作用域限制、非法结构 `fail` 与 debug 输出，并同步更新前置契约注释。

- [x] T2 `openspec/references/core-capabilities.md`：更新 `base.get` 契约条目，补充 `_alias` 映射表、优先级、作用域、失败边界与 debug 行为。

## 验证

- [x] V1 `/tmp/sd-kube-chart/base-get-alias/` fixture：渲染 `_alias` 优先于 `<叶子>Alias` 与规范键、多候选回退、跨父级路径与回退场景，输出符合预期。
- [x] V2 同 fixture：验证深层对象不继承上层 `_alias`、`alias=false` 关闭两种别名、`_alias` 自身读取不派生别名。
- [x] V3 同 fixture：验证非法 `_alias` 与非法表项触发 `[base.get]` 失败，`debug=true` 输出包含 `_alias` 命中项、候选序号和来源。
- [x] V4 同 fixture：回归无 `_alias` 时的现有取值、合并、类型转换、`required` 与 `allowEmpty` 行为。
