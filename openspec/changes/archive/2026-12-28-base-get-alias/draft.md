---
change-id: base-get-alias
updated_at: "2026-12-27T16:19:39Z"
---

# base.get 显式别名映射表

## 目标

- 在保留 `base.get` 现有 `<叶子>Alias` 隐式别名的基础上，增加由用户在 values / Context 中声明的通用显式别名映射表（方案 A，按方案 1 作用域处理），使别名可按路径集中指定，无需依赖固定命名，且不修改业务模板调用点。

## 需求

- 用户可在数据源根（上下文自身、`.Context`、`.Values`、`.Values.global`）声明保留键 `_alias` 别名映射表：键为相对该数据源根的规范点分路径，值为单个候选路径或按优先级排列的候选路径列表，候选路径同样相对该数据源根。
- 取值时在同一数据源内依次尝试：`_alias` 映射表 → 同级 `<叶子>Alias` → 规范键；命中首个非空值即生效。
- 保留现有 `<叶子>Alias` 方案与既有语义，不改变数据源优先级、类型分类、合并模式、`required`、`allowEmpty`、`debug` 行为。
- 候选路径按顺序取首个非空值；`_alias` 表项存在但其候选路径缺失或为空时，回退同级 `<叶子>Alias`，全部为空时再回退规范键；别名只在当前数据源内解析，不跨数据源。
- `_alias` 只在声明它的对象（数据源根）内生效；深层对象（未接收 `.Values` / `.Context` 的模板，如 probe、securityContext 等）需在自身 map 内声明 `_alias`，路径相对于该对象。
- `alias=false` 同时关闭别名映射表与 `<叶子>Alias`。
- 显式别名与规范键指向不同父级路径时同样生效；规范父级不存在但别名候选可解析时仍命中。
- `_alias` 不是 map，或表项值不是 string / string 列表、为空字符串、为空列表、路径非法时，立即 `fail` 并给出可定位信息。
- `debug=true` 时输出 `_alias` 命中表项、候选序号与最终命中数据源。

## 期望输入格式

- 保留键名为 `_alias`，声明在数据源根或对象 map 内；按相对该根的规范点分路径索引，映射值为候选路径 string 或 string 列表。
- `_alias` 作为控制键，读取自身时不派生隐式别名。
- 示例见 [`notes/alias-example.yaml`](notes/alias-example.yaml)。

## 约束

- 保留现有 `<叶子>Alias` 别名方案。
- 方案 A 别名映射表优先级高于 `<叶子>Alias`。
- 别名作用域采用方案 1：`_alias` 仅在声明它的数据源根/对象内生效，不跨调用链透传。
- 必须保持数据源优先级：上下文自身 > `.Context` > `.Values` > `.Values.global`；别名不跨数据源。
- 别名解析单跳：候选路径按字面读取，不再套用别名映射表，也不派生 `<叶子>Alias`，避免链式与循环。
- `_alias` 不跨调用链透传，不在 `base.structField`、`definitions.container.array` 等委托边界注入别名表；深层模板仅在自身 map 内声明时生效。
- 不修改输入上下文、`.Values` 或共享集合，集合值仍基于 `mustDeepCopy`。
- `base.get` 返回值形态不变，仍为可 `fromYaml` / `fromYamlArray` 解析的 YAML 字符串。

## 非目标

- 不实现 `base.get` 选项级显式别名（方案 B）。
- 不恢复 `base.getWithAlias`（方案 C）。
- 不引入同级别名容器块（方案 D）或路径内联候选语法（方案 E）。
- 不提供跨数据源的别名解析。
- 不提供 values 顶层全局别名表，不把 `_alias` 透传到未接收 `.Values` / `.Context` 的深层模板。
- 本次不处理 values Schema 约束与用户文档，后续统一补齐文档和 Schema 文档。

## 验收

- 同一数据源内同时存在 `_alias` 映射表项、`<叶子>Alias` 与规范键时，按 `_alias` > `<叶子>Alias` > 规范键取值。
- 映射表项为空或候选路径均未命中时，正确回退 `<叶子>Alias`，再回退规范键。
- 未声明别名映射表时，取值行为与现状完全一致。
- `alias=false` 时不读取映射表与 `<叶子>Alias`。
- 映射表结构非法（非 map、映射值类型非法、空字符串、空列表、非法路径）时 `fail` 并给出可定位信息。
- 数据源优先级与跨数据源不穿透行为保持不变。
- 深层模板仅在自身 map 内声明 `_alias` 时生效，未声明时不读取上层对象或 `.Values` 中的 `_alias`。
- `debug=true` 时输出 `_alias` 命中表项、候选序号与最终命中数据源。

## 开放问题

- 无。
