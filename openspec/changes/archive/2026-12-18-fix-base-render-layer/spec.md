---
updated_at: "2026-12-18T06:14:31Z"
---

# 修正 base.render 模板分层归属规格

## RENAMED Requirements

- FROM: `base.render 入口调用与 .Context 注入`
- TO: `chart.render 入口调用与 .Context 注入`

- FROM: `base.render 参数校验`
- TO: `chart.render 参数校验`

## MODIFIED Requirements

### Requirement: chart.render 入口调用与 .Context 注入

系统 MUST 提供 `chart.render` 命名模板，接受 `list [目标模板名称, 上下文, 值]`（值可省略），以同一上下文调用目标模板并返回其渲染输出；值存在且非 nil 时将值原样写入上下文的 `.Context`，省略或为 nil 时省略写入。

#### Scenario: 提供值注入并调用目标模板

- **WHEN** 以 `(list "顶层模板名称" . .Values.Deployment)` 调用 `chart.render`
- **THEN** `.Context` 被设置为 `.Values.Deployment` 的值，并调用 `顶层模板名称` 模板，返回该顶层模板的渲染输出

#### Scenario: 省略值跳过写入

- **WHEN** 以 `(list "顶层模板名称" .)` 调用 `chart.render`
- **THEN** 不写入 `.Context`，上下文保持原有状态，并调用 `顶层模板名称` 模板

#### Scenario: 值为 nil 跳过写入

- **WHEN** 第三参数为 `nil`/缺失值
- **THEN** 不写入 `.Context`，上下文保持原有状态

#### Scenario: 假值原样注入

- **WHEN** 第三参数为 `false`、`0`、空字符串或空集合
- **THEN** `.Context` 被设置为该假值，保持对应原生类型，不跳过写入

#### Scenario: 标量与集合类型的值保持原类型注入

- **WHEN** 传入的值为字符串、整数、布尔、map 或 list
- **THEN** 注入 `.Context` 的值保持对应的原生类型，不改变其值

### Requirement: chart.render 参数校验

系统 MUST 校验入参：非 slice、项数不是 2 或 3、目标模板名非 string 或为空、上下文非 map 时中断渲染并报告 `[chart.render]` 前缀的失败信息。

#### Scenario: 目标模板名缺失或为空

- **WHEN** 目标模板名为空字符串或非 string 类型
- **THEN** 渲染中断并输出含 `[chart.render]` 前缀的失败信息

#### Scenario: 上下文非 map

- **WHEN** 上下文参数不是 map 类型
- **THEN** 渲染中断并输出含 `[chart.render]` 前缀的失败信息

#### Scenario: 入参项数非法

- **WHEN** 入参不是 list，或元素数量为 1 或大于 3
- **THEN** 渲染中断并输出含 `[chart.render]` 前缀的失败信息

### Requirement: 旧名称移除

系统 MUST 移除旧名称 `base.render`，不保留其作为兼容别名。

#### Scenario: 旧名称不可调用

- **WHEN** 以 `include "base.render"` 调用模板
- **THEN** 模板渲染中断，不存在该命名模板

### Requirement: 文档与规则同步

仓库中的用户样例与模板规则 MUST 同步到 `chart.render` 名称与 `templates/` 根目录 `chart.<能力>` 命名空间和依赖边界。

#### Scenario: 样例与规则已更新

- **WHEN** 检查 [examples/README.md](../../examples/README.md) 与 [helm-templates.md](../../rules/helm-templates.md)
- **THEN** 不出现对 `base.render` 的说明，包含 `chart.render` 示例与失败前缀，以及根目录 `chart.<能力>` 命名空间与依赖边界条款

## 非目标

- 不改变 `chart.render` 的入参、`.Context` 注入语义与其余失败边界。
- 不回写已归档 change `2026-12-18-base-render` 的路径引用。
