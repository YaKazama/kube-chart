# 统一 Quantity 与 Time/Duration 校验设计

## 技术目标

- capability：`base.quantity`、`base.time`
- artifact-type：Helm 命名模板（公共基础能力）
- target：`templates/base/_k8s.tpl`（`base.quantity`、`base.time` 定义区段）

## 设计决策

### Decision: 通用 Quantity 并入 base.quantity 分派

- requirements：`base.quantity 通用 Quantity 分派`
- choice：`base.quantity` category 增加 `generic` 并委托新增 `base.quantity.generic`；移除 `definitions.quantity` 与 `_Quantity.tpl`；两个 HPA 定义模板的三处调用改传 `list <raw "generic">`
- rationale：Quantity 属 Kubernetes API 公共类型，与 name/labels 同级；单一入口复用既有类别分派。

### Decision: 通用 Quantity 正则按官方语法校正

- requirements：`通用 Quantity 语法`
- choice：`K8S.QUANTITY_GENERIC` 改为 `^[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:(?:Ki|Mi|Gi|Ti|Pi|Ei)|[mkMGTPE]|[eE][+-]?(?:\d+(?:\.\d*)?|\.\d+))?$`
- rationale：官方语法允许任意小数位与有符号数指数；文档说明超精度值按舍入处理而非拒收。

### Decision: Time 与 Duration 正则拆分

- requirements：`base.time 的整数秒、Duration 与 Time 校验`
- choice：`K8S.TIME` 仅保留 RFC3339；新增 `K8S.DURATION` 覆盖 Go duration（含 `.5s`、`1.s`）；`base.time` 先转换整数秒，再依次匹配 Duration 与 Time
- rationale：官方 Time 为 RFC3339、Duration 为 Go duration；混合正则无法准确表达两类语法。

### Decision: 保持既有类别与整数秒入口

- requirements：`base.quantity 通用 Quantity 分派`、`base.time 的整数秒、Duration 与 Time 校验`
- choice：`cpu`/`memory`/`storage`/`extended`/`ge` 与单入口 `base.time` 保持不变，不拆分 Time 与 Duration 模板
- rationale：draft 明确非目标，并保持既有调用方行为不变。

## 依赖契约

### Dependency: `base.env`

- availability：existing
- source：`templates/base/_env.tpl`
- operation：update
- input：`include "base.env" ""`；经 `fromYaml` 恢复常量 Map
- output：常量 Map；`K8S.QUANTITY_GENERIC` 更新为官方语法，`K8S.TIME` 仅保留 RFC3339，新增 `K8S.DURATION` 覆盖 Go duration
- ownership：依赖层负责集中常量结构与 YAML 转义；本层只读取目标键传入正则函数

### Dependency: `base.scalar`

- availability：existing
- source：`templates/base/_scalar.tpl`
- operation：consume
- input：YAML 标量文本 string
- output：含 `kind` 与 `value` 的 map；`invalid`、`bool` 与 string 由调用方按契约区分
- ownership：依赖层负责一次 YAML 标量解码；`base.quantity.generic` 负责类型、空值与 Quantity 语法校验

### Dependency: `base.quantity`

- availability：existing
- source：`templates/base/_k8s.tpl`
- operation：update
- input：`list [value, category]`；category 为 `cpu`、`memory`、`storage`、`extended`、`generic`；`generic` 的 value 为 YAML 标量文本 string
- output：按类别返回归一化文本；`generic` 返回 trim 后原文本；非法输入以对应 `[base.quantity…]` 前缀中断
- ownership：依赖层保留既有类别与比较器；本层在分派中新增 `generic` 与 `base.quantity.generic` 实现

### Dependency: `base.time`

- availability：existing
- source：`templates/base/_k8s.tpl`
- operation：update
- input：int、int64、float64 或 string 时间或时长值
- output：整数秒转换为 Go duration 文本；Go duration 与 RFC3339 原样返回；非法输入以 `[base.time]` 前缀中断
- ownership：依赖层保持单入口与整数秒转换；本层将正则分支调整为 Duration 与 Time 两类

### Dependency: `definitions.quantity`

- availability：existing
- source：`templates/api-resources/Definitions/_Quantity.tpl`
- operation：remove
- input：原契约：YAML 标量文本 string
- output：移除该 define 及其文件
- ownership：通用 Quantity 校验并入 `base.quantity.generic`

### Dependency: `definitions.metricTarget`

- availability：existing
- source：`templates/api-resources/Definitions/_MetricTarget.tpl`
- operation：update
- input：现有上下文 map 契约不变
- output：`averageValue` 与 `value` 改由 `base.quantity` generic 校验并保留文本
- ownership：依赖层负责字段结构与枚举；本层仅切换 Quantity 调用

### Dependency: `definitions.hpaScalingRules`

- availability：existing
- source：`templates/api-resources/Definitions/_HPAScalingRules.tpl`
- operation：update
- input：现有上下文 map 契约不变
- output：`tolerance` 改由 `base.quantity` generic 校验并保留文本
- ownership：依赖层负责字段清洗与渲染；本层仅切换 Quantity 调用

## 代码边界

### `templates/base/_env.tpl`

- access：write
- operations：update `K8S.QUANTITY_GENERIC`、`K8S.TIME`；add `K8S.DURATION`
- writable-scopes：`K8S.QUANTITY_GENERIC`、`K8S.TIME` 与新增 `K8S.DURATION` 键及紧邻注释

### `templates/base/_k8s.tpl`

- access：write
- operations：update `base.quantity` 分派与契约注释；add `base.quantity.generic`；update `base.time`
- writable-scopes：`base.quantity` 与 `base.time` 的契约注释与 define 块，新增 `base.quantity.generic` 契约注释与 define 块

### `templates/base/_scalar.tpl`

- access：read
- operations：核对 `base.scalar` 调用契约

### `templates/api-resources/Definitions/_Quantity.tpl`

- access：write
- operations：remove 文件
- writable-scopes：整文件（删除）

### `templates/api-resources/Definitions/_MetricTarget.tpl`

- access：write
- operations：update `averageValue` 与 `value` 的 Quantity 调用
- writable-scopes：`averageValue` 与 `value` 两处 include 调用行

### `templates/api-resources/Definitions/_HPAScalingRules.tpl`

- access：write
- operations：update `tolerance` 的契约注释与 Quantity 调用
- writable-scopes：`tolerance` 契约注释行与 include 调用行

### `openspec/references/core-capabilities.md`

- access：write
- operations：update Quantity 条目；add `base.time` 条目
- writable-scopes：`YAML 标量归一化` 章节的 Quantity 条目与新增 `base.time` 条目

## 验证设计

- 最小有效：隔离 fixture 装载真实 `templates/base/*`，调用 `base.quantity` `generic` 与 `base.time`，覆盖官方语法接受矩阵（含 `1.`、`.5`、`1.2345`、`1e3.5`、`1Ki`）与拒绝矩阵（`.`、`1.2.3`、`1e`、`1e+`、`1e3Ki`、`1GiB`、`1gi`、空文本、非 string、bool）。
- 较完整有效：同一 fixture 验证 `base.time` 整数秒转换（`300`、`90`、`1.0`、`0`、`-5`）、非整数 float 中断、Go duration（`1h30m`、`500ms`、`.5s`、`1.s`、`-1.5h`、`1µs`、`1μs`）与 RFC3339（含小数秒与偏移）原样返回；以真实 `definitions.metricTarget`、`definitions.hpaScalingRules` 及其真实依赖渲染 Quantity 字段，确认与 `base.quantity` generic 一致。
- 关键失败：非法 Quantity 保留 `[base.quantity.generic]` 前缀；非法时间保留 `[base.time]` 前缀；分派参数非法保留 `[base.quantity]` 前缀。
- 真实依赖与 fixture 边界：基础模板与 HPA 定义模板使用真实源码；fixture 仅承担最小 Chart 入口与 values。
