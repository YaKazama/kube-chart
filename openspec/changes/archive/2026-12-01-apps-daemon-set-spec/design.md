# DaemonSetSpec 字段补全设计

## 技术目标

- capability：`apps.daemonSetSpec`、`definitions.daemonSetUpdateStrategy`、`apps.rollingUpdateDaemonSet`
- artifact-type：Helm 命名模板（library Chart）与集中正则常量
- target：`templates/api-resources/Apps/_DaemonSetSpec.tpl` 中的 `apps.daemonSetSpec`；新建的 `templates/api-resources/Definitions/_DaemonSetUpdateStrategy.tpl` 中的 `definitions.daemonSetUpdateStrategy`；新建的 `templates/api-resources/Apps/_RollingUpdateDaemonSet.tpl` 中的 `apps.rollingUpdateDaemonSet`

## 设计决策

### Decision: 整数字段保留显式 0

- requirements：`DaemonSetSpec 字段范围`、`minReadySeconds 与 revisionHistoryLimit 取值`
- choice：在 `apps.daemonSetSpec` 内按官方顺序就地处理两个字段：`base.get` 取值 → `SYS.YAML_QUOTED` 剥引号并 `trim` → `base.int` 归一化 → `base.int.range` 校验 `0` 到 `2147483647` → `base.field` 渲染；取值存在即渲染，不使用正向阈值抑制，也不把浮点整数补写为十进制文本。
- rationale：DaemonSetSpec 的 `revisionHistoryLimit` 是区分显式零与未设置的指针语义，显式 `0` 必须保留；`2147483647` 来自官方 int32 上限。`base.get` 经 `toYamlPretty` 序列化浮点整数时，7 位及以上使用科学计数法（`1000000` → `1e+06`），因此 `values.yaml` 来源的有效上限为 `999999`；该限制由归档 change `2026-11-11-fix-base-string-normalize` 锁定且与 `apps.deploymentSpec` 一致，本 change 沿用而不在调用层规避。

### Decision: updateStrategy 形态分派

- requirements：`updateStrategy 多类型归一化`
- choice：先 `base.get` 取值并按需 `fromYaml` 恢复，再以 `base.isFromYamlError` 区分字符串简写与 map：错误形态按字符串简写用 `base.string.normalize` 归一化后以新增常量全量匹配，剥离捕获值外层引号并折叠占位，再构造 `type` 与 `rollingUpdate` 的子 map；其余情况原样委托恢复后的 map。两个分支统一委托 `definitions.daemonSetUpdateStrategy`，返回空输出时省略字段。
- rationale：`fromYaml` 对标量文本返回带 `Error` 键的 map，无法用 `kindIs "map"` 区分，必须使用与 `apps.deploymentSpec` 的 `strategy` 相同的错误形态判定。多类型只在调用层存在，子模板始终接收 map；`type` 的归一化与 `OnDelete` 抑制只在子模板执行一次，避免重复实现。list、布尔与数值等非 map 非标量文本进入简写分支后分别由 `base.string.normalize` 与全量匹配中断，不会作为子模板上下文下传。

### Decision: 字符串简写常量

- requirements：`updateStrategy 多类型归一化`
- choice：在 `base.env` 的 `APPS` 下新增 `DAEMON_SET.UPDATE_STRATEGY`，表达式与既有 `APPS.DEPLOYMENT.STRATEGY` 同构，`type` 备选改为 `rollingupdate|ondelete`，并保留三段捕获。
- rationale：工程规则要求项目固定正则集中在 `_env.tpl`，不得在业务模板内联复制；只新增必要键，不改动既有常量。

### Decision: OnDelete 抑制与双零省略

- requirements：`DaemonSetUpdateStrategy 渲染条件与枚举`、`RollingUpdateDaemonSet 取值`
- choice：`definitions.daemonSetUpdateStrategy` 以 `ne $type "OnDelete"` 决定是否读取 `rollingUpdate`，与 `apps.deploymentStrategy` 对 `Recreate` 的抑制同构；`apps.rollingUpdateDaemonSet` 复用 `trimAll`/`trimSuffix` 零值判据，两字段同时等价于 0 时返回空输出。
- rationale：官方文档规定 `maxSurge` 与 `maxUnavailable` 不可同时为 0，二者 API 默认值分别为 `0` 与 `1`；省略整个 `rollingUpdate` 比中断更符合 draft 已确认的行为，也与 deployment 链路一致。

### Decision: 子模板命名与依赖方向

- requirements：`updateStrategy 多类型归一化`
- choice：按 draft 已确认的命名创建 `definitions.daemonSetUpdateStrategy`，由它委托 `apps.rollingUpdateDaemonSet`。
- rationale：draft 的约束条目明确要求子模板命名为 `definitions.daemonSetUpdateStrategy` 与 `apps.rollingUpdateDaemonSet` 且不因 `Definitions` 复用性规则改名；仓库已有 `definitions.persistentVolumeClaimTemplate` 委托 `core.persistentVolumeClaimSpec` 的同向先例。风险：该依赖方向与「`Definitions` 不得依赖资源模板」的严格表述存在偏差，已由用户确认的命名要求覆盖。

### Decision: 失败消息归属

- requirements：`minReadySeconds 与 revisionHistoryLimit 取值`、`updateStrategy 多类型归一化`、`DaemonSetUpdateStrategy 渲染条件与枚举`、`RollingUpdateDaemonSet 取值`
- choice：本模板主动产生的失败使用 `[apps.daemonSetSpec]`、`[definitions.daemonSetUpdateStrategy]`、`[apps.rollingUpdateDaemonSet]` 前缀并携带字段名；委托 `base.*` 产生的失败保留其自身前缀。
- rationale：沿用项目既有失败消息约定，使错误归属可直接定位到产生者。

## 依赖契约

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`add`
- input：空 string `""`
- output：可由 `fromYaml` 恢复的非空 YAML map；本 change 新增 `APPS.DAEMON_SET.UPDATE_STRATEGY`，运行时值为 `^((?i:rollingupdate|ondelete))(?:[\s,]+(""|''|\d+%?))?(?:[\s,]+(""|''|\d+%?))?$`，`${1}` 为 `type`，`${2}` 为 `maxSurge`，`${3}` 为 `maxUnavailable`
- ownership：提供集中常量与表达式；`APPS.DAEMON_SET.UPDATE_STRATEGY` 由 `apps.daemonSetSpec` 读取，既有 `APPS.ROLLING_UPDATE.MAX_SURGE`、`APPS.ROLLING_UPDATE.MAX_UNAVAILABLE` 与 `SYS.YAML_QUOTED` 由消费模板只读读取

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list <当前上下文> <字段点分路径>`
- output：YAML 文本；缺失、显式 `null` 与空字符串标量时为空输出
- ownership：提供多层取值、同级别名识别、空值归并与序列化；调用模板负责字段生效条件与业务类型

### Dependency: `base.int`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：剥离外层引号后的非空 string
- output：十进制整数文本；小数、非整数字符串与其他类型 `fail`
- ownership：执行整数字符串形态与 int64 范围归一化；业务上限由调用方负责

### Dependency: `base.int.range`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：`list <整数> 0 2147483647`
- output：校验通过的整数；越界时 `fail`
- ownership：执行闭区间校验；业务字段选择与失败传播由调用方负责

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`base.get` 返回的原始 YAML 文本或字符串值
- output：解码后的 string；空内容返回空字符串，非 string 标量 `fail`
- ownership：按 YAML 标量语义解码与去引号；调用模板负责 trim、枚举与占位折叠

### Dependency: `base.string.enum`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`list <type 值> (list "OnDelete" "RollingUpdate")`
- output：允许值列表中的官方拼写；未命中 `fail`
- ownership：执行大小写不敏感枚举归一化；调用方负责空值判定与失败前缀

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：任一 `fromYaml` 返回值
- output：布尔字符串
- ownership：识别 Helm 的 YAML 解析错误形态；调用方负责错误消息与分支

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list <键名> <值> <渲染模板> [允许值列表]`
- output：字段 YAML；渲染结果为空时不输出
- ownership：负责字段序列化、引号与枚举校验路由；调用方负责生效条件与是否调用

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：子模板返回并经 `fromYaml` 恢复的值
- output：map YAML；非 map `fail`
- ownership：执行 `selector`、`template`、`updateStrategy` 的最终 map 类型门禁

### Dependency: `base.rollingUpdate`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：归一化后的非空 string 值
- output：合法时返回原字符串；空字符串或形态非法时 `fail`
- ownership：执行 IntOrString 形态的二次格式校验；字段生效条件、零值判据与百分比范围由调用方负责

### Dependency: `base.labels`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：当前上下文 map
- output：标签 map 的 YAML 文本；解析失败或非 map 时 `fail`
- ownership：生成基础标签；`selector` 的合并优先级与字段筛选由 `apps.daemonSetSpec` 负责

### Dependency: `definitions.labelSelector`

- availability：`existing`
- source：`templates/api-resources/Definitions/_LabelSelector.tpl`
- operation：`consume`
- input：仅含 `matchExpressions`、`matchLabels` 及同名别名的 map，`matchLabels` 必填
- output：LabelSelector YAML 字段片段；`matchLabels` 缺失或非 map 时 `fail`
- ownership：负责 LabelSelector 内部结构与 `matchExpressions` 归一化；调用方负责必填判断与基础标签合并

### Dependency: `core.podTemplateSpec`

- availability：`existing`
- source：`templates/api-resources/Core/_PodTemplateSpec.tpl`
- operation：`consume`
- input：原始上下文 map
- output：PodTemplateSpec YAML 字段片段；`metadata`、`spec` 无有效输出时省略
- ownership：负责 PodTemplateSpec 内部字段；调用方负责非空返回门禁

### Dependency: `definitions.daemonSetUpdateStrategy`

- availability：`existing`
- source：`templates/api-resources/Definitions/_DaemonSetUpdateStrategy.tpl`
- operation：`add`
- input：`type` 与 `rollingUpdate` 可能存在的 map；字符串简写已由调用方归一化为该形态，调用方 MUST NOT 传入非 map 值
- output：DaemonSetUpdateStrategy YAML 字段片段；`type` 与 `rollingUpdate` 均未生效时为空输出
- ownership：负责 `type` 枚举归一化、`OnDelete` 抑制与 `rollingUpdate` 生效条件；调用方负责形态分派、空输出省略与 YAML 错误保护

### Dependency: `apps.rollingUpdateDaemonSet`

- availability：`existing`
- source：`templates/api-resources/Apps/_RollingUpdateDaemonSet.tpl`
- operation：`add`
- input：非空 `rollingUpdate` map
- output：RollingUpdateDaemonSet YAML 字段片段；两个字段均未生效时为空输出
- ownership：负责 `maxSurge`、`maxUnavailable` 的取值校验、双零判定与渲染；调用方负责非空判定与空输出省略

## 代码边界

### `templates/base/_env.tpl`

- access：`write`
- operations：add `base.env` 输出中的 `APPS.DAEMON_SET.UPDATE_STRATEGY` 键
- writable-scopes：`APPS` 下新增的 `DAEMON_SET` 映射及其 `UPDATE_STRATEGY` 键

### `templates/api-resources/Apps/_RollingUpdateDaemonSet.tpl`

- access：`write`
- operations：add `apps.rollingUpdateDaemonSet` 命名模板及整体契约注释；add `maxSurge`、`maxUnavailable` 字段功能块、紧邻字段注释、双零判定与 `base.field` 委托
- writable-scopes：新建文件的全部内容

### `templates/api-resources/Definitions/_DaemonSetUpdateStrategy.tpl`

- access：`write`
- operations：add `definitions.daemonSetUpdateStrategy` 命名模板及整体契约注释；add `rollingUpdate`、`type` 字段功能块、紧邻字段注释、`OnDelete` 抑制与 `apps.rollingUpdateDaemonSet` 委托
- writable-scopes：新建文件的全部内容

### `templates/api-resources/Apps/_DaemonSetSpec.tpl`

- access：`write`
- operations：update `apps.daemonSetSpec` 整体契约注释中的字段顺序、行为与边界描述；add `$_const` 常量初始化；add `minReadySeconds`、`revisionHistoryLimit` 字段功能块与紧邻字段注释；add `updateStrategy` 字段功能块、紧邻字段注释、形态分派与 `definitions.daemonSetUpdateStrategy` 委托
- writable-scopes：`apps.daemonSetSpec` 的整体契约注释中上述字段相关行、`$_const` 初始化行，以及上述三个字段的功能块

### `templates/base/_get.tpl`

- access：`read`
- operations：consume `base.get`

### `templates/base/_types.tpl`

- access：`read`
- operations：consume `base.int`、`base.map`

### `templates/base/_validate.tpl`

- access：`read`
- operations：consume `base.int.range`

### `templates/base/_convert.tpl`

- access：`read`
- operations：consume `base.string.normalize`、`base.string.enum`、`base.isFromYamlError`

### `templates/base/_field.tpl`

- access：`read`
- operations：consume `base.field`

### `templates/base/_k8s.tpl`

- access：`read`
- operations：consume `base.labels`、`base.rollingUpdate`

### `templates/api-resources/Definitions/_LabelSelector.tpl`

- access：`read`
- operations：consume `definitions.labelSelector`

### `templates/api-resources/Core/_PodTemplateSpec.tpl`

- access：`read`
- operations：consume `core.podTemplateSpec`

## 验证设计

- 最小有效：`apps.daemonSet` 只提供 `selector` 与 `template`，加载本 change 的真实模板，确认输出只含这两个字段且顺序正确。
- 较完整有效：同时提供两个整数字段（含显式 `0`）、`updateStrategy` 的 map 与三段字符串简写、`OnDelete` 抑制、`rollingUpdate` 双零省略与单零保留，确认真实调用链 `apps.daemonSetSpec` → `definitions.daemonSetUpdateStrategy` → `apps.rollingUpdateDaemonSet` 的输出。
- 关键失败：负数与越界整数、非法简写与非法分隔符、非法 `type`、非 map `rollingUpdate`、`maxUnavailable` 超过 `100%`，确认各自失败前缀与中断。
- 依赖边界：四个模板与 `_env.tpl` 均使用本 change 的真实文件，不提供同名 fixture；`definitions.labelSelector` 与 `core.podTemplateSpec` 为仓库真实实现。
- 验证在 `/tmp/sd-kube-chart/` 新建的最小 application Chart 中执行，不能表述为完整发布检查。
