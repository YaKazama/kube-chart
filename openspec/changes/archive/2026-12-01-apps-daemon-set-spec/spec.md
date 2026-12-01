---
updated_at: "2026-12-01T11:16:15Z"
---

# DaemonSetSpec 字段补全规格

## MODIFIED Requirements

### Requirement: DaemonSetSpec 字段范围

`apps.daemonSetSpec` MUST 直接读取当前 map 上下文，并按 DaemonSetSpec 官方字段顺序依次渲染 `minReadySeconds`、`revisionHistoryLimit`、`selector`、`template`、`updateStrategy`。模板 MUST NOT 输出 `status` 或其他字段；未列出的输入字段 MUST 静默忽略且不导致失败。`selector` 与 `template` 的渲染行为、标签合并与失败边界 MUST 保持不变，其中 `selector` MUST 先于 `template` 输出。

#### Scenario: 全字段按官方顺序渲染

- **WHEN** 入参包含五个字段且取值合法
- **THEN** 输出依次为 `minReadySeconds`、`revisionHistoryLimit`、`selector`、`template`、`updateStrategy`

#### Scenario: 只渲染必填字段

- **WHEN** 入参只包含 `selector` 与 `template`
- **THEN** 输出只包含 `selector` 与 `template`，且 `selector` 在 `template` 之前

#### Scenario: 未知字段静默忽略

- **WHEN** 入参同时包含 `status` 或 DaemonSetSpec 之外的其他键
- **THEN** 输出不包含这些键，也不失败

## ADDED Requirements

### Requirement: minReadySeconds 与 revisionHistoryLimit 取值

`apps.daemonSetSpec` MUST 支持可选的 `minReadySeconds` 与 `revisionHistoryLimit` 整数字段，二者取值规则一致。

- 缺失、`null` 或空字符串时 MUST 不渲染该字段，由 Kubernetes API 默认值生效，MUST NOT 失败。
- MUST 接受整数与纯十进制整数字符串。
- `values.yaml` 来源的数字由 Helm 解码为浮点，MUST 按其序列化结果接受：十进制文本形态的 6 位及以下整数 MUST 按整数接受；7 位及以上整数因以科学计数法序列化 MUST 失败并中断渲染。
- 以原生整数传入的值 MUST 接受至 `2147483647`，超过 MUST 失败并中断渲染；本模板 MUST NOT 把浮点整数补写为十进制文本以规避该限制。
- 显式 `0` MUST 渲染为 `0`，MUST NOT 视为未设置。
- 负数、含小数部分的值与其他类型 MUST 失败并中断渲染。
- MUST NOT 为两个字段写入替代默认值。
- 本模板主动产生的失败消息 MUST 使用 `[apps.daemonSetSpec]` 前缀；委托公共模板产生的失败保留其自身前缀。

#### Scenario: 显式 0 被保留

- **WHEN** 入参为 `minReadySeconds: 0` 与 `revisionHistoryLimit: 0`
- **THEN** 输出包含 `minReadySeconds: 0` 与 `revisionHistoryLimit: 0`

#### Scenario: 整数字符串

- **WHEN** 入参为 `minReadySeconds: "30"` 与 `revisionHistoryLimit: "5"`
- **THEN** 输出包含 `minReadySeconds: 30` 与 `revisionHistoryLimit: 5`

#### Scenario: 原生整数上限边界有效

- **WHEN** 以原生整数传入 `minReadySeconds: 2147483647` 或 `revisionHistoryLimit: 2147483647`
- **THEN** 对应字段按原值渲染，不失败

#### Scenario: values.yaml 来源有效上限

- **WHEN** `values.yaml` 声明 `minReadySeconds: 999999` 或 `revisionHistoryLimit: 999999`
- **THEN** 对应字段按原值渲染，不失败

#### Scenario: values.yaml 来源超出有效上限中断

- **WHEN** `values.yaml` 声明 `minReadySeconds: 1000000` 或 `revisionHistoryLimit: 1000000`
- **THEN** 渲染失败并中断

#### Scenario: 缺失或空值省略

- **WHEN** 任一字段缺失、为 `null` 或为空字符串
- **THEN** 该字段不出现在输出中，且渲染不失败

#### Scenario: 负数中断

- **WHEN** 任一字段为负数
- **THEN** 渲染失败并中断，错误消息指出失败的数值不在 `[0, 2147483647]`

#### Scenario: 超过原生整数上限中断

- **WHEN** 以原生整数传入 `minReadySeconds: 2147483648` 或更大的整数
- **THEN** 渲染失败并中断

#### Scenario: 非整数中断

- **WHEN** 任一字段为小数、布尔值、数组或非整数字符串
- **THEN** 渲染失败并中断

### Requirement: updateStrategy 多类型归一化

`apps.daemonSetSpec` MUST 支持 `updateStrategy` 为 string 或 map 两种形态，并 MUST 直接读取当前 map 上下文中的该字段。`updateStrategy` 缺失、`null` 或空字符串时 MUST 不渲染该字段且 MUST NOT 失败。恢复为 map 的输入 MUST 按 map 规则处理；其余输入 MUST 按字符串简写匹配，既不能恢复为 map 也不能匹配字符串简写的输入 MUST 失败并中断渲染。

map 形态：

- MUST 把恢复后的 map 原样交给 `definitions.daemonSetUpdateStrategy`，MUST NOT 增删键、MUST NOT 归一化 `type`、MUST NOT 丢弃 `rollingUpdate`，MUST NOT 以非 map 值作为该子模板的上下文。
- 空 map MUST 不渲染该字段且 MUST NOT 失败。
- 未被子模板消费的键 MUST 静默忽略。

string 形态：

- 输入 MUST 按 `type`、`maxSurge`、`maxUnavailable` 三个位置值一次性全量匹配，MUST NOT 做部分匹配或分段匹配。
- `type` 位置 MUST 必填且非空，取值 MUST 为 `RollingUpdate` 或 `OnDelete`（大小写不敏感）；其他取值 MUST 匹配失败。
- `maxSurge`、`maxUnavailable` 位置 MUST 为整数、百分比整数、显式空字符串（`""` 或 `''`）或省略；小数与其他形态 MUST 匹配失败。
- 相邻位置值之间的分隔符 MUST 为一个或多个空白或逗号；分隔符 MUST NOT 省略，其他字符 MUST NOT 被视为分隔符。
- 位置值超过 3 个、存在未匹配的剩余输入或整体形态不符时 MUST 匹配失败并中断渲染。
- 捕获值 MUST 在归一化时剥离外层引号，并把仅由引号构成的占位折叠为空字符串，再写入 map：`type` 写入 `type`，`maxSurge`、`maxUnavailable` 写入 `rollingUpdate` 下的同名字段。
- `type` MUST 保留输入中的大小写原值，由 `definitions.daemonSetUpdateStrategy` 归一化为官方拼写。
- `type` 为 `OnDelete` 时 `rollingUpdate` 是否输出 MUST 由 `definitions.daemonSetUpdateStrategy` 决定。

`definitions.daemonSetUpdateStrategy` 返回无效 YAML MUST 失败并中断渲染；返回空输出时 MUST 省略 `updateStrategy` 字段且 MUST NOT 失败；返回 map MUST 渲染于 `updateStrategy` 字段下。

#### Scenario: string 空格分隔

- **WHEN** `updateStrategy` 为 `RollingUpdate 1 30%`
- **THEN** 渲染 `type: RollingUpdate` 与含 `maxSurge: 1`、`maxUnavailable: 30%` 的 `rollingUpdate`

#### Scenario: string 逗号分隔等价

- **WHEN** `updateStrategy` 为 `RollingUpdate,1,30%` 或 `RollingUpdate, 1 30%`
- **THEN** 渲染结果与 `RollingUpdate 1 30%` 一致

#### Scenario: string 仅类型

- **WHEN** `updateStrategy` 为 `OnDelete`
- **THEN** 只渲染 `type: OnDelete`，不渲染 `rollingUpdate`

#### Scenario: string 类型大小写不敏感

- **WHEN** `updateStrategy` 为 `rollingupdate 1`
- **THEN** 渲染 `type: RollingUpdate` 与 `rollingUpdate.maxSurge: 1`

#### Scenario: string 带滚动参数但类型为 OnDelete

- **WHEN** `updateStrategy` 为 `OnDelete 1`
- **THEN** 只渲染 `type: OnDelete`，不渲染 `rollingUpdate`，不失败

#### Scenario: string 显式空参数视为未提供

- **WHEN** `updateStrategy` 为 `RollingUpdate "" 30%` 或 `RollingUpdate '' 30%`
- **THEN** 渲染 `type: RollingUpdate` 与只含 `maxUnavailable: 30%` 的 `rollingUpdate`

#### Scenario: string 两个参数均为显式空

- **WHEN** `updateStrategy` 为 `RollingUpdate "" ""`
- **THEN** 只渲染 `type: RollingUpdate`，不渲染 `rollingUpdate`，不失败

#### Scenario: string 缺少 type 中断

- **WHEN** `updateStrategy` 为 `1 30%`
- **THEN** 失败并中断渲染，错误消息指出 `[apps.daemonSetSpec] updateStrategy:`

#### Scenario: string 类型非法中断

- **WHEN** `updateStrategy` 为 `Recreate` 或 `BlueGreen`
- **THEN** 失败并中断渲染，错误消息指出 `[apps.daemonSetSpec] updateStrategy:`

#### Scenario: string 参数超出 3 段中断

- **WHEN** `updateStrategy` 为 `RollingUpdate 1 30% 5`
- **THEN** 失败并中断渲染，错误消息指出 `[apps.daemonSetSpec] updateStrategy:`

#### Scenario: string 使用非法分隔符或省略分隔符中断

- **WHEN** `updateStrategy` 为 `RollingUpdate:1`、`RollingUpdate/1`、`RollingUpdate|1` 或 `RollingUpdate1`
- **THEN** 失败并中断渲染，错误消息指出 `[apps.daemonSetSpec] updateStrategy:`

#### Scenario: map 原样透传

- **WHEN** `updateStrategy` 为 `{type: RollingUpdate, rollingUpdate: {maxSurge: 1}, extra: x}`
- **THEN** 向 `definitions.daemonSetUpdateStrategy` 传递包含全部原始键的 map，输出只含 `type` 与 `rollingUpdate`

#### Scenario: map 不补出 type

- **WHEN** `updateStrategy` 为 `{rollingUpdate: {maxSurge: 1}}`
- **THEN** 只渲染 `rollingUpdate`，不渲染 `type`

#### Scenario: 空 map 不渲染且不失败

- **WHEN** `updateStrategy` 为 `{}`
- **THEN** 不渲染 `updateStrategy` 字段，不失败

#### Scenario: 子模板返回空输出

- **WHEN** `definitions.daemonSetUpdateStrategy` 返回空输出
- **THEN** 不渲染 `updateStrategy` 字段，不失败

#### Scenario: 子模板返回无效 YAML

- **WHEN** `definitions.daemonSetUpdateStrategy` 返回无效 YAML
- **THEN** 失败并中断渲染，错误消息指出 `[apps.daemonSetSpec] updateStrategy:`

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
- `rollingUpdate` 为非空 map 时 MUST 委托 `apps.rollingUpdateDaemonSet` 渲染；该依赖返回空输出时 MUST 省略该字段且 MUST NOT 失败，返回无效 YAML 时 MUST 失败并中断渲染。

#### Scenario: type 未设置且 rollingUpdate 非空

- **WHEN** 入参为 `{rollingUpdate: {maxSurge: 1}}`
- **THEN** 只渲染 `rollingUpdate`，不渲染 `type`

#### Scenario: 类型归一化

- **WHEN** 入参为 `{type: "ondelete"}` 或 `{type: "ROLLINGUPDATE"}`
- **THEN** 分别渲染 `type: OnDelete` 与 `type: RollingUpdate`

#### Scenario: OnDelete 忽略 rollingUpdate

- **WHEN** 入参为 `{type: "OnDelete", rollingUpdate: {maxSurge: 1}}` 或 `{type: "OnDelete", rollingUpdate: "invalid"}`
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

### Requirement: RollingUpdateDaemonSet 取值

`apps.rollingUpdateDaemonSet` MUST 按官方字段顺序渲染 `maxSurge` 与 `maxUnavailable` 两个 IntOrString 字段，且 MUST NOT 输出其他字段。

- `maxSurge` MUST 接受非负整数或非负百分比整数，百分比 MUST NOT 设上限。
- `maxUnavailable` MUST 接受非负整数或 `0%` 至 `100%` 的百分比整数。
- 任一字段缺失、`null` 或为空字符串时 MUST 不渲染该字段且 MUST NOT 失败。
- 负数、小数、带符号值、`maxUnavailable` 超过 `100%` 的百分比与其他非法形态 MUST 失败并中断渲染。
- 两个字段同时等价于 0 时 MUST 不输出任何字段，由 Kubernetes API 默认值生效，MUST NOT 失败；只有其中一个为 0 时 MUST 渲染该字段。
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

#### Scenario: 双零省略

- **WHEN** 入参为 `{maxSurge: 0, maxUnavailable: 0}` 或 `{maxSurge: "0%", maxUnavailable: "0%"}`
- **THEN** 不输出任何字段，不失败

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

## 非目标

- 不改变 `selector` 与 `template` 的渲染、标签合并与失败行为。
- 不修改 `apps.daemonSet` 输出的 `apiVersion`、`kind` 与 `metadata` 结构。
- 不修改 `apps.deploymentSpec`、`apps.deploymentStrategy` 与 `apps.rollingUpdateDeployment` 的既有行为。
- 不输出 `status`，不处理 values Schema，不新增示例与用户文档。
