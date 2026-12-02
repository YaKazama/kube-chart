# 以 YAML 标量解码替换 SYS.YAML_QUOTED 设计

## 技术目标

- capability：YAML 标量解码与类型化归一化
- artifact-type：Helm 命名模板能力（新增 `templates/base/_scalar.tpl`）
- target：`base.scalar`、`base.scalar.bool`、`base.scalar.int`、`base.scalar.rollingUpdate`、`base.normalize.numbers`

- capability：字段模板迁移
- artifact-type：50 个既有字段模板的调用点更新
- target：全部引用 `SYS.YAML_QUOTED` 的字段模板

- capability：数值序列化
- artifact-type：`base.get`、`base.map`、`base.slice` 输出
- target：`templates/base/_get.tpl`、`templates/base/_types.tpl`

- capability：常量与工程参考清理
- artifact-type：`base.env` 与参考文档
- target：`templates/base/_env.tpl`、`openspec/references/template-snippets.md`、`openspec/references/core-capabilities.md`

## 设计决策

### Decision: 统一标量解码入口

- requirements：`YAML 标量解码`
- choice：新增 `base.scalar`，入参为 `base.get` 原始文本或等价 YAML 标量文本；使用 `fromYaml (printf "v: %s" .)` 解码，输出可由 `fromYaml` 恢复的 map：`kind` 为 `string | bool | int | float64 | invalid`，`value` 为文本表示。string 保留解码后的内容；bool 输出 `true`/`false`；int/int64 输出十进制；float64 在整数值且位于 int64 范围时输出十进制整数，否则输出 `printf "%v"`；`null`/`~`/空输入输出 `kind: invalid` 与空 `value`。
- rationale：`base.get` 对 map/list 输出 YAML 文本，单层正则无法解码转义、单引号双写与块标量；`v:` 包装是仓库既有标量解码模式，能区分原生类型且不改变 `base.get` 的取值语义。

### Decision: 类型化包装与策略参数

- requirements：`类型化标量归一化`
- choice：在 `base.scalar` 上新增三个包装：
  - `base.scalar.bool`：入参 `list [raw, insensitive]`；`insensitive` 为 bool，缺省 false；invalid 输出空，bool 输出原值，string 经 `trim` 后按 `insensitive` 选择 `lower`，再交 `base.bool`；其他 kind 交 `base.bool` 产生失败。
  - `base.scalar.int`：入参 `list [raw, allowQuoted]`；`allowQuoted` 为 bool；invalid 输出空；int/float64 交 `base.int`；string 且允许时交 `base.int (trim value)`，不允许时交 `base.int (trim raw)` 以保留 `base.int` 的失败边界；其他 kind 交 `base.int`。
  - `base.scalar.rollingUpdate`：入参 raw；invalid 输出空；string、int、float64 与其他标量输出解码后的文本并 `trim`；不执行 IntOrString 形态校验，由调用方保留既有正则与失败前缀。
- rationale：类型化包装把解码与既有校验器解耦，调用点只需声明目标类型与带引号策略；不允许带引号时把原始文本交给 `base.int`，保持既有失败消息来源；IntOrString 提前校验会改变 strategy 与滚动模板的失败来源，因此只解码。

### Decision: 字段调用点迁移

- requirements：`字段 YAML 标量处理`
- choice：按目标类型迁移全部 102 处调用：
  - string 字段使用 `base.string.normalize`，保留调用点既有 `trim`、大小写与枚举规则。
  - bool 字段使用 `base.scalar.bool`；原先显式 `lower` 的调用点传 `insensitive=true`。
  - int 字段使用 `base.scalar.int`；默认 `allowQuoted=true`，以下路径传 `false`：`apps.deploymentSpec.progressDeadlineSeconds`、`revisionHistoryLimit`，`core.podSpec.activeDeadlineSeconds`、`terminationGracePeriodSeconds`，`definitions.preferredSchedulingTerm.weight`，`definitions.weightedPodAffinityTerm.normalize` 的 `weight`。`apps.deploymentSpec.replicas` 与 `minReadySeconds` 使用 `true`。
  - IntOrString 字段使用 `base.scalar.rollingUpdate` 取得解码文本，再由各模板既有正则校验并产生自身失败前缀。
  - Quantity、文件模式与端口等混合类型字段使用 `base.scalar` 的 `kind`/`value`，再交既有 `base.quantity`、`base.fileMode`、`base.port` 校验。
  - service reference 等正则捕获使用 `trimAll "\"'"` 折叠引号占位，不按 YAML 标量解码；valueFrom 等直接来自 `base.get` 的简写字符串使用 `base.string.normalize` 后再拆分。
- rationale：保留各字段既有接受范围与失败边界；仅 6 条由既有规格明确要求拒绝带引号整数的路径改变行为，`replicas` 接受带引号整数，其余字段只替换解码机制。

### Decision: 共享 weightField 参数化

- requirements：`字段 YAML 标量处理`
- choice：`base.weightField` 接受 map 或 `list [context, allowQuoted]`；裸 map 默认 `allowQuoted=true` 以保持 `definitions.weightedPodAffinityTerm` 的直接调用行为；`definitions.preferredSchedulingTerm` 与 `definitions.weightedPodAffinityTerm.normalize` 传 `false`。
- rationale：同一能力被两个规格相反的调用方复用；参数化后保留各自规格，不复制取值与范围校验逻辑。

### Decision: 取值侧数值序列化

- requirements：`数值序列化`
- choice：`base.get` 的 basic 分支在 `kindIs "float64"`、值等于 `floor` 且位于 int64 范围时使用 `printf "%.0f"` 输出十进制整数；其他标量继续使用 `toYamlPretty`。
- rationale：Helm 把 `values.yaml` 数值解析为 float64，`toYamlPretty` 对 `1e+06` 输出科学计数法；仅对整数值浮点改为十进制，不改变非整数浮点、字符串与布尔序列化。

### Decision: 渲染侧数值归一化

- requirements：`数值序列化`
- choice：新增 `base.normalize.numbers`，入参为 `dict "v" <value>`；单次遍历构建新的 map/slice 副本，把整数值且位于 int64 范围的 float64 替换为 int64；不修改调用方输入。`base.map` 与 `base.slice` 在 `toYamlPretty` 前通过该能力归一化，不再使用 `mustDeepCopy`。
- rationale：父级 `fromYaml` 会把子模板输出的整数解析为 float64，再次渲染时产生科学计数法；构建副本同时满足状态隔离，单次遍历替代 deep copy 加二次遍历。

### Decision: CSI nodePublishSecretRef 取值与类型分派

- requirements：`字段 YAML 标量处理`
- choice：`definitions.csiVolumeSource` 的 `nodePublishSecretRef` 使用 `base.get` 取值；先用 `fromYaml` 判断 map，解析失败后用 `fromYamlArray` 排除 list，再用 `base.scalar` 要求 string；list、数字、布尔与其他类型使用 `[definitions.csiVolumeSource]` 前缀中断。
- rationale：直接 `get` 只读当前 map 键，丢失 Alias 与 `.Values` 等数据源；`base.get` 恢复统一取值语义，类型分派保留 string/map 两种形态与既有失败边界。

### Decision: 常量与参考清理

- requirements：`字段 YAML 标量处理`
- choice：从 `base.env` 删除 `SYS.YAML_QUOTED` 及对应注释；更新 `template-snippets.md` 的正则实现规则与多类型字段示例，改为引用标量解码能力；在 `core-capabilities.md` 记录新增能力与 `base.get` 的数值序列化边界。
- rationale：移除后不得留下失效常量或继续传播旧模式；工程参考必须与当前能力一致。

### Decision: 验证矩阵

- requirements：`YAML 标量解码`、`类型化标量归一化`、`字段 YAML 标量处理`、`数值序列化`
- choice：在 `/tmp/sd-kube-chart/` 最小 application Chart 中加载真实 Chart，按能力类别与字段类别建立渲染矩阵；对合法输入与失败输入分别断言；静态检查仓库不再引用 `SYS.YAML_QUOTED`，并执行 `helm lint`。
- rationale：本次改动覆盖 50 个字段模板与三个共享能力，仅按文件抽样不足以证明字段边界；按类别覆盖可以同时约束共享能力与字段调用点。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`update`
- input：`list [上下文, 点分路径, 强制类型, 合并模式, 必填校验, 别名, 调试]`
- output：YAML 字符串；basic 分支的整数值 float64 改为十进制整数文本，其余行为不变
- ownership：负责取值、合并与标量序列化；不负责目标类型校验

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`update`
- input：空 string
- output：常量 YAML map；本 change 删除 `SYS.YAML_QUOTED`
- ownership：只声明静态常量；解码与字段策略由调用方负责

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`update`
- input：map
- output：经 `base.normalize.numbers` 归一化后的 YAML 字符串；非 map 中断；不修改调用方输入
- ownership：负责结构类型门禁与渲染；数值归一化委托新增能力

### Dependency: `base.slice`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`update`
- input：slice
- output：经 `base.normalize.numbers` 归一化后的 YAML 字符串；非 slice 中断；不修改调用方输入
- ownership：负责结构类型门禁与渲染；数值归一化委托新增能力

### Dependency: `base.weightField`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`update`
- input：context map，或 `list [context, allowQuoted bool]`
- output：1-100 的整数值；缺失、非整数或越界时中断
- ownership：负责必填取值与范围校验；带引号策略由参数决定

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`base.get` 返回的 YAML 标量文本
- output：解码后的 string；非 string 标量中断，空与 `null` 返回空字符串
- ownership：负责字符串标量解码；调用方负责 `trim`、枚举与字段生效判断

### Dependency: `base.int`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：int、int64、无小数 float64 或整数字符串
- output：十进制整数字符串；非法输入中断
- ownership：负责整数形态与 int64 范围；字段范围由调用方或 `base.int.range` 负责

### Dependency: `base.int.range`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：`list [num, min]` 或 `list [num, min, max]`
- output：范围内的数值；越界中断
- ownership：只做闭区间校验

### Dependency: `base.bool`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：bool 或字符串 `true`/`false`
- output：`true`/`false`；其他输入中断
- ownership：只做布尔形态校验

### Dependency: `base.rollingUpdate`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：int、int64、无小数 float64 或百分比/整数字符串
- output：整数或百分比文本；非法输入中断
- ownership：只做 IntOrString 形态校验

### Dependency: `base.quantity`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：string、int 或 float64 形式的 Quantity
- output：原值；非法输入中断
- ownership：只做 Quantity 格式校验

### Dependency: `base.port`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：整数、无小数 float64 或整数字符串
- output：1-65535 的整数；非法输入中断
- ownership：只做端口形态与范围校验

### Dependency: `base.fileMode`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：整数、无小数 float64 或八进制/十进制模式字符串
- output：十进制 int；非法输入中断
- ownership：只做文件模式解析与 0-511 范围校验

### Dependency: `base.string.enum`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`list [string, 允许值列表]`
- output：允许值列表中的官方拼写；未命中中断
- ownership：只做大小写不敏感枚举归一化

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list [key, value, renderer, allows]`
- output：带缩进的单字段 YAML；空值不输出
- ownership：只负责字段序列化

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：任意 `fromYaml` 返回值
- output：错误 map 返回 `"true"`，否则 `"false"`
- ownership：只识别 Helm YAML 错误形态

### Dependency: `base.isFromYamlArrayError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：任意 `fromYamlArray` 返回值
- output：错误 slice 返回 `"true"`，否则 `"false"`
- ownership：只识别 Helm YAML array 错误形态

## 代码边界

### `templates/base/_scalar.tpl`

- access：`write`
- operations：`add` `base.scalar`、`base.scalar.bool`、`base.scalar.int`、`base.scalar.rollingUpdate`、`base.normalize.numbers` 及文件级契约注释
- writable-scopes：新增文件的全部定义与注释

### `templates/base/_get.tpl`

- access：`write`
- operations：`update` `base.get` basic 分支的整数值 float64 序列化与对应注释
- writable-scopes：`base.get` Step 9 basic 分支及文件级契约注释

### `templates/base/_types.tpl`

- access：`write`
- operations：`update` `base.map` 与 `base.slice` 在序列化前调用 `base.normalize.numbers`，不再使用 `mustDeepCopy`，并同步注释
- writable-scopes：`base.map`、`base.slice` 定义体及对应注释

### `templates/base/_env.tpl`

- access：`write`
- operations：`remove` `SYS.YAML_QUOTED` 常量与相关注释
- writable-scopes：`SYS` 常量块及文件级契约注释

### `templates/base/_k8s.tpl`

- access：`write`
- operations：`update` `base.weightField` 的 `allowQuoted` 参数与 `base.labels` 的布尔字段调用，并同步注释
- writable-scopes：`base.weightField`、`base.labels` 定义体及对应注释

### `templates/api-resources/Apiregistration/_APIServiceSpec.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Apps/_DaemonSetSpec.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Apps/_DeploymentSpec.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Apps/_DeploymentStrategy.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Apps/_ReplicaSetSpec.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Apps/_RollingUpdateDaemonSet.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Apps/_RollingUpdateDeployment.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Apps/_StatefulSetSpec.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Batch/_CronJobSpec.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Batch/_JobSpec.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Core/_PodSpec.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_ClusterTrustBundleProjection.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_ConfigMapEnvSource.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_ConfigMapKeySelector.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_ConfigMapProjection.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_ConfigMapVolumeSource.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_Container.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_ContainerPort.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_CSIVolumeSource.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力；`nodePublishSecretRef` 改用 `base.get` 并完成 map/string/其他类型分派；同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块、`nodePublishSecretRef` 块与对应注释

### `templates/api-resources/Definitions/_DaemonSetUpdateStrategy.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_DownwardAPIVolumeFile.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_DownwardAPIVolumeSource.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_EmptyDirVolumeSource.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_EnvVar.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_FCVolumeSource.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_FileKeySelector.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_ISCSIVolumeSource.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_KeyToPath.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_NFSVolumeSource.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_PersistentVolumeClaimVolumeSource.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_PodCertificateProjection.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_PodSecurityContext.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_ProjectedVolumeSource.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_ResourceFieldSelector.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_RollingUpdateStatefulSetStrategy.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_SecretEnvSource.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_SecretKeySelector.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_SecretProjection.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_SecretVolumeSource.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_SecurityContext.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_ServiceAccountTokenProjection.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_StatefulSetOrdinals.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_Toleration.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_TopologySpreadConstraint.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_Volume.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_VolumeMount.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_WeightedPodAffinityTerm.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_WindowsSecurityContextOptions.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Old/_ServiceReference.tpl`

- access：`write`
- operations：`update` 将文件中引用 `SYS.YAML_QUOTED` 的调用迁移为 design 指定的标量解码能力，并同步字段注释
- writable-scopes：引用 `SYS.YAML_QUOTED` 的字段块与对应注释

### `templates/api-resources/Definitions/_PreferredSchedulingTerm.tpl`

- access：`write`
- operations：`update` `weight` 的 `base.weightField` 调用传入 `allowQuoted=false`，并同步字段注释
- writable-scopes：`weight` 字段块与对应注释

### `openspec/references/template-snippets.md`

- access：`write`
- operations：`update` 正则实现规则与多类型字段示例，移除 `SYS.YAML_QUOTED` 用法
- writable-scopes：「正则实现」与「多类型字段规整」章节

### `openspec/references/core-capabilities.md`

- access：`write`
- operations：`add` 新增标量解码与数值归一化能力说明；`update` `base.get` 数值序列化边界
- writable-scopes：`base.get` 与新增 `base.scalar*` 能力章节

## 验证设计

- 标量解码：覆盖引号、双引号转义、单引号双写、块标量、原生数值、布尔、null、map 与 list 失败；使用真实 `_scalar.tpl`。
- 类型化归一化：覆盖 bool 大小写策略、int 带引号接受/拒绝、IntOrString 整数与百分比，以及非法 IntOrString 由消费模板产生失败；使用真实 `_scalar.tpl`、`_types.tpl` 与 `_k8s.tpl`。
- 字段迁移：按 bool、int、IntOrString、string、Quantity/端口/文件模式、字符串简写六类分别渲染代表性字段；验证字符串字段对非字符串标量中断；使用真实 Chart 与最小 application Chart。
- CSI 取值：覆盖 `nodePublishSecretRef` 的直接键、同名 Alias、`.Values`、string、map、list、数字与布尔分支；使用真实 `_CSIVolumeSource.tpl`。
- 拒绝路径：逐项验证 6 条拒绝带引号整数的路径中断；`replicas` 与 `minReadySeconds` 保持接受，其余整数字段保持既有接受范围。
- 数值序列化：验证 `base.get` 对标量 `1000000`/`2147483647` 输出十进制；验证父级 `fromYaml` 往返后嵌套数值仍以十进制渲染。
- 全量静态检查：仓库不再引用 `SYS.YAML_QUOTED`；`base.env` 不再定义该常量；受影响文件注释与字段说明同步。
- 轻量检查：`helm lint` 与文件末尾换行；不声明完整发布检查。
