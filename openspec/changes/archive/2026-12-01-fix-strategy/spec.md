---
updated_at: "2026-12-01T13:05:00Z"
---

# 更新策略双零校验修复规格

## MODIFIED Requirements

### Requirement: rollingUpdate 渲染条件

`type` 为 `Recreate` 时，系统 MUST NOT 读取或渲染 `rollingUpdate`；入参中存在的 `rollingUpdate` MUST 静默忽略且 MUST NOT 视为非法，其类型与内容 MUST NOT 被判定。

`type` 不为 `Recreate`（含 `type` 为空）时，入参 `rollingUpdate` 存在但不是 map MUST 失败并中断渲染，失败消息 MUST 使用 `[apps.deploymentStrategy]` 前缀；`rollingUpdate` 缺失、`null`、空字符串或为空 map 时 MUST NOT 渲染该字段，也 MUST NOT 失败。

`rollingUpdate` 为非空 map 时，系统 MUST 先校验 `maxSurge` 与 `maxUnavailable`：两者同时按数值等价于 0 时 MUST 失败并中断渲染，失败消息 MUST 使用 `[apps.deploymentStrategy]` 前缀并同时指出两个字段；等价于 0 的写法 MUST 至少包含 `0`、`00`、`0%`、`00%` 及其加引号写法，MUST 包含经同级 `<字段>Alias` 取得的取值；只有其中一个等价于 0、两者均缺失或两者均不为 0 时 MUST NOT 因此失败。

校验通过后，`rollingUpdate` 非空 map MUST 渲染该字段；`type` 为空时 MUST 按隐式默认值 `RollingUpdate` 采用同一条件，因此 MUST 渲染 `rollingUpdate` 且 MUST NOT 渲染 `type`。系统 MUST NOT 为 `rollingUpdate` 补充 `maxSurge`、`maxUnavailable` 或任何内部默认值。

#### Scenario: type 为空且 rollingUpdate 非空

- **WHEN** 入参为 `{rollingUpdate: {maxSurge: 1}}`
- **THEN** 只渲染 `rollingUpdate`，不渲染 `type`

#### Scenario: Recreate 忽略 rollingUpdate

- **WHEN** 入参为 `{type: "Recreate", rollingUpdate: {maxSurge: 1}}`
- **THEN** 只渲染 `type: Recreate`，不渲染 `rollingUpdate`，不失败

#### Scenario: Recreate 忽略非 map rollingUpdate

- **WHEN** 入参为 `{type: "Recreate", rollingUpdate: "invalid"}`
- **THEN** 只渲染 `type: Recreate`，不渲染 `rollingUpdate`，不失败

#### Scenario: Recreate 忽略双零 rollingUpdate

- **WHEN** 入参为 `{type: Recreate, rollingUpdate: {maxSurge: 0, maxUnavailable: 0}}`
- **THEN** 只渲染 `type: Recreate`，不渲染 `rollingUpdate`，不失败

#### Scenario: 非 Recreate 的字符串 rollingUpdate 中断

- **WHEN** 入参为 `{rollingUpdate: "invalid"}`
- **THEN** 失败并中断渲染，错误消息指出 `[apps.deploymentStrategy] rollingUpdate:`

#### Scenario: 非 Recreate 的列表 rollingUpdate 中断

- **WHEN** 入参为 `{type: "RollingUpdate", rollingUpdate: [1]}`
- **THEN** 失败并中断渲染，错误消息指出 `[apps.deploymentStrategy] rollingUpdate:`

#### Scenario: RollingUpdate 渲染 rollingUpdate

- **WHEN** 入参为 `{type: "RollingUpdate", rollingUpdate: {maxSurge: 1, maxUnavailable: "30%"}}`
- **THEN** 渲染 `type: RollingUpdate` 与含 `maxSurge: 1`、`maxUnavailable: 30%` 的 `rollingUpdate`

#### Scenario: rollingUpdate 缺失

- **WHEN** 入参为 `{type: "RollingUpdate"}`
- **THEN** 只渲染 `type: RollingUpdate`，不渲染 `rollingUpdate`，不补默认值，不失败

#### Scenario: rollingUpdate 为空 map

- **WHEN** 入参为 `{type: "RollingUpdate", rollingUpdate: {}}`
- **THEN** 只渲染 `type: RollingUpdate`，不渲染 `rollingUpdate`，不失败

#### Scenario: rollingUpdate 为空字符串

- **WHEN** 入参为 `{type: "RollingUpdate", rollingUpdate: ""}`
- **THEN** 只渲染 `type: RollingUpdate`，不渲染 `rollingUpdate`，不失败

#### Scenario: 双零整数中断

- **WHEN** 入参为 `{rollingUpdate: {maxSurge: 0, maxUnavailable: 0}}`
- **THEN** 失败并中断渲染，错误消息包含 `[apps.deploymentStrategy]`、`maxSurge` 与 `maxUnavailable`

#### Scenario: 双零百分比与混合写法中断

- **WHEN** 入参为 `{maxSurge: "0%", maxUnavailable: "00%"}` 或 `{maxSurge: 0, maxUnavailable: "0%"}`
- **THEN** 失败并中断渲染，错误消息使用 `[apps.deploymentStrategy]` 前缀

#### Scenario: 双零加引号写法中断

- **WHEN** 入参为 `{maxSurge: "0", maxUnavailable: "00%"}`
- **THEN** 失败并中断渲染

#### Scenario: 双零别名取值中断

- **WHEN** 入参为 `{maxSurgeAlias: 0, maxSurge: 5, maxUnavailable: 0}`
- **THEN** 失败并中断渲染，错误消息使用 `[apps.deploymentStrategy]` 前缀

#### Scenario: 单零保留

- **WHEN** 入参为 `{maxSurge: 0}` 或 `{maxSurge: 0, maxUnavailable: "30%"}`
- **THEN** 为 0 的 `maxSurge` 照常渲染，不失败

#### Scenario: 两者均非零正常渲染

- **WHEN** 入参为 `{maxSurge: 1, maxUnavailable: 1}`
- **THEN** 渲染 `rollingUpdate`，不失败

### Requirement: rollingUpdate 委托渲染

系统 MUST 把校验通过的入参 `rollingUpdate` 原样交给 `apps.rollingUpdateDeployment` 渲染，并 MUST 把其返回的 map 渲染在 `rollingUpdate` 字段下；系统 MUST NOT 在本能力中重新实现该子模板的内部字段。

子模板返回空输出时系统 MUST NOT 渲染 `rollingUpdate`，且 MUST NOT 中断渲染。子模板返回无效 YAML 或非 map 时系统 MUST 失败并中断渲染。

#### Scenario: 委托子模板渲染

- **WHEN** 入参为 `{type: RollingUpdate, rollingUpdate: {maxSurge: 1, maxUnavailable: "30%"}}`
- **THEN** `rollingUpdate` 下的内容由 `apps.rollingUpdateDeployment` 决定，本能力不重复渲染其内部字段

#### Scenario: 子模板返回空输出

- **WHEN** `apps.rollingUpdateDeployment` 返回空输出
- **THEN** 不渲染 `rollingUpdate`，不失败；`type` 非空时仍渲染 `type`

#### Scenario: 子模板返回无效 YAML

- **WHEN** `apps.rollingUpdateDeployment` 返回无效 YAML
- **THEN** 失败并中断渲染

#### Scenario: 子模板返回非 map

- **WHEN** `apps.rollingUpdateDeployment` 返回 YAML 标量或数组
- **THEN** 失败并中断渲染

### Requirement: DaemonSetUpdateStrategy 渲染条件与枚举

`definitions.daemonSetUpdateStrategy` MUST 渲染 DaemonSetUpdateStrategy 的 `rollingUpdate` 与 `type` 字段，输出顺序 MUST 为 `rollingUpdate` 在前、`type` 在后。未被读取的键 MUST 静默忽略。

`type`：

- 缺失、`null` 与空字符串 MUST 归并为未设置，MUST NOT 渲染该字段且 MUST NOT 失败，由 Kubernetes API 采用默认值 `RollingUpdate`。
- 字面字符串 `null` MUST NOT 视为未设置，MUST 按枚举校验失败。
- 非空时 MUST 大小写不敏感匹配 `RollingUpdate` 或 `OnDelete` 并归一化为官方拼写；其他取值 MUST 失败并中断渲染。
- 非 string 类型 MUST 失败并中断渲染。

`rollingUpdate`：

- `type` 为 `OnDelete` 时 MUST NOT 读取、渲染或校验 `rollingUpdate`，其类型与内容 MUST NOT 被判定。
- `type` 不为 `OnDelete`（含 `type` 未设置）时，`rollingUpdate` 存在但不是 map MUST 失败并中断渲染；缺失、`null`、空字符串或空 map MUST 不渲染该字段且 MUST NOT 失败。
- `rollingUpdate` 为非空 map 时 MUST 先校验 `maxSurge` 与 `maxUnavailable`：两者同时按数值等价于 0 时 MUST 失败并中断渲染，失败消息 MUST 使用 `[definitions.daemonSetUpdateStrategy]` 前缀并同时指出两个字段；等价于 0 的写法 MUST 至少包含 `0`、`00`、`0%`、`00%` 及其加引号写法，MUST 包含经同级 `<字段>Alias` 取得的取值；只有其中一个等价于 0、两者均缺失或两者均不为 0 时 MUST NOT 因此失败。
- 校验通过后 MUST 委托 `apps.rollingUpdateDaemonSet` 渲染；该依赖返回空输出时 MUST 省略该字段且 MUST NOT 失败，返回无效 YAML 时 MUST 失败并中断渲染。

#### Scenario: type 未设置且 rollingUpdate 非空

- **WHEN** 入参为 `{rollingUpdate: {maxSurge: 1}}`
- **THEN** 只渲染 `rollingUpdate`，不渲染 `type`

#### Scenario: 类型归一化

- **WHEN** 入参为 `{type: "ondelete"}` 或 `{type: "ROLLINGUPDATE"}`
- **THEN** 分别渲染 `type: OnDelete` 与 `type: RollingUpdate`

#### Scenario: OnDelete 忽略 rollingUpdate

- **WHEN** 入参为 `{type: "OnDelete", rollingUpdate: {maxSurge: 1}}` 或 `{type: "OnDelete", rollingUpdate: "invalid"}`
- **THEN** 只渲染 `type: OnDelete`，不渲染 `rollingUpdate`，不失败

#### Scenario: OnDelete 忽略双零 rollingUpdate

- **WHEN** 入参为 `{type: "OnDelete", rollingUpdate: {maxSurge: 0, maxUnavailable: 0}}`
- **THEN** 只渲染 `type: OnDelete`，不渲染 `rollingUpdate`，不失败

#### Scenario: 未设置 type 时非法 rollingUpdate 中断

- **WHEN** 入参为 `{rollingUpdate: "invalid"}` 或 `{type: "RollingUpdate", rollingUpdate: [1]}`
- **THEN** 失败并中断渲染，错误消息指出 `[definitions.daemonSetUpdateStrategy] rollingUpdate:`

#### Scenario: rollingUpdate 为空内容

- **WHEN** 入参为 `{type: "RollingUpdate", rollingUpdate: {}}` 或 `{type: "RollingUpdate", rollingUpdate: ""}`
- **THEN** 只渲染 `type: RollingUpdate`，不渲染 `rollingUpdate`，不失败

#### Scenario: 枚举非法中断

- **WHEN** 入参为 `{type: "Recreate"}` 或 `{type: "null"}`
- **THEN** 失败并中断渲染，错误消息指出取值不在 `OnDelete`、`RollingUpdate` 允许值列表中

#### Scenario: 子模板返回空输出

- **WHEN** `apps.rollingUpdateDaemonSet` 返回空输出
- **THEN** 只渲染 `type`，不渲染 `rollingUpdate`，不失败

#### Scenario: 子模板返回无效 YAML

- **WHEN** `apps.rollingUpdateDaemonSet` 返回无效 YAML
- **THEN** 失败并中断渲染，错误消息指出 `[definitions.daemonSetUpdateStrategy] rollingUpdate:`

#### Scenario: 双零整数中断

- **WHEN** 入参为 `{rollingUpdate: {maxSurge: 0, maxUnavailable: 0}}`
- **THEN** 失败并中断渲染，错误消息包含 `[definitions.daemonSetUpdateStrategy]`、`maxSurge` 与 `maxUnavailable`

#### Scenario: 双零百分比与混合写法中断

- **WHEN** 入参为 `{maxSurge: "0%", maxUnavailable: "00%"}` 或 `{maxSurge: 0, maxUnavailable: "0%"}`
- **THEN** 失败并中断渲染，错误消息使用 `[definitions.daemonSetUpdateStrategy]` 前缀

#### Scenario: 双零加引号写法中断

- **WHEN** 入参为 `{maxSurge: "0", maxUnavailable: "00%"}`
- **THEN** 失败并中断渲染

#### Scenario: 双零别名取值中断

- **WHEN** 入参为 `{maxSurgeAlias: 0, maxSurge: 5, maxUnavailable: 0}`
- **THEN** 失败并中断渲染，错误消息使用 `[definitions.daemonSetUpdateStrategy]` 前缀

#### Scenario: 单零保留

- **WHEN** 入参为 `{maxSurge: 0}` 或 `{maxSurge: 0, maxUnavailable: "30%"}`
- **THEN** 为 0 的 `maxSurge` 照常渲染，不失败

#### Scenario: 两者均非零正常渲染

- **WHEN** 入参为 `{maxSurge: 1, maxUnavailable: 1}`
- **THEN** 渲染 `rollingUpdate`，不失败

### Requirement: 滚动更新参数渲染

系统 MUST 把入参 `maxSurge`、`maxUnavailable` 渲染为 `rollingUpdate` 下的同名字段，字段顺序 MUST 为 `maxSurge` 在前、`maxUnavailable` 在后。

每个字段 MUST 在自身取值为非空时渲染，MUST 在其缺失或为空时省略该字段。两个字段同时等价于 0 时 MUST 各自按取值渲染，MUST NOT 省略任一字段。

显式 `null`（含 `~` 与空值键）MUST 按空值处理，与缺失等价，MUST NOT 参与形态校验，MUST NOT 渲染该字段。

系统 MUST NOT 渲染 `status` 或其他字段，MUST NOT 为缺失字段补充 `25%` 等 API 默认值。

两字段 MUST 支持同级 `<字段>Alias` 键名，且其值优先于同名字段。

百分比取值 MUST 以不带引号的字符串形式输出，例如 `maxSurge: 25%`。

#### Scenario: 两个字段均提供

- **WHEN** 入参为 `{maxSurge: 1, maxUnavailable: "30%"}`
- **THEN** 渲染 `maxSurge` 与 `maxUnavailable` 两个字段，且 `maxSurge` 在前

#### Scenario: 只提供一个字段

- **WHEN** 入参只包含 `maxSurge`
- **THEN** 只渲染 `maxSurge`，不渲染 `maxUnavailable`，也不补充任何默认值

#### Scenario: 两个字段均缺失

- **WHEN** 入参为空 map
- **THEN** 返回空输出，不渲染任何字段，不中断渲染

#### Scenario: 使用 Alias 键

- **WHEN** 入参为 `{maxSurgeAlias: 2, maxSurge: 5}`
- **THEN** 渲染 `maxSurge: 2`

#### Scenario: 显式 null 取值

- **WHEN** 入参为 `{maxSurge: null}`、`{maxSurge: ~}` 或含空值键 `maxSurge:` 的等价写法
- **THEN** 不渲染该字段，不中断渲染

#### Scenario: 空别名回退规范键

- **WHEN** 入参为 `{maxSurgeAlias: null, maxSurge: 5}`
- **THEN** 渲染 `maxSurge: 5`

#### Scenario: 两个字段同时为 0 照常渲染

- **WHEN** 入参为 `{maxSurge: 0, maxUnavailable: 0}` 或 `{maxSurge: 0, maxUnavailable: "0%"}`
- **THEN** 渲染 `maxSurge: 0` 与 `maxUnavailable: 0`/`0%` 两个字段，不省略、不中断

### Requirement: RollingUpdateDaemonSet 取值

`apps.rollingUpdateDaemonSet` MUST 按官方字段顺序渲染 `maxSurge` 与 `maxUnavailable` 两个 IntOrString 字段，且 MUST NOT 输出其他字段。

- `maxSurge` MUST 接受非负整数或非负百分比整数，百分比 MUST NOT 设上限。
- `maxUnavailable` MUST 接受非负整数或 `0%` 至 `100%` 的百分比整数。
- 任一字段缺失、`null` 或为空字符串时 MUST 不渲染该字段且 MUST NOT 失败。
- 负数、小数、带符号值、`maxUnavailable` 超过 `100%` 的百分比与其他非法形态 MUST 失败并中断渲染。
- 两个字段同时等价于 0 时 MUST 各自按取值渲染，MUST NOT 省略任一字段，MUST NOT 因此失败；只有其中一个为 0 时 MUST 同样渲染该字段。
- MUST NOT 补充 API 默认值，MUST NOT 校验百分比换算后的副本数关系与整数字段上限。

#### Scenario: 整数与百分比

- **WHEN** 入参为 `{maxSurge: 1, maxUnavailable: "30%"}`
- **THEN** 依次渲染 `maxSurge: 1` 与 `maxUnavailable: 30%`

#### Scenario: maxSurge 百分比无上限

- **WHEN** 入参为 `{maxSurge: "500%"}`
- **THEN** 渲染 `maxSurge: 500%`，不失败

#### Scenario: maxUnavailable 百分比下界

- **WHEN** 入参为 `{maxUnavailable: "0%"}`
- **THEN** 渲染 `maxUnavailable: 0%`

#### Scenario: maxUnavailable 百分比上界

- **WHEN** 入参为 `{maxUnavailable: "100%"}`
- **THEN** 渲染 `maxUnavailable: 100%`

#### Scenario: 双零照常渲染

- **WHEN** 入参为 `{maxSurge: 0, maxUnavailable: 0}` 或 `{maxSurge: "0%", maxUnavailable: "0%"}`
- **THEN** 渲染两个字段，不省略、不失败

#### Scenario: 单零保留

- **WHEN** 入参为 `{maxSurge: 0}` 或 `{maxUnavailable: 0}`
- **THEN** 渲染对应的 `0`，不省略

#### Scenario: 百分比超范围中断

- **WHEN** 入参为 `{maxUnavailable: "101%"}`
- **THEN** 失败并中断渲染，错误消息指出 `[apps.rollingUpdateDaemonSet] maxUnavailable:`

#### Scenario: 非法形态中断

- **WHEN** 入参为负数、`"1.5"`、`"+1"` 或 `"abc"`
- **THEN** 失败并中断渲染，错误消息指出对应字段

#### Scenario: 字段缺失省略

- **WHEN** 入参为 `{}` 或不含任一字段
- **THEN** 不输出任何字段，不失败

## REMOVED Requirements

### Requirement: 两个字段同时为 0 时省略

- Reason: 双零策略会被 Kubernetes API 拒绝且无法滚动更新，静默省略会掩盖错误输入；本 change 把该组合改为在策略模板中断渲染。
- Migration: 直接调用 `apps.rollingUpdateDeployment` 且依赖双零省略的调用方，应改用 `apps.deploymentStrategy`，或自行保证两个字段不同时为 0；直接调用时双零将各自渲染。

## 非目标

- 不校验 `maxSurge`、`maxUnavailable` 之外的其他策略字段或联动约束。
- 不改变 `maxSurge`、`maxUnavailable` 的取值形态、上限、别名与空值语义。
- 不改变 `Recreate`、`OnDelete` 对 `rollingUpdate` 的忽略语义与非 map 输入的失败行为。
- 不处理 values Schema、示例与用户文档。
