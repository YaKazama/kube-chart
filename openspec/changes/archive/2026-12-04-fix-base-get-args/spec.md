---
updated_at: "2026-12-03T17:37:07Z"
---

# 修正 base.get 入参格式规格

## MODIFIED Requirements

### Requirement: `base.get` 入参格式

系统 MUST 只接受 `list [上下文, 点分路径, 选项 dict]` 形式的 `base.get` 入参。上下文与点分路径 MUST 按位置提供；选项 dict MUST 是第三项且 MAY 省略，省略时 MUST 等价于空 dict。list 元素个数 MUST 为 2 或 3，其他数量 MUST 中断渲染。

选项 dict 的键 MUST 严格大小写匹配 `type`、`allowEmpty`、`required`、`alias`、`mergeMode`、`debug` 六个键。出现其他键（包括大小写不符）MUST 中断渲染。

选项 dict 中未出现的键 MUST 使用默认值：`type` 为空字符串、`allowEmpty` 为 `true`、`required` 为 `false`、`alias` 为 `true`、`mergeMode` 为空字符串、`debug` 为 `false`。旧位置式可选参数（第三项 `type`、第四项 `empty`、第五项 `required`、第六项 `alias`、第七项 `mergeMode`、第八项 `debug`）MUST 不再作为合法入参。

#### Scenario: 省略选项 dict

- **WHEN** 调用 `base.get` 传入 `list [上下文, 点分路径]`
- **THEN** 使用全部默认选项取值，不产生额外中断

#### Scenario: 空选项 dict

- **WHEN** 调用 `base.get` 传入 `list [上下文, 点分路径, dict]`
- **THEN** 使用全部默认选项取值，不因出现空 dict 而中断

#### Scenario: 只提供部分选项

- **WHEN** 调用 `base.get` 传入 `list [上下文, 点分路径, (dict "required" true)]`
- **THEN** `required` 使用 `true`，其余选项使用默认值

#### Scenario: 旧位置式参数中断

- **WHEN** 第三项为字符串 `"toString"`、`""` 或 bool `true`
- **THEN** 中断渲染，失败信息包含 `[base.get]`、`options`、实际值与类型

#### Scenario: 参数数量非法中断

- **WHEN** list 元素少于 2 个或多于 3 个
- **THEN** 中断渲染，失败信息包含 `[base.get]` 与实际数量

#### Scenario: 未知键或大小写不符中断

- **WHEN** 选项 dict 包含 `Type`、`merge-mode` 或其他未列出的键
- **THEN** 中断渲染，失败信息包含 `[base.get]`、该键名与实际值/类型

### Requirement: `base.get` 选项值

系统 MUST 按选项键校验取值类型与合法集合：

- `type` MUST 是 string，且 MUST 为空字符串或 `int`、`int64`、`float64`、`atoi`、`toString`、`toStrings`、`toDecimal`、`quote`、`squote` 之一；空字符串表示不做转换。合法集合之外的值 MUST 中断渲染，失败信息 MUST 包含 `[base.get]`、`type`、实际值与允许的类型集合。
- `allowEmpty`、`required`、`alias`、`debug` MUST 是 bool。`allowEmpty` 为 `false` 时，去除首尾空白后为空的 string 叶子值（别名或规范键）MUST 按未命中处理并记录；遍历结束后仅记录到显式空字符串而无值时 MUST 中断；为 `true`（默认）时 MUST 保持既有空值语义。`required` 为 `true` 时，路径缺失或按契约定义为空 MUST 中断。`alias` 为 `false` 时 MUST 关闭同级 `<叶子>Alias` 识别。`debug` 为 `true` 时 MUST 输出取值过程调试信息。
- `mergeMode` MUST 是 string，且 MUST 为空字符串或目标集合类型的合法值：map 为 `left`/`right`，list 为 `concat`/`replace`；非空合并模式 MUST 按首个命中的集合类型校验。

选项值类型或合法集合不匹配时 MUST 中断渲染，失败信息 MUST 包含 `[base.get]`、选项名，以及实际值与类型或合法范围。

#### Scenario: 合法选项值生效

- **WHEN** 选项 dict 分别传入合法的 `type`、`allowEmpty`、`required`、`alias`、`mergeMode`、`debug`
- **THEN** 对应选项按上述语义生效，未传入的选项保持默认值

#### Scenario: 选项值类型错误中断

- **WHEN** `allowEmpty` 传字符串 `"true"`、`type` 传整数 `1`、或 `debug` 传字符串 `"false"`
- **THEN** 中断渲染，失败信息包含对应选项名、实际值与类型

#### Scenario: 强制类型非法中断

- **WHEN** `type` 为 `integer` 或其他未列出的值
- **THEN** 中断渲染，失败信息包含 `[base.get]`、`type`、非法值与允许的类型集合

#### Scenario: 合并模式与集合类型不匹配中断

- **WHEN** 首个命中值为 map 且 `mergeMode` 为 `concat` 或 `replace`，或首个命中值为 list 且 `mergeMode` 为 `left` 或 `right`
- **THEN** 中断渲染，失败信息包含 `mergeMode` 与合法集合

### Requirement: `base.get` 既有取值行为保持

系统 MUST 保持入参格式变更前的以下行为不变：数据源优先级、同源 `<叶子>Alias` 识别与回退、标量/集合取值与合并、必填校验、类型转换、返回值格式与失败边界文本；仅入参解析错误信息按本规格调整。

#### Scenario: 数据源优先级与别名

- **WHEN** 同一路径在上下文自身、`.Context`、`.Values`、`.Values.global` 中取值，且同级存在非空 `<叶子>Alias`
- **THEN** 按变更前优先级与别名规则返回同一结果

#### Scenario: 合并模式

- **WHEN** map 使用 `left` 或 `right`，list 使用 `concat` 或 `replace`
- **THEN** 合并方向与去重规则与变更前一致

#### Scenario: 必填与类型转换

- **WHEN** `required` 为 `true` 且路径缺失或为空，或 `type` 指定合法转换
- **THEN** 分别按变更前规则中断或输出转换结果

#### Scenario: 返回值格式

- **WHEN** 取值成功
- **THEN** 仍返回可由 `fromYaml` 解析的 YAML 字符串，整数值 float64 仍以十进制整数文本输出

## ADDED Requirements

### Requirement: `base.get` 调用点与参考文档迁移

`templates/` 下全部 `base.get` 调用 MUST 使用新入参格式。迁移前 `include "base.get"` 匹配分布在 102 个 `*.tpl` 文件：101 个业务模板承载 417 处代码调用，`templates/base/_get.tpl` 的 6 处匹配均为头注释示例。其中 281 处已符合两项格式，136 处携带位置式选项的调用 MUST 改写为选项 dict，且每个调用迁移前后的有效取值语义 MUST 逐项一致（迁移前 `empty=true` MUST 改写为 `allowEmpty=false`，`empty=false` MUST 省略 `allowEmpty`），迁移后 `helm template` 渲染结果 MUST 与迁移前一致。`templates/base/_get.tpl` 头注释的 6 个示例 MUST 使用新格式，除已符合两项格式的示例外，其余示例的有效选项值 MUST 保持不变。`openspec/references/core-capabilities.md` 与 `openspec/references/template-snippets.md` MUST 只描述新格式，不得保留旧位置式入参描述或示例。

#### Scenario: 模板调用一致

- **WHEN** 扫描 `templates/` 下全部 `base.get` 调用
- **THEN** 不存在第三项为非 dict 的调用，也不存在超过 3 项的调用

#### Scenario: 选项值保持

- **WHEN** 比较 136 处改写调用与改写前的有效选项组合
- **THEN** `type`、`allowEmpty`、`required`、`alias`、`mergeMode`、`debug` 的有效取值语义逐项一致，原 `empty=true` 对应 `allowEmpty=false`

#### Scenario: 渲染结果一致

- **WHEN** 对迁移前记录的受影响字段执行 `helm template` 并重放迁移后的模板
- **THEN** 渲染输出与迁移前逐字一致

#### Scenario: 参考文档一致

- **WHEN** 检查 `openspec/references/core-capabilities.md` 与 `openspec/references/template-snippets.md`
- **THEN** 只存在 `list [上下文, 点分路径, 选项 dict]` 格式描述与示例，不存在旧位置式参数说明

## 非目标

- 不改变 `base.get` 的数据源优先级、别名规则、合并模式语义和返回值形态。
- 不恢复或新增 `base.getWithAlias`。
