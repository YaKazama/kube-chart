# 收束 ConfigMap/Secret items 与 Probe/Lifecycle 动作解析设计

## 技术目标

- capability：`definitions.configMapVolumeSource`、`definitions.secretVolumeSource`、`definitions.probe`、`definitions.lifecycleHandler`
- artifact-type：Helm library Chart 命名模板
- target：`templates/api-resources/Definitions/_KeyToPath.tpl`、`_ConfigMapVolumeSource.tpl`、`_SecretVolumeSource.tpl`、`_HTTPGetAction.tpl`、`_TCPSocketAction.tpl`、`_Probe.tpl`、`_LifecycleHandler.tpl`

## 设计决策

### Decision: items 元素归一化下沉 KeyToPath

- requirements：`NO SPEC DELTA`（受影响能力 `definitions.configMapVolumeSource`、`definitions.secretVolumeSource`）
- choice：在 `templates/api-resources/Definitions/_KeyToPath.tpl` 新增 `definitions.keyToPath.item`，入参 `list [element, owner]`；string 元素按 `K8S.VOLUME.KEY_TO_PATH_ITEM` 解析 `<key> <path> [mode]`，map 元素原样使用，其他类型以 owner 前缀中断；委托 `definitions.keyToPath`，排除 YAML 解析错误后返回 YAML map 文本；空结果返回空字符串。helper 不输出字段、不去重。
- rationale：两个 VolumeSource 的 string 归一化、`definitions.keyToPath` 委托与错误保护逐行同构；空元素跳过、ConfigMap 空子输出中断与 Secret 去重是两者的差异，留在父模板。

### Decision: ConfigMap/Secret 保留差异并渲染

- requirements：`NO SPEC DELTA`（受影响能力 `definitions.configMapVolumeSource`、`definitions.secretVolumeSource`）
- choice：两个 VolumeSource 保留空白 string 元素的 `continue`；逐项调用 `definitions.keyToPath.item`，以 `fromYaml` 恢复并用 `base.isFromYamlError` 保护，ConfigMap 对空结果继续中断，Secret 对空结果跳过并继续执行 `mustUniq`；收集结果仍由父模板以 `base.field` + `base.slice` 输出 `items`。
- rationale：helper 只返回元素数据，父模板负责字段生效与渲染；Secret 去重和 ConfigMap 空输出中断的现有差异不变。

### Decision: httpGet 字符串解析下沉 HTTPGetAction

- requirements：`NO SPEC DELTA`（受影响能力 `definitions.probe`、`definitions.lifecycleHandler`）
- choice：在 `templates/api-resources/Definitions/_HTTPGetAction.tpl` 新增 `definitions.httpGetAction.fromString`，入参 `list [value, owner]`；非 string 中断，trim 后按 `K8S.LIFECYCLE_HANDLER.HTTP_GET` 匹配并提取 scheme、host、port、path、headers，返回含 `host`、`path`、`port`、`scheme` 与可选 `httpHeaders` 列表的 YAML map；不输出字段。
- rationale：Probe 与 LifecycleHandler 的 httpGet 字符串解析完全相同；headers 仍作为单个原始字符串放入 `httpHeaders`，由 `definitions.httpGetAction` 拆分。

### Decision: tcpSocket 字符串解析下沉 TCPSocketAction

- requirements：`NO SPEC DELTA`（受影响能力 `definitions.probe`、`definitions.lifecycleHandler`）
- choice：在 `templates/api-resources/Definitions/_TCPSocketAction.tpl` 新增 `definitions.tcpSocketAction.fromString`，入参 `list [value, owner]`；非 string 中断，trim 后按 `K8S.LIFECYCLE_HANDLER.TCP_SOCKET` 匹配并提取 host、port，返回含 `host`、`port` 的 YAML map；不输出字段。
- rationale：Probe 与 LifecycleHandler 的 tcpSocket 字符串解析完全相同；返回 map 由父模板交给 `definitions.tcpSocketAction` 渲染。

### Decision: Probe/Lifecycle 保留动作选择并委托

- requirements：`NO SPEC DELTA`（受影响能力 `definitions.probe`、`definitions.lifecycleHandler`）
- choice：`definitions.probe` 保留 exec/grpc/httpGet/tcpSocket 四选一规则，`definitions.lifecycleHandler` 保留 exec/httpGet/sleep/tcpSocket 恰好一个规则；httpGet/tcpSocket 的 string 分支改为调用 `fromString` helper，`fromYaml` 恢复并用 `base.isFromYamlError` 保护，随后继续按动作名委托原动作模板。`_LifecycleHandler.tpl` 删除不再使用的顶层 `$const`。
- rationale：动作集合、互斥、空值/类型失败和字段顺序由父模板持有；共享 helper 只处理字符串到上下文的转换，避免把父模板的语义搬入 Definitions 动作模板。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list [上下文, 点分路径]` 及既有位置参数。
- output：可 `fromYaml` 解析的 YAML 字符串。
- ownership：父模板继续负责 items 与既有字段的取值、空值判断和类型门禁；本 change 不修改 `base.get`。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list [字段名, 已归一化值, "base.slice" | "base.map"]`。
- output：字段片段；值未生效或渲染为空时不输出。
- ownership：`items` 与动作字段由父模板调用 `base.field` 渲染；新增 helper 只返回数据，不调用 `base.field`。

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` 返回值。
- output：布尔字符串。
- ownership：新增 helper 与父模板只消费其判定结果，不解析错误内容。

### Dependency: `base.isFromYamlArrayError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYamlArray` 返回值。
- output：布尔字符串。
- ownership：两个 VolumeSource 继续用其校验 `items` 的 array 输入；本 change 不修改该能力。

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`consume`
- input：空字符串 `""`，经 `fromYaml` 恢复常量 map。
- output：常量 map；本 change 读取 `K8S.VOLUME.KEY_TO_PATH_ITEM`、`K8S.LIFECYCLE_HANDLER.HTTP_GET`、`K8S.LIFECYCLE_HANDLER.TCP_SOCKET`。
- ownership：`base.env` 维护常量结构与正则；本 change 不修改表达式。

### Dependency: `definitions.keyToPath`

- availability：`existing`
- source：`templates/api-resources/Definitions/_KeyToPath.tpl`
- operation：`consume`
- input：包含 `key`、可选 `mode`、`path` 的 map。
- output：KeyToPath 字段片段；必填缺失、类型非法或路径非法时中断。
- ownership：`definitions.keyToPath.item` 只负责元素形态归一化与委托；字段渲染与校验由 `definitions.keyToPath` 负责。

### Dependency: `definitions.httpGetAction`

- availability：`existing`
- source：`templates/api-resources/Definitions/_HTTPGetAction.tpl`
- operation：`consume`
- input：包含 `host`、`httpHeaders`、`path`、`port`、`scheme` 的上下文 map。
- output：HTTPGetAction 字段片段；必填缺失、类型非法或枚举非法时中断。
- ownership：`definitions.httpGetAction.fromString` 只返回上下文数据；`definitions.probe` 与 `definitions.lifecycleHandler` 继续按动作名委托主模板。

### Dependency: `definitions.tcpSocketAction`

- availability：`existing`
- source：`templates/api-resources/Definitions/_TCPSocketAction.tpl`
- operation：`consume`
- input：包含 `host`、`port` 的上下文 map。
- output：TCPSocketAction 字段片段；必填缺失、类型非法或端口非法时中断。
- ownership：`definitions.tcpSocketAction.fromString` 只返回上下文数据；父模板继续按动作名委托主模板。

### Dependency: `definitions.execAction`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ExecAction.tpl`
- operation：`consume`
- input：ExecAction 的已归一化上下文 map（`command`）。
- output：ExecAction 字段片段；内部字段非法时中断。
- ownership：本 change 不改写该模板；Probe/Lifecycle 的 exec 分支保持原样。

### Dependency: `definitions.grpcAction`

- availability：`existing`
- source：`templates/api-resources/Definitions/_GRPCAction.tpl`
- operation：`consume`
- input：GRPCAction 的已归一化上下文 map（`service`、`port`）。
- output：GRPCAction 字段片段；内部字段非法时中断。
- ownership：本 change 不改写该模板；Probe 的 grpc 分支保持原样。

### Dependency: `definitions.sleepAction`

- availability：`existing`
- source：`templates/api-resources/Definitions/_SleepAction.tpl`
- operation：`consume`
- input：SleepAction 的已归一化上下文 map（`seconds`）。
- output：SleepAction 字段片段；内部字段非法时中断。
- ownership：本 change 不改写该模板；LifecycleHandler 的 sleep 分支保持原样。

## 代码边界

### `templates/api-resources/Definitions/_KeyToPath.tpl`

- access：`write`
- operations：`add definitions.keyToPath.item`
- writable-scopes：`definitions.keyToPath.item`

### `templates/api-resources/Definitions/_ConfigMapVolumeSource.tpl`

- access：`write`
- operations：`update definitions.configMapVolumeSource` 的 items 处理
- writable-scopes：`definitions.configMapVolumeSource` 中 items 字段的解析与渲染段

### `templates/api-resources/Definitions/_SecretVolumeSource.tpl`

- access：`write`
- operations：`update definitions.secretVolumeSource` 的 items 处理
- writable-scopes：`definitions.secretVolumeSource` 中 items 字段的解析与渲染段

### `templates/api-resources/Definitions/_HTTPGetAction.tpl`

- access：`write`
- operations：`add definitions.httpGetAction.fromString`
- writable-scopes：`definitions.httpGetAction.fromString`

### `templates/api-resources/Definitions/_TCPSocketAction.tpl`

- access：`write`
- operations：`add definitions.tcpSocketAction.fromString`
- writable-scopes：`definitions.tcpSocketAction.fromString`

### `templates/api-resources/Definitions/_Probe.tpl`

- access：`write`
- operations：`update definitions.probe` 的 httpGet/tcpSocket 字符串分支
- writable-scopes：`definitions.probe` 中 httpGet 与 tcpSocket 的 string 解析段

### `templates/api-resources/Definitions/_LifecycleHandler.tpl`

- access：`write`
- operations：`update definitions.lifecycleHandler` 的 httpGet/tcpSocket 字符串分支；删除顶层 `$const`
- writable-scopes：`definitions.lifecycleHandler` 中 httpGet/tcpSocket 的 string 解析段与顶层 `$const` 声明

### `templates/api-resources/Definitions/_Volume.tpl`

- access：`read`
- operations：`consume definitions.configMapVolumeSource / definitions.secretVolumeSource call sites`

### `templates/api-resources/Definitions/_Lifecycle.tpl`

- access：`read`
- operations：`consume definitions.lifecycleHandler call sites`

### `templates/api-resources/Definitions/_Container.tpl`

- access：`read`
- operations：`consume definitions.probe call sites`

### `templates/api-resources/Definitions/_ExecAction.tpl`

- access：`read`
- operations：`consume definitions.execAction contract`

### `templates/api-resources/Definitions/_GRPCAction.tpl`

- access：`read`
- operations：`consume definitions.grpcAction contract`

### `templates/api-resources/Definitions/_SleepAction.tpl`

- access：`read`
- operations：`consume definitions.sleepAction contract`

### `templates/api-resources/Core/_PodSpec.tpl`

- access：`read`
- operations：`consume core.podSpec verification call site`

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume base.get contract`

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume base.field contract`

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume YAML error helper contracts`

### `templates/base/_env.tpl`

- access：`read`
- operations：`consume K8S.VOLUME.KEY_TO_PATH_ITEM and K8S.LIFECYCLE_HANDLER contracts`

## 验证设计

- `items` 最小/完整有效：ConfigMapVolumeSource 与 SecretVolumeSource 的 string、map 与混合 items，覆盖 `<key> <path> [mode]`、空白元素跳过、Secret 完全重复项去重；断言输出与收束前一致。
- `items` 关键失败：非法 string 格式、非 string/map 元素、ConfigMap 子模板空输出中断；断言 owner 前缀与字段路径不变。
- httpGet/tcpSocket 最小/完整有效：Probe 与 LifecycleHandler 分别使用原生 map 与字符串简写，覆盖 scheme/host/port/path/headers 捕获、tcpSocket host/port；断言输出与收束前一致。
- httpGet/tcpSocket 关键失败：非 string、格式不匹配与动作多选/缺失规则；断言 owner 前缀与失败触发条件不变。
- 真实依赖与 fixture：`base.*` 与 `definitions.*` 使用仓库真实实现；临时 Chart 只提供 `core.podSpec` 所需的最小 `containers` 与 `volumes` 输入，不提供被修改模板的同名替身。
- 静态检查：新增 helper 不调用 `base.field`，不出现重复的 string 解析；include 图无回环；九类动作/items 输出仅由父模板渲染。
