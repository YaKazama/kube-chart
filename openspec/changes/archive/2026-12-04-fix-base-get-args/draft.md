---
change-id: fix-base-get-args
updated_at: "2026-12-03T17:18:19Z"
---

# 修正 base.get 入参格式

## 目标

- 把 `base.get` 的可选参数从位置式长列表改为「上下文 + 点分路径 + 选项 dict」，避免按位置传参和定位占位值。
- 同步迁移 `templates/` 下全部 `*.tpl` 中的 `base.get` 调用，使其符合新入参格式且取值语义不变。
- 一并更新 `openspec/references/` 中描述旧位置式入参的调用契约与示例。

## 需求

- `base.get` 入参改为 `list [上下文, 点分路径, (dict …)]`：前两项为位置参数，第三项为选项 dict，允许省略；省略等价于空 dict。
- 选项 dict 只接受严格大小写匹配的六个键：`type`（强制类型）、`allowEmpty`（允许显式空字符串，bool）、`required`（必填校验）、`alias`（别名）、`mergeMode`（合并模式）、`debug`（调试，bool）；出现未知键时中断报错。
- 选项 dict 中未出现的键使用以下默认值：`type=""`、`allowEmpty=true`、`required=false`、`alias=true`、`mergeMode=""`、`debug=false`；其中 `allowEmpty=true` 对应修改前的 `empty=false`。
- `allowEmpty` 为 `false` 时，去除首尾空白后为空的 string 叶子值（别名或规范键）按未命中处理并记录，遍历结束后仅记录到显式空字符串而最终无值时中断；为 `true`（默认）时保持既有空值语义。
- `type` 为非法值时中断渲染，失败信息包含 `[base.get]`、`type`、实际值与允许的类型集合。
- 取值优先级、`<叶子>Alias` 识别、类型分类与合并、必填校验、类型转换、返回值格式等既有行为保持不变。
- 旧位置式可选参数（第 3 至第 8 项）不再作为合法入参；417 处代码调用（分布在 102 个 `*.tpl`）与 `templates/base/_get.tpl` 头注释中的 6 个示例全部按新格式改写，原调用的有效选项语义逐一保留（原 `empty=true` 迁移为 `allowEmpty=false`）。
- 更新 `openspec/references/core-capabilities.md` 的 `base.get` 调用契约与 `openspec/references/template-snippets.md` 的调用示例，使其只描述新格式。

## 期望输入格式

```text
list [上下文，点分路径 (dict "type" <强制类型> "allowEmpty" <允许显式空字符串 bool> "required" <必填校验> "alias" <别名> "mergeMode" <合并模式> "debug" <调试 bool>)]
```

## 非目标

- 不改变 `base.get` 的数据源优先级、别名规则、合并模式语义和返回值形态。
- 不恢复或新增 `base.getWithAlias`。

## 验收

- `templates/` 下不存在按位置传入第 3 至第 8 项可选参数的 `base.get` 调用。
- 原有调用点迁移后的有效选项语义与迁移前逐项一致（原 `empty=true` 对应 `allowEmpty=false`），`helm template` 渲染结果与迁移前一致。
- 选项 dict 非 dict、含未知键或键名大小写不符时中断报错；失败信息包含 `base.get`、选项名与实际值/类型。
- `type` 非法值中断时，失败信息包含 `[base.get]`、`type`、实际值与允许的类型集合。
- `openspec/references/` 中不再存在旧位置式入参的 `base.get` 调用格式描述或示例。

## 开放问题

- 无。
