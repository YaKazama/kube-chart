# base.get 显式别名映射表设计

## 技术目标

- capability：`base.get`
- artifact-type：`library-template`
- target：`templates/base/_get.tpl` 中的 `define "base.get"`

## 设计决策

### Decision: 在数据源根读取保留键 `_alias`

- requirements：`base.get 多层取值与显式别名`
- choice：每个数据源根若为 map 且启用别名，读取 `_alias`；键为相对该根的规范点分路径，值为候选路径 string 或 string 列表，候选按顺序解析并以字面值单跳读取。
- rationale：方案 A 可按路径集中声明别名，作用域与现有数据源一致且不跨调用链传播。

### Decision: 同源优先级为 `_alias` > `<叶子>Alias` > 规范键

- requirements：`base.get 多层取值与显式别名`
- choice：数据源内依次判定 `_alias` 表项、同级 `<叶子>Alias`、规范键，逐项未命中才回退；`alias=false` 同时关闭前两项。
- rationale：保留现有 `<叶子>Alias`，同时让用户显式声明的映射表优先。

### Decision: 映射表校验与调试输出

- requirements：`base.get 多层取值与显式别名`
- choice：非法 `_alias` 或表项以 `[base.get]` 前缀 `fail`；`debug=true` 输出映射命中项、候选序号与最终命中数据源。
- rationale：沿用既有尽早失败与调试信息约定，避免非法别名映射静默生效。

### Decision: `_alias` 作用域不跨调用链

- requirements：`base.get 多层取值与显式别名`
- choice：只在当前传入上下文的四个数据源根上查 `_alias`，不向 `base.structField`、`definitions.container.array` 等委托边界注入或透传别名表。
- rationale：与嵌套对象不回退 `.Values` 的既有边界一致，避免同一张表部分生效。

## 依赖契约

无新增命名模板依赖；`base.get` 继续仅使用 Helm 内置函数与现有上下文数据源。

## 代码边界

### `templates/base/_get.tpl`

- access：`write`
- operations：更新 `base.get` 取值流程，在数据源根读取 `_alias` 映射表，按 `_alias` > `<叶子>Alias` > 规范键取值，加入表项校验、单跳候选解析与 debug 输出；同步更新前置契约注释。
- writable-scopes：`define "base.get"` 及其前置契约注释。

### `openspec/references/core-capabilities.md`

- access：`write`
- operations：更新 `base.get` 契约条目，补充 `_alias` 映射表、同源优先级、作用域、失败边界与 debug 行为。
- writable-scopes：`base.get` 条目。

## 验证设计

- 真实依赖：`templates/base/_get.tpl`；fixture 为 `/tmp/sd-kube-chart/base-get-alias/` 下的最小应用 Chart，直接 `include "base.get"`。
- 最小有效场景：`_alias`、`<叶子>Alias`、规范键同时存在时 `_alias` 胜出；单候选与多候选回退。
- 较完整场景：跨父级候选、规范父级缺失、数据源优先级、对象作用域隔离、`alias=false`、`_alias` 自身读取。
- 关键失败场景：`_alias` 非 map、表项类型或路径非法、`debug=true` 输出；同时回归无 `_alias` 时的既有合并、转换、`required`、`allowEmpty` 行为。
