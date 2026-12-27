---
updated_at: "2026-12-27T16:20:07Z"
---

# base.get 显式别名映射表规格

## MODIFIED Requirements

### Requirement: base.get 多层取值与显式别名

`base.get` MUST 按 `上下文自身 > .Context > .Values > .Values.global` 的数据源优先级读取点分路径；同一数据源内 MUST 按 `_alias` 映射表项 > 同级 `<叶子>Alias` > 规范键的顺序取值。`_alias` 是数据源根上的保留键，值为相对该数据源根的候选路径 string 或 string 列表；候选路径按顺序解析并取首个非空值，解析只做一跳，不再套用 `_alias` 或派生 `<叶子>Alias`。

#### Scenario: 未声明 _alias 时保持既有取值语义

- **WHEN** 数据源未声明 `_alias`
- **THEN** `base.get` 按既有数据源优先级、同级 `<叶子>Alias` > 规范键、标量首命中、map/list 合并模式、类型转换、`required` 与 `allowEmpty` 规则返回结果

#### Scenario: _alias 优先于同级别名和规范键

- **WHEN** 同一数据源中同时存在 `_alias` 表项、同级 `<叶子>Alias` 与规范键，且 `_alias` 候选解析为非空值
- **THEN** 使用 `_alias` 候选值，忽略同级 `<叶子>Alias` 与规范键

#### Scenario: 多候选路径按顺序回退

- **WHEN** `_alias` 表项为候选路径列表，前面的候选缺失或为空，后面的候选存在非空值
- **THEN** 按列表顺序取首个非空候选值

#### Scenario: _alias 候选未命中时回退同级别名再回退规范键

- **WHEN** `_alias` 表项存在，但其全部候选路径缺失或为空
- **THEN** 回退同级 `<叶子>Alias`；同级别名仍为空或缺失时回退规范键

#### Scenario: _alias 支持跨父级路径且单跳解析

- **WHEN** `_alias` 候选路径指向当前数据源内另一个父级的字段，或规范键父级不存在但候选可解析
- **THEN** 按相对数据源根的字面路径取值；候选路径中的 `_alias` 与 `<叶子>Alias` 不再生效

#### Scenario: _alias 限定在当前数据源和对象作用域

- **WHEN** 数据源根或对象 map 声明 `_alias`，或深层模板接收的对象 map 未声明 `_alias`
- **THEN** `_alias` 仅在该声明作用域内生效，不跨数据源、不通过委托边界透传；未声明作用域不读取上层对象或 `.Values` 中的 `_alias`

#### Scenario: alias=false 关闭全部别名

- **WHEN** 调用参数传入 `alias=false`
- **THEN** 不读取 `_alias` 映射表，也不读取同级 `<叶子>Alias`，只按规范键取值

#### Scenario: _alias 控制键不派生隐式别名

- **WHEN** 调用读取路径 `_alias`，或叶子名称本身以 `Alias` 结尾
- **THEN** 不派生同级 `<叶子>Alias` 并对该叶子应用别名

#### Scenario: 非法 _alias 映射表中断

- **WHEN** `_alias` 不是 map，或表项值不是 string / string 列表、为空字符串、为空列表、候选路径非法
- **THEN** 立即以 `[base.get]` 前缀中断并给出可定位的错误信息

#### Scenario: 调试输出显式别名信息

- **WHEN** `debug=true`
- **THEN** 调试输出包含 `_alias` 命中表项、候选序号和最终命中数据源

#### Scenario: 原有参数与返回形态保持不变

- **WHEN** 调用 `base.get` 的上下文、点分路径与合法选项
- **THEN** 仍按既有参数校验、类型转换、合并模式、必填校验、空字符串追踪和 YAML 字符串返回形态工作

## 非目标

- 不实现 `base.get` 选项级显式别名（方案 B）。
- 不恢复 `base.getWithAlias`（方案 C）。
- 不引入同级别名容器块（方案 D）或路径内联候选语法（方案 E）。
- 不提供跨数据源的别名解析。
- 不提供 values 顶层全局别名表，不把 `_alias` 透传到未接收 `.Values` / `.Context` 的深层模板。
- 本次不处理 values Schema 约束与用户文档，后续统一补齐文档和 Schema 文档。
