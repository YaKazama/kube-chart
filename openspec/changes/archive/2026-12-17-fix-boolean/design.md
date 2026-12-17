# 统一 boolean 类型检查与显式 false 渲染设计

## 技术目标

- capability：`templates/` 布尔字段类型检查与渲染
- artifact-type：Helm library Chart 命名模板与核心能力契约文档
- target：`templates/base/_types.tpl`（`base.bool`）、`templates/base/_scalar.tpl`（`base.scalar.bool`）、`templates/base/_k8s.tpl`（`base.labels`）、受影响 boolean 字段模板、`openspec/references/core-capabilities.md`

## 设计决策

### Decision: base.bool 大小写不敏感归一化

- requirements：`boolean 字段类型检查与归一化`
- choice：`base.bool` 对原生 bool 返回小写 `true`/`false` 文本；对 string 转小写后仅接受 `true`/`false` 并返回该文本；其他类型或非法字符串以 `[base.bool]` 前缀中断。
- rationale：统一大小写归一化入口，避免各模板重复 `lower`；空白处理由 `base.scalar.bool` 负责，保留最终布尔类型门禁。

### Decision: base.scalar.bool 统一入口与未设置处理

- requirements：`boolean 字段类型检查与归一化`、`未设置值省略`
- choice：`base.scalar.bool` 移除 `insensitive` 参数并仅接受 raw string；解码 kind 为 invalid 时返回空字符串；string 经 `trim` 后为空时返回空字符串；其余交 `base.bool`。
- rationale：统一大小写不敏感并让空白与空串按未设置处理；删除已无意义的参数及分支。

### Decision: 模板调用点收敛

- requirements：`boolean 字段类型检查与归一化`
- choice：所有 `base.scalar.bool` 调用移除 `list [raw, true]` 形式，所有 `base.bool (lower ...)` 调用移除 `lower` 包装，直接传入原始标量文本或字符串。
- rationale：大小写归一化已下沉到 `base.bool`，调用层不得重复归一或保留冗余分支。

### Decision: 显式 false 输出与存在性保留

- requirements：`显式 false 字段渲染`
- choice：`core.podSpec` 布尔聚合仅在归一化结果非空时以文本写入 `$bools`；7 个字段按 `hasKey` 输出，互斥与冲突判断按 `eq ... "true"`；`windowsSecurityContextOptions.hostProcess` 在归一化结果非空时输出。
- rationale：非空文本可区分显式 false 与缺失，互斥判断仍仅在 true 时触发。

### Decision: 未设置省略边界

- requirements：`未设置值省略`
- choice：所有 boolean 字段（含 `apps.deploymentSpec.paused`、`batch.jobSpec` 与 `batch.cronJobSpec` 的布尔字段）仅在 `base.scalar.bool` 归一化结果非空时输出，不保留任何缺失默认值特例。
- rationale：统一 `为空时不渲染、显式 false 渲染`，字段缺失与未设置同样省略。

### Decision: 字符串简写 boolean 归一化

- requirements：`字符串简写 boolean 处理`
- choice：字符串简写捕获的布尔段与模板间传递的原始布尔文本直接交 `base.bool` 或 `base.scalar.bool`，删除 `lower` 包装；捕获缺失保持省略，非法段由共享布尔能力或既有简写格式校验中断。
- rationale：简写与 map 形态共享同一大小写归一化与失败边界；`base.env` 简写正则已大小写不敏感，无需修改。

### Decision: storageClass 空白探测简化

- requirements：`未设置值省略`
- choice：`storage.storageClass.allowVolumeExpansion` 删除本地 `base.scalar` 空白探测，直接以 `base.scalar.bool` 结果是否非空决定输出。
- rationale：空白与空串处理已由 `base.scalar.bool` 收口，避免重复解码与条件分支。

### Decision: 失败消息归属

- requirements：`boolean 字段类型检查与归一化`
- choice：无效布尔字符串由 `base.bool` 抛出，非标量或非法标量文本由 `base.scalar` 抛出，均保留其前缀；调用模板删除本地 `must be a native boolean` 检查。
- rationale：避免重复校验与错误消息分叉，失败来源收敛到共享布尔或标量能力。

### Decision: base.labels 布尔行为兼容

- requirements：`boolean 字段类型检查与归一化`
- choice：`base.labels` 的 `helmLabels` 与 `justNameLabel` 继续经 `base.scalar.bool` 归一化后与 `"true"` 比较；大小写兼容与空白视为未设置由共享能力统一提供。
- rationale：共享入口更新后无需复制解析逻辑，仅同步标签契约与调用注释。

### Decision: 内部能力参数边界

- requirements：`boolean 字段类型检查与归一化`
- choice：模板内部选项参数（如 `base.get` 选项、`allowQuoted`、`strict`、`overwrite`、`allowString` 等）保持 `kindIs "bool"` 原生校验，不解析 `true`/`false` 字符串。
- rationale：适用范围是 values 与上下文字段及字符串简写布尔段；内部参数由调用方固定传原生布尔值。

### Decision: 契约与注释同步

- requirements：`boolean 字段类型检查与归一化`、`显式 false 字段渲染`
- choice：更新 `base.bool`、`base.scalar.bool`、`base.labels` 契约注释与 `core-capabilities.md`，校正 `core.podSpec`、`windowsSecurityContextOptions`、`endpointConditions` 等过时布尔注释。
- rationale：模板注释与核心能力契约属于公开调用边界，必须与统一后的行为一致。

## 依赖契约

### Dependency: `base.bool`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：update
- input：原生 bool，或任意大小写 `true`/`false` 字符串（不含首尾空白，由 `base.scalar.bool` 先 trim）。
- output：小写 `"true"` 或 `"false"`；其他类型或非法字符串以 `[base.bool]` 前缀中断。
- ownership：布尔语义终检、大小写归一化与失败消息由 `base.bool` 负责；调用方只负责字段生效与输出。

### Dependency: `base.scalar.bool`

- availability：existing
- source：`templates/base/_scalar.tpl`
- operation：update
- input：raw YAML 标量文本 string（调用方 trim 后或原始文本）；不再接受 list 参数。
- output：`"true"`、`"false"` 或空字符串；空值、`null`、空字符串与仅空白字符串返回空；非法布尔形态由 `base.bool` 中断。
- ownership：YAML 标量解码与未设置值判定由 `base.scalar.bool` 负责；字段是否输出由调用方负责。

### Dependency: `base.scalar`

- availability：existing
- source：`templates/base/_scalar.tpl`
- operation：consume
- input：标量文本 string。
- output：含 `kind` 与 `value` 的 map；空输入返回 `kind: invalid` 与空 `value`；非法标量中断。
- ownership：单次 YAML 标量解码与类型分类由 `base.scalar` 负责；`base.scalar.bool` 仅消费其 `kind`/`value`。

### Dependency: `base.get`

- availability：existing
- source：`templates/base/_get.tpl`
- operation：consume
- input：`list [上下文, 字段路径, (dict 选项)]`；可选字段使用默认可选模式，布尔字段不再依赖 `allowEmpty=false`。
- output：YAML 字符串；缺失、`null` 或空字符串时为空输出；显式空白字符串保留为 YAML 文本供后续判空。
- ownership：多源取值、别名识别与缺失返回由 `base.get` 负责；布尔归一化与未设置判定由调用方能力负责。

### Dependency: `base.field`

- availability：existing
- source：`templates/base/_field.tpl`
- operation：consume
- input：`list [key, value, "base.bool"]`；value 为归一化后的布尔文本或原生 bool。
- output：单行 `key: true` / `key: false`；渲染结果为空时不输出。
- ownership：字段缩进与空值跳过由 `base.field` 负责；字段生效条件由调用方负责。

### Dependency: `base.labels`

- availability：existing
- source：`templates/base/_k8s.tpl`
- operation：update
- input：上下文 map 的 `helmLabels`、`justNameLabel` 字段。
- output：标签 YAML 映射；两个布尔字段接受 bool 或任意大小写 `true`/`false` 字符串，空值与仅空白视为未设置，归一化为小写后按 `"true"` 判定启用。
- ownership：标签合并与名称回退由 `base.labels` 负责；布尔合法性由 `base.scalar.bool`/`base.bool` 负责。

### Dependency: `base.env`

- availability：existing
- source：`templates/base/_env.tpl`
- operation：consume
- input：空字符串占位。
- output：含 `K8S.VOLUME.*` 等简写正则常量的常量 map。
- ownership：简写格式匹配与布尔段捕获由常量负责；捕获后的布尔值归一化由 `base.bool` 负责。

## 代码边界

### `templates/base/_types.tpl`

- access：write
- operations：`update` `base.bool` 定义体与紧邻中文整体契约注释。
- writable-scopes：`base.bool` 契约注释与 `define "base.bool"` 块。

### `templates/base/_scalar.tpl`

- access：write
- operations：`update` `base.scalar.bool` 定义体与整体契约注释，移除 `insensitive` 参数并处理空白为空输出。
- writable-scopes：`base.scalar.bool` 契约注释与 `define "base.scalar.bool"` 块。

### `templates/base/_k8s.tpl`

- access：write
- operations：`update` `base.labels` 契约注释与块前布尔说明，反映大小写不敏感、空白视为未设置与归一化小写。
- writable-scopes：`base.labels` 契约注释、块前注释以及 `helmLabels`/`justNameLabel` 读取处注释。

### `templates/api-resources/Core/_PodSpec.tpl`

- access：write
- operations：`update` 布尔聚合、互斥判断、7 个布尔字段输出及对应契约与字段注释。
- writable-scopes：`$bools` 聚合块及块前布尔说明注释；三处互斥判断；`automountServiceAccountToken`、`hostIPC`、`hostNetwork`、`hostPID`、`hostUsers`、`setHostnameAsFQDN`、`shareProcessNamespace` 字段块及注释。

### `templates/api-resources/Definitions/_WindowsSecurityContextOptions.tpl`

- access：write
- operations：`update` `hostProcess` 输出条件为归一化结果非空，并同步契约、边界与字段注释。
- writable-scopes：整体契约注释中的 `hostProcess` 条目与边界说明；`hostProcess` 字段块及注释。

### `templates/api-resources/Definitions/_SecurityContext.tpl`

- access：write
- operations：`update` `allowPrivilegeEscalation`、`privileged`、`readOnlyRootFilesystem`、`runAsNonRoot` 改为 `base.scalar.bool` 归一化结果非空才输出，并同步契约、边界与字段注释。
- writable-scopes：整体契约注释中四个布尔字段条目与边界布尔说明；四个布尔字段块及注释。

### `templates/api-resources/Definitions/_PodSecurityContext.tpl`

- access：write
- operations：`update` `runAsNonRoot` 改为 `base.scalar.bool` 归一化结果非空才输出，并同步契约与字段注释。
- writable-scopes：整体契约注释 `runAsNonRoot` 条目；`runAsNonRoot` 字段块及注释。

### `templates/api-resources/Definitions/_Container.tpl`

- access：write
- operations：`update` `stdin`、`stdinOnce`、`tty` 改为 `base.scalar.bool` 归一化结果非空才输出，并同步契约与字段注释。
- writable-scopes：整体契约注释 `stdin`、`stdinOnce`、`tty` 条目；三个字段块及注释。

### `templates/api-resources/Apiregistration/_APIServiceSpec.tpl`

- access：write
- operations：`update` `insecureSkipTLSVerify` 改为 `base.scalar.bool` 归一化结果非空才输出，删除本地 raw 判空与临时文本变量，并同步契约与字段注释。
- writable-scopes：整体契约注释 `insecureSkipTLSVerify` 条目；该字段块及注释。

### `templates/api-resources/Apps/_DeploymentSpec.tpl`

- access：write
- operations：`update` `paused` 改为归一化结果非空才输出、空值省略，删除本地 native boolean 失败分支与缺失默认回退；同步契约与字段注释。
- writable-scopes：整体契约注释 `paused` 条目及边界说明；`paused` 字段块及注释。

### `templates/api-resources/Batch/_JobSpec.tpl`

- access：write
- operations：`update` `manualSelector` 与 `suspend` 改用 `base.scalar.bool` 归一化后非空输出，删除本地 native boolean 分支；同步契约与字段注释。
- writable-scopes：整体契约注释 `manualSelector`、`suspend` 条目与边界中布尔空值说明；两个字段块及注释。

### `templates/api-resources/Batch/_CronJobSpec.tpl`

- access：write
- operations：`update` `suspend` 改用 `base.scalar.bool` 归一化后非空输出，删除本地 native boolean 分支；同步契约与字段注释。
- writable-scopes：整体契约注释 `suspend` 条目与边界中布尔空值说明；`suspend` 字段块及注释。

### `templates/api-resources/Storage/_StorageClass.tpl`

- access：write
- operations：`update` `allowVolumeExpansion` 直接使用 `base.scalar.bool` 结果非空输出，删除本地 `base.scalar` 空白探测；同步契约与字段注释。
- writable-scopes：整体契约注释 `allowVolumeExpansion` 条目；`allowVolumeExpansion` 字段块及注释。

### `templates/api-resources/Definitions/_EndpointConditions.tpl`

- access：write
- operations：`update` 整体契约与边界注释，改为大小写不敏感且空白/空串视为未设置并省略。
- writable-scopes：整体契约注释中 `ready`、`serving`、`terminating` 条目与边界段落的布尔描述。

### `templates/api-resources/Definitions/_VolumeMount.tpl`

- access：write
- operations：`update` `readOnly` 调用移除 `list [raw, true]` 改为 raw string，并同步相关契约与字段注释。
- writable-scopes：整体契约注释中 `readOnly`、字符串简写大小写说明；`readOnly` 归一化调用与字段注释。

### `templates/api-resources/Definitions/_CSIPersistentVolumeSource.tpl`

- access：write
- operations：`update` `readOnly` 调用移除 `insensitive` 列表参数与嵌套 `base.bool`/`lower` 包装，并同步字段注释。
- writable-scopes：`readOnly` 字段块及整体契约注释中的 `readOnly` 条目。

### `templates/api-resources/Definitions/_ISCSIPersistentVolumeSource.tpl`

- access：write
- operations：`update` `chapAuthDiscovery`、`chapAuthSession`、`readOnly` 调用移除 `insensitive` 列表参数与嵌套 `base.bool`/`lower` 包装，并同步字段注释。
- writable-scopes：三个布尔字段块及整体契约注释中的对应条目。

### `templates/api-resources/Definitions/_ISCSIVolumeSource.tpl`

- access：write
- operations：`update` `chapAuthDiscovery`、`chapAuthSession`、`readOnly` 调用移除 `insensitive` 列表参数与嵌套 `base.bool`/`lower` 包装，并同步字段注释。
- writable-scopes：三个布尔字段块及整体契约注释中的对应条目。

### `templates/api-resources/Definitions/_NFSVolumeSource.tpl`

- access：write
- operations：`update` `readOnly` 输出移除嵌套 `base.bool`/`lower` 包装，并同步字段注释。
- writable-scopes：`readOnly` 字段块及整体契约注释中的 `readOnly` 条目。

### `templates/api-resources/Definitions/_PersistentVolumeClaimVolumeSource.tpl`

- access：write
- operations：`update` `readOnly` 输出移除嵌套 `base.bool`/`lower` 包装，并同步字段注释。
- writable-scopes：`readOnly` 字段块及整体契约注释中的 `readOnly` 条目。

### `templates/api-resources/Definitions/_Volume.tpl`

- access：write
- operations：`update` configMap/secret、csi、fc、nfs、persistentVolumeClaim 简写中的 `optional`/`readOnly` 赋值移除 `lower` 包装。
- writable-scopes：configMap/secret 简写的 `optional` 赋值；csi、fc、nfs、persistentVolumeClaim 简写的 `readOnly` 赋值。

### `templates/api-resources/Core/_PersistentVolumeSpec.tpl`

- access：write
- operations：`update` fc 与 nfs 简写中的 `readOnly` 赋值移除 `lower` 包装。
- writable-scopes：fc 简写 `readOnly` 赋值行；nfs 简写 `readOnly` 赋值行。

### `templates/base/_get.tpl`

- access：read
- operations：consume `base.get` 的布尔字段取值、别名识别与缺失返回契约。

### `templates/base/_field.tpl`

- access：read
- operations：consume `base.field` 的 `base.bool` 渲染与空值不输出契约。

### `templates/base/_env.tpl`

- access：read
- operations：consume `K8S.VOLUME_MOUNT`、`K8S.VOLUME.ISCSI` 及 `K8S.VOLUME.*` 简写正则常量；只确认布尔捕获段大小写不敏感，不修改常量。

### `openspec/references/core-capabilities.md`

- access：write
- operations：`update` `## YAML 标量归一化` 中 `base.scalar.bool` 条目并补充 `base.bool` 条目；`## Kubernetes 共用入口` 中 `base.labels` 的布尔字段描述。
- writable-scopes：`base.scalar.bool` 所在条目、新增 `base.bool` 条目，以及 `base.labels` 条目中 `helmLabels`/`justNameLabel` 的布尔描述。

## 验证设计

- `/tmp/sd-kube-chart/fix-boolean-base/` 最小 application Chart 加载真实 `templates/base/*.tpl`：直接验证 `base.bool` 与 `base.scalar.bool` 对原生布尔、大小写变体字符串、带引号字符串、`null`、空字符串、仅空白字符串、非法字符串、数字、数组、map 的输出或中断，以及 `[base.bool]`/`[base.scalar]` 失败前缀。
- `/tmp/sd-kube-chart/fix-boolean-fields/` 最小 Chart 加载真实 `base/*` 与本次变更字段模板及必要 `definitions.*`：较完整有效输入覆盖 `core.podSpec` 7 个布尔字段（含既有 `hostUsers`）显式 `false`/大小写变体与互斥字段同为 `false`、`definitions.windowsSecurityContextOptions.hostProcess: false`、`apps.deploymentSpec.paused` 缺失省略与显式值、`batch.jobSpec`/`batch.cronJobSpec` 的 `manualSelector`/`suspend` 显式值与大小写变体、`storage.storageClass.allowVolumeExpansion: false`、`definitions.endpointConditions` 显式 false 与大小写变体、既有 `core.configMap`/`core.secret`/`core.nodeSpec`/`core.serviceAccount`/`scheduling.priorityClass`/`definitions.securityContext`/`definitions.podSecurityContext`/`definitions.container` 等模板的布尔归一化，并验证 `base.labels` 的 `helmLabels`/`justNameLabel` 大小写与空白行为。
- 同一 `/tmp/sd-kube-chart/fix-boolean-fields/` 执行字符串简写矩阵：`definitions.volumeMount` 的 `readOnly`，`definitions.volume` 的 configMap/secret `optional` 与 csi/fc/nfs/persistentVolumeClaim `readOnly`，`definitions.iscsiVolumeSource` 的 `readOnly` 与 `chapAuthDiscovery`/`chapAuthSession`，`core.persistentVolumeSpec` 的 fc/nfs/iscsi 简写，覆盖显式 `false`、大小写变体、缺失段与非法段；另验证 `definitions.iscsiPersistentVolumeSource` map 形态的布尔字段归一化。
- 同一 `/tmp/sd-kube-chart/fix-boolean-fields/` 执行未设置与缺失矩阵：`null`、`""`、仅空白字符串在所有布尔字段均省略且不中断；`apps.deploymentSpec.paused` 在缺失/`null`/空串/空白时同样省略（不输出 `false`）；缺失的可选布尔字段保持省略。
- 同一 `/tmp/sd-kube-chart/fix-boolean-fields/` 执行关键失败矩阵：`paused`、`manualSelector`、`suspend`、`hostProcess`、`core.podSpec` 布尔聚合、`definitions.configMapEnvSource.optional`、`definitions.volumeMount.readOnly`、`storage.storageClass.allowVolumeExpansion` 与各简写布尔段提供 `"abc"`、`"1"`、数字、数组或 map，断言 `helm template` 失败：字段非法布尔字符串包含 `[base.bool]` 前缀，非标量或非法标量文本包含 `[base.scalar]` 前缀，简写非法段匹配既有简写格式失败信息；核心互斥字段为 `true` 时仍中断并保留既有互斥失败信息。
- 静态检查：在仓库执行 `rg -n 'base\.scalar\.bool" \(list|base\.bool" \(lower' templates` 结果为空，确认无剩余 `insensitive` 列表与 `lower` 包装；上述验证均只证明当前 change 模板在隔离 Chart 中的调用与分支行为，不替代 `/opsx:ck:publish` 的完整 Chart 发布检查。
