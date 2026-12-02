---
change-id: fix-regex-yaml-quoted
updated_at: "2026-12-02T17:09:45Z"
---

# 以 YAML 标量解码替换 SYS.YAML_QUOTED

## 目标

- 消除 `SYS.YAML_QUOTED` 正则剥离，改为按 YAML 标量语义解码。
- 修正带引号数字被错误接受、转义与单引号双写无法解码、块标量无法识别，以及大整数科学计数法问题。

## 需求

- 全 Chart 的 102 处代码调用 MUST 全部迁移；完成后不得再引用 `SYS.YAML_QUOTED`，并从 `base.env` 删除该常量。
- `base.get` 返回的 YAML 标量文本 MUST 按单个 YAML 标量解码后使用：
  - string 字段 MUST 正确解码双引号转义、单引号双写与块标量，不得残留外层引号或标量指示符。
  - bool 字段 MUST 接受原生 bool 或字符串 `true`/`false`。
  - int 字段 MUST 接受原生整数或无小数 float64；带引号整数字符串按字段规格接受或拒绝。
  - IntOrString 字段 MUST 接受原生整数或无小数 float64，以及百分比字符串。
- 以下字段 MUST 拒绝带引号整数字符串：`apps.deploymentSpec` 的 `progressDeadlineSeconds`、`revisionHistoryLimit`，`core.podSpec` 的 `activeDeadlineSeconds`、`terminationGracePeriodSeconds`，`definitions.preferredSchedulingTerm` 的 `weight`，以及 `definitions.podAffinity`/`definitions.podAntiAffinity` preferred 归一化的 `weight`。
- `apps.deploymentSpec` 的 `replicas` MUST 接受带引号整数（含 `"0"` 与 `"3"`）；原生 0 与字符串 `"0"` 均 MUST 渲染为 `replicas: 0`。
- `apps.deploymentSpec` 的 `minReadySeconds` MUST 继续接受带引号整数（含 `"0"`）；显式 0 MUST 渲染为 `minReadySeconds: 0`。
- 未明确要求拒绝带引号整数的既有整数字段 MUST 保持当前接受范围；除字符串字段的非字符串中断与 `nodePublishSecretRef` 取值来源扩展外，其他字段的类型、默认值、枚举与失败边界 MUST 保持不变。
- 字符串字段取值为原生 bool、数值或集合时 MUST 中断渲染。
- `definitions.csiVolumeSource` 的 `nodePublishSecretRef` MUST 经 `base.get` 取值，支持同名 Alias 与数据源优先级；string 形态按 YAML 标量语义解码，map 形态原样透传，list 与其他标量 MUST 以 `[definitions.csiVolumeSource]` 前缀中断。
- 整数值浮点在取值、map 与 slice 渲染链路中 MUST 输出十进制整数文本，不得输出 `1e+06` 或 `2.147483647e+09`。
- 字符串简写中的引号占位符（service reference 等正则捕获）MUST 按简写语法折叠；valueFrom 等直接来自 `base.get` 的简写字符串 MUST 按 YAML 标量语义解码后再拆分。

## 调查发现

- `SYS.YAML_QUOTED` 共 104 处引用：102 处代码调用、2 处注释；另有 1 处 `base.env` 定义。覆盖 bool、int、IntOrString、string 与字符串简写捕获。
- Go RE2 不支持反向引用，正则无法同时做到“同类引号配对”和保持现有 `$1` 捕获；即使改成双分支命名组，也无法解码双引号转义、单引号双写与块标量。
- 当前 `replicas: "3"` 会渲染为 3；`replicas: 1000000` 因 `base.get` 序列化为 `1e+06` 而中断；`replicas: "2147483647"` 经父级 `fromYaml` 往返后输出 `2.147483647e+09`。

## 方案结论

- 不修补正则本身；以统一的 YAML 标量解码替代，删除 `SYS.YAML_QUOTED`，并同步规则与注释。
- 按目标类型分派解码结果：string、bool、int、IntOrString、字符串简写捕获分别处理；逐字段接受策略由 design 固定。
- 修复数值序列化：取值侧与 map/slice 渲染侧对整数值浮点归一化为十进制整数。
- 全 Chart 迁移与验证一并执行；任一字段验证不通过时回到 explore 调整，不带缺陷进入实现。

## 已知行为变化

- 6 条由既有规格明确要求拒绝带引号整数的路径改为中断；`replicas` 从拒绝路径移除，改为接受所有带引号整数。
- 字符串字段对非字符串标量由静默按文本处理改为中断。
- `nodePublishSecretRef` 支持同名 Alias 与 `.Values` 等数据源；list 与其他标量以模板前缀中断。
- 整数值 float64 在取值与 map/slice 渲染链路输出十进制整数。

## 约束

- 全 Chart 影响已确认；所有受影响字段必须有验证证据。
- 相关问题一并修复并统一验证。
- 未确认的行为变化不得通过实现便利引入。

## 非目标

- 不改变 `base.get` 的取值优先级、别名、合并语义与空值归并。
- 不改变 Kubernetes API 字段语义、默认值或枚举。
- 不新增用户可见字段。

## 验收

- 仓库内不再引用 `SYS.YAML_QUOTED`，`base.env` 不再定义该常量。
- 6 条拒绝路径中断；`replicas` 接受原生 0、`"0"` 与 `"3"`，分别渲染 `0`、`0`、`3`；`minReadySeconds` 接受 `"0"` 与 `"3"`；其余整数字段保持既有接受范围。
- 字符串字段正确解码 `"a\nb"`、`'it''s'` 与块标量，不残留引号或指示符；非字符串标量中断。
- `nodePublishSecretRef` 通过直接键、同名 Alias 或 `.Values` 提供 string/map 时按形态处理；list、数字、布尔与其他类型以 `[definitions.csiVolumeSource]` 前缀中断。
- `replicas: 1000000` 与 `replicas: "2147483647"` 均以十进制整数渲染，不出现科学计数法。
- 全部受影响模板通过最小 application Chart 的 `helm template` 验证；失败场景仍按原边界中断。

## 开放问题

- 无阻塞性开放问题；逐字段接受策略、解码能力命名与文件边界由 design 唯一确定。
