---
updated_at: "2026-12-01T10:43:18Z"
---

# apps.deploymentSpec strategy 修复规格

## MODIFIED Requirements

### Requirement: strategy 多类型归一化

`apps.deploymentSpec` MUST 支持 `strategy` 为 string 或 map 两种形态。`strategy` 缺失、`null` 或空字符串时 MUST 不渲染该字段。既不能恢复为 map 也不能匹配字符串简写的输入 MUST 失败并中断渲染；本模板主动产生的失败消息 MUST 使用 `[apps.deploymentSpec]` 前缀，委托公共模板产生的失败保留其自身前缀。

map 形态：

- MUST 把恢复后的 map 原样作为上下文交给 `apps.deploymentStrategy`，MUST NOT 增删键、MUST NOT 补齐或归一化 `type`、MUST NOT 丢弃 `rollingUpdate`。
- 空 map MUST 不渲染 `strategy` 且 MUST NOT 失败。
- 未被 `apps.deploymentStrategy` 消费的键 MUST 静默忽略。

string 形态：

- 输入 MUST 按 `type`、`maxSurge`、`maxUnavailable` 三个位置值一次性全量匹配，MUST NOT 做部分匹配或分段匹配。
- `type` 位置 MUST 必填且非空，取值 MUST 为 `Recreate` 或 `RollingUpdate`（大小写不敏感）；其他取值 MUST 匹配失败。
- `maxSurge`、`maxUnavailable` 位置 MUST 为整数或百分比整数（`<整数>` 或 `<整数>%`）、显式空字符串（`""` 或 `''`）或省略；小数或其他形态 MUST 匹配失败。
- 相邻位置值之间的分隔符 MUST 为一个或多个空白或逗号；分隔符 MUST NOT 省略；`:`、`/`、`|`、`*`、`^`、`@`、`#` MUST NOT 被视为分隔符。
- 位置值数量超过 3 个、存在未匹配的剩余输入或整体形态不符时 MUST 匹配失败；匹配失败 MUST 中断渲染。
- 捕获值 MUST 在归一化时剥离外层引号，并把仅由引号构成的占位折叠为空字符串，再以 string 写入 map：`type` 写入 `type`，`maxSurge`、`maxUnavailable` 写入 `rollingUpdate` 下的同名字段；本层 MUST NOT 把未归一化的捕获原文下传。
- `""` 与 `''` 归一化后 MUST 为空字符串，对应字段 MUST NOT 渲染。
- `type` MUST 保留输入中的大小写原值，由 `apps.deploymentStrategy` 归一化为官方拼写。
- `type` 为 `Recreate` 时 `rollingUpdate` 是否输出 MUST 由 `apps.deploymentStrategy` 决定，本层 MUST NOT 单独判定。

`apps.deploymentStrategy` 返回无效 YAML MUST 失败并中断渲染；返回空输出时 MUST 省略 `strategy` 字段且 MUST NOT 失败；返回 map MUST 渲染于 `strategy` 字段下，非 map 由 `base.map` 中断。

#### Scenario: string 空格分隔

- **WHEN** `strategy` 为 `RollingUpdate 1 30%`
- **THEN** 渲染 `type: RollingUpdate` 与含 `maxSurge: 1`、`maxUnavailable: 30%` 的 `rollingUpdate`

#### Scenario: string 逗号分隔等价

- **WHEN** `strategy` 为 `RollingUpdate,1,30%`
- **THEN** 渲染结果与 `RollingUpdate 1 30%` 一致

#### Scenario: string 混合分隔

- **WHEN** `strategy` 为 `RollingUpdate, 1 30%`
- **THEN** 渲染结果与 `RollingUpdate 1 30%` 一致

#### Scenario: string 仅类型

- **WHEN** `strategy` 为 `Recreate`
- **THEN** 只渲染 `type: Recreate`，不渲染 `rollingUpdate`

#### Scenario: string 类型大小写不敏感

- **WHEN** `strategy` 为 `rollingupdate 1`
- **THEN** 渲染 `type: RollingUpdate` 与 `rollingUpdate.maxSurge: 1`

#### Scenario: string 显式空参数视为未提供

- **WHEN** `strategy` 为 `RollingUpdate "" 30%` 或 `RollingUpdate '' 30%`
- **THEN** 渲染 `type: RollingUpdate` 与只含 `maxUnavailable: 30%` 的 `rollingUpdate`

#### Scenario: string 两个参数均为显式空

- **WHEN** `strategy` 为 `RollingUpdate "" ""`
- **THEN** 只渲染 `type: RollingUpdate`，不渲染 `rollingUpdate`，不失败

#### Scenario: string 缺少 type 中断

- **WHEN** `strategy` 为 `1 30%`
- **THEN** 失败并中断渲染，指出 `[apps.deploymentSpec] strategy:`

#### Scenario: string 类型非法中断

- **WHEN** `strategy` 为 `BlueGreen`
- **THEN** 失败并中断渲染，指出 `[apps.deploymentSpec] strategy:`

#### Scenario: string 参数超出 3 段中断

- **WHEN** `strategy` 为 `RollingUpdate 1 30% 5`
- **THEN** 失败并中断渲染，指出 `[apps.deploymentSpec] strategy:`

#### Scenario: string 使用非法分隔符中断

- **WHEN** `strategy` 为 `RollingUpdate:1`、`RollingUpdate/1`、`RollingUpdate|1`、`RollingUpdate*1`、`RollingUpdate^1`、`RollingUpdate@1` 或 `RollingUpdate#1`
- **THEN** 失败并中断渲染，指出 `[apps.deploymentSpec] strategy:`

#### Scenario: string 省略分隔符中断

- **WHEN** `strategy` 为 `RollingUpdate1`
- **THEN** 失败并中断渲染，指出 `[apps.deploymentSpec] strategy:`

#### Scenario: map 原样透传

- **WHEN** `strategy` 为 `{type: RollingUpdate, rollingUpdate: {maxSurge: 1}, extra: x}`
- **THEN** 向 `apps.deploymentStrategy` 传递包含全部原始键的 map，输出只含 `type` 与 `rollingUpdate`

#### Scenario: map 不补出 type

- **WHEN** `strategy` 为 `{rollingUpdate: {maxSurge: 1}}`
- **THEN** 只渲染 `rollingUpdate`，不渲染 `type`

#### Scenario: 空 map 不渲染且不失败

- **WHEN** `strategy` 为 `{}`
- **THEN** 不渲染 `strategy` 字段，不失败

#### Scenario: 子模板返回空输出

- **WHEN** `apps.deploymentStrategy` 返回空输出
- **THEN** 不渲染 `strategy` 字段，不失败

#### Scenario: 子模板返回无效 YAML

- **WHEN** `apps.deploymentStrategy` 返回无效 YAML
- **THEN** 失败并中断渲染，指出 `[apps.deploymentSpec] strategy:`

### Requirement: rollingUpdate 渲染条件

`type` 为 `Recreate` 时，系统 MUST NOT 读取或渲染 `rollingUpdate`；入参中存在的 `rollingUpdate` MUST 静默忽略且 MUST NOT 视为非法，其类型与内容 MUST NOT 被判定。

`type` 不为 `Recreate`（含 `type` 为空）时，入参 `rollingUpdate` 存在但不是 map MUST 失败并中断渲染，失败消息 MUST 使用 `[apps.deploymentStrategy]` 前缀；`rollingUpdate` 缺失、`null`、空字符串或为空 map 时 MUST NOT 渲染该字段，也 MUST NOT 失败。

`rollingUpdate` 非空 map 时 MUST 渲染该字段；`type` 为空时 MUST 按隐式默认值 `RollingUpdate` 采用同一条件，因此 MUST 渲染 `rollingUpdate` 且 MUST NOT 渲染 `type`。系统 MUST NOT 为 `rollingUpdate` 补充 `maxSurge`、`maxUnavailable` 或任何内部默认值。

#### Scenario: type 为空且 rollingUpdate 非空

- **WHEN** 入参为 `{rollingUpdate: {maxSurge: 1}}`
- **THEN** 只渲染 `rollingUpdate`，不渲染 `type`

#### Scenario: Recreate 忽略 rollingUpdate

- **WHEN** 入参为 `{type: "Recreate", rollingUpdate: {maxSurge: 1}}`
- **THEN** 只渲染 `type: Recreate`，不渲染 `rollingUpdate`，不失败

#### Scenario: Recreate 忽略非 map rollingUpdate

- **WHEN** 入参为 `{type: "Recreate", rollingUpdate: "invalid"}`
- **THEN** 只渲染 `type: Recreate`，不渲染 `rollingUpdate`，不失败

#### Scenario: 非 Recreate 的字符串 rollingUpdate 中断

- **WHEN** 入参为 `{rollingUpdate: "invalid"}`
- **THEN** 失败并中断渲染，指出 `[apps.deploymentStrategy] rollingUpdate:`

#### Scenario: 非 Recreate 的列表 rollingUpdate 中断

- **WHEN** 入参为 `{type: "RollingUpdate", rollingUpdate: [1]}`
- **THEN** 失败并中断渲染，指出 `[apps.deploymentStrategy] rollingUpdate:`

#### Scenario: RollingUpdate 渲染 rollingUpdate

- **WHEN** 入参为 `{type: "RollingUpdate", rollingUpdate: {maxSurge: 1}}`
- **THEN** 渲染 `type: RollingUpdate` 与 `rollingUpdate`

#### Scenario: rollingUpdate 缺失

- **WHEN** 入参为 `{type: "RollingUpdate"}`
- **THEN** 只渲染 `type: RollingUpdate`，不渲染 `rollingUpdate`，不补默认值，不失败

#### Scenario: rollingUpdate 为空 map

- **WHEN** 入参为 `{type: "RollingUpdate", rollingUpdate: {}}`
- **THEN** 只渲染 `type: RollingUpdate`，不渲染 `rollingUpdate`，不失败

#### Scenario: rollingUpdate 为空字符串

- **WHEN** 入参为 `{type: "RollingUpdate", rollingUpdate: ""}`
- **THEN** 只渲染 `type: RollingUpdate`，不渲染 `rollingUpdate`，不失败

## 非目标

- 不新增 `strategy` 子字段或新的字符串简写形态。
- 不修改 `apps.rollingUpdateDeployment` 的取值处理逻辑。
- 不处理 values Schema。
- 不新增示例与用户文档。
