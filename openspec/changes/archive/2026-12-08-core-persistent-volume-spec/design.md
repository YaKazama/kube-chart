# core.persistentVolumeSpec 设计

## 技术目标

- capability：`core.persistentVolumeSpec`
- artifact-type：Helm 命名模板（Kubernetes 原生 API 资源层）
- target：`templates/api-resources/Core/_PersistentVolumeSpec.tpl` 中的 `core.persistentVolumeSpec`

- capability：`definitions.csiPersistentVolumeSource`
- artifact-type：Helm 命名模板（api-resources 共享结构层）
- target：`templates/api-resources/Definitions/_CSIPersistentVolumeSource.tpl` 中的 `definitions.csiPersistentVolumeSource`

- capability：`definitions.iscsiPersistentVolumeSource`
- artifact-type：Helm 命名模板（api-resources 共享结构层）
- target：`templates/api-resources/Definitions/_ISCSIPersistentVolumeSource.tpl` 中的 `definitions.iscsiPersistentVolumeSource`

- capability：`definitions.secretReference`
- artifact-type：Helm 命名模板（api-resources 共享结构层）
- target：`templates/api-resources/Definitions/_SecretReference.tpl` 中的 `definitions.secretReference`

- capability：`definitions.volumeNodeAffinity`
- artifact-type：Helm 命名模板（api-resources 共享结构层）
- target：`templates/api-resources/Definitions/_VolumeNodeAffinity.tpl` 中的 `definitions.volumeNodeAffinity`

- capability：`definitions.localVolumeSource`
- artifact-type：Helm 命名模板（api-resources 共享结构层）
- target：`templates/api-resources/Definitions/_LocalVolumeSource.tpl` 中的 `definitions.localVolumeSource`

## 设计决策

### Decision: 模板标识、上下文与按官方字段顺序渲染

- requirements：`命名模板标识与调用上下文`、`字段顺序与渲染范围`
- choice：新增 `templates/api-resources/Core/_PersistentVolumeSpec.tpl`，定义 `core.persistentVolumeSpec`；直接以 `.` 为上下文，在顶层读取字段，按 `accessModes`、`capacity`、`claimRef`、`csi`、`fc`、`hostPath`、`iscsi`、`local`、`mountOptions`、`nfs`、`nodeAffinity`、`persistentVolumeReclaimPolicy`、`storageClassName`、`volumeAttributesClassName`、`volumeMode` 顺序输出；不读取其他键，也不为其增加拒绝分支。
- rationale：`core.persistentVolume` 既有的 `include "core.persistentVolumeSpec" .` 调用契约固定了同一 `.` 上下文与 `spec` 落点；本地 v1.36 API 镜像的 `PersistentVolumeSpec` 字段顺序为上述顺序；未读取的键不会进入输出。

### Decision: capacity 必填与 storage 单键

- requirements：`capacity 渲染`
- choice：`base.get` 必填模式取 `capacity`，`fromYaml` 恢复并排除解析错误；缺失、为空或缺少 `storage` 时 `fail`；遍历键时对非 `storage` 键以 `[core.persistentVolumeSpec] capacity.<键>` 中断；`storage` 值经 `toString` 交 `base.quantity` 的 `storage` 类别归一化，结果以 `base.map` 输出 `capacity`。
- rationale：`PersistentVolumeSpec.capacity` 为必填 ResourceList，且 draft 将支持范围锁定为 `storage`；`definitions.volumeResourceRequirements` 已确立 `toString` + `base.quantity` 存储类别归一化模式。

### Decision: accessModes 必填、逐项归一化并保序

- requirements：`accessModes 渲染`
- choice：`base.get` 必填模式取值后 `fromYamlArray`，以 `base.isFromYamlArrayError` 排除解析错误；结果为空时 `fail`；逐项要求 `kindIs "string"`，以 `base.string.enum` 按 `ReadWriteOnce`、`ReadOnlyMany`、`ReadWriteMany`、`ReadWriteOncePod` 归一化，按输入顺序累积，最后以 `base.slice` 输出。
- rationale：draft 要求沿用 `core.persistentVolumeClaimSpec` 的归一化；该模板已确立相同的逐项 `kindIs` 门禁与 `base.string.enum` 模式，PV 侧仅把可选改为必填非空。

### Decision: csi 卷源仅接受 map

- requirements：`csi 卷源渲染`
- choice：`csi` 经 `base.get` 取值并 `trim`；为空时跳过；`fromYaml` 解析失败时用 `fromYamlArray` 排除数组，再由 `base.scalar` 解码标量；标量为 string 时以 `[core.persistentVolumeSpec] csi: string input is not supported, use native map format` 中断；map 直接交 `definitions.csiPersistentVolumeSource`，结果非空时以 `base.map` 输出 `csi`。
- rationale：draft 明确 csi 只支持原生 map；新模板对应 `CSIPersistentVolumeSource`，避免复用 Pod `CSIVolumeSource` 的字段范围。

### Decision: definitions.csiPersistentVolumeSource 渲染

- requirements：`csi 卷源渲染`
- choice：新增 `templates/api-resources/Definitions/_CSIPersistentVolumeSource.tpl`，按 `controllerExpandSecretRef`、`controllerPublishSecretRef`、`driver`、`fsType`、`nodeExpandSecretRef`、`nodePublishSecretRef`、`nodeStageSecretRef`、`readOnly`、`volumeAttributes`、`volumeHandle` 顺序渲染；`driver`、`volumeHandle` 必填；5 个 `*SecretRef` 可选并委托 `definitions.secretReference`；`fsType` 经 `base.string.enum` 归一化为 `ext4`、`xfs`、`ntfs`；`readOnly` 交 `base.scalar.bool` + `base.bool`，显式 `false` 输出；`volumeAttributes` 为非空 map 时逐值要求 string 并以 `base.map` 输出。
- rationale：字段与本地 v1.36 API 镜像一致；`definitions.csiVolumeSource` 已确立 secretRef 的 map 处理与布尔/枚举模式，但 PV 类型需要 5 个 `SecretReference` 与必填 `volumeHandle`，因此新增而非复用。

### Decision: fc / hostPath / iscsi / nfs / local 的 string 归一化

- requirements：`fc / hostPath / iscsi / nfs / local 卷源渲染与字符串简写`
- choice：在同文件新增辅助模板 `core.persistentVolumeSpec.source`；入参 `dict "raw" <base.get 文本> "source" <卷源名>`。`raw` 为空时返回空内容；`fromYaml` 成功时直接使用 map；解析失败时用 `fromYamlArray` 排除数组，再由 `base.scalar` 解码标量并按卷源解析为字段 map：
  - `fc`：`K8S.VOLUME.FC` 捕获 lun、fsType、readOnly、targetWWNs、wwids；targetWWNs/wwids 按逗号拆分去空；lun 仅在 targetWWNs 存在时写入；交 `definitions.fcVolumeSource`。
  - `hostPath`：`K8S.VOLUME.HOST_PATH` 捕获 path、type；type 大小写不敏感归一化为官方枚举；交 `definitions.hostPathVolumeSource`。
  - `iscsi`：`K8S.VOLUME.ISCSI` 捕获 iqn、lun、targetPortal、fsType、readOnly、iscsiInterface、initiatorName、chap 与 portals、secretRef；`secretRef` 仅写入 name；交 `definitions.iscsiPersistentVolumeSource`。
  - `nfs`：`K8S.VOLUME.NFS` 捕获 server、path、readOnly；server 经 `base.net` 的 `dns` 模式归一化；交 `definitions.nfsVolumeSource`。
  - `local`：`K8S.VOLUME.LOCAL` 捕获绝对路径与可选 fsType；省略 fsType 时不写入；交 `definitions.localVolumeSource`。
- rationale：draft 指定 string 由父模板解析、Definitions 只渲染 map；解析语法参考 `definitions.volume` 的对应卷源，但直接产出 PV 字段 map，不再合成 `name` 或调用 `definitions.volume`。

### Decision: definitions.iscsiPersistentVolumeSource 渲染

- requirements：`fc / hostPath / iscsi / nfs / local 卷源渲染与字符串简写`
- choice：新增 `templates/api-resources/Definitions/_ISCSIPersistentVolumeSource.tpl`，只接受 map，按 `chapAuthDiscovery`、`chapAuthSession`、`fsType`、`initiatorName`、`iqn`、`iscsiInterface`、`lun`、`portals`、`readOnly`、`secretRef`、`targetPortal` 顺序渲染；`iqn`、`lun`、`targetPortal` 必填；`secretRef` 委托 `definitions.secretReference`；`portals` 经 `base.slice.cleanup` 拆分、`base.net.hostPort` 补全 `:3260`，非法元素丢弃；`targetPortal` 必须匹配 `ISCSI_PORTAL` 并由 `base.net.hostPort` 补全 `:3260`；`fsType` 经 `base.string.enum` 归一化；布尔字段交 `base.scalar.bool` + `base.bool`。
- rationale：字段与本地 v1.36 API 镜像一致；参考 `definitions.iscsiVolumeSource` 的门禁与归一化模式，但 `secretRef` 使用 `SecretReference`（name/namespace）而非 `LocalObjectReference`。

### Decision: definitions.secretReference 渲染

- requirements：`csi 卷源渲染`、`fc / hostPath / iscsi / nfs / local 卷源渲染与字符串简写`
- choice：新增 `templates/api-resources/Definitions/_SecretReference.tpl`，只接受 map；`name` 必填 string、`namespace` 可选 string；按 `name`、`namespace` 顺序以带引号标量输出；其他字段静默忽略。
- rationale：`SecretReference` 的 API 字段为 `name`、`namespace`；draft 明确 name 必填、namespace 可选。

### Decision: 卷源与 mountOptions 的前置取值

- requirements：`mountOptions 渲染与生效条件`
- choice：在输出前用 `base.get` 读取并 `trim` `csi`、`iscsi`、`nfs` 与 `volumeMode`；`csi`、`iscsi`、`nfs` 任一非空即视为生效。`mountOptions` 以 `fromYamlArray` 恢复并逐项要求 string、`trim` 后仅保留非空项，无论是否生效都完成类型与元素校验；仅当生效且结果非空时以 `base.slice` 输出。
- rationale：输出顺序要求 `mountOptions` 位于 `nfs` 之前，而生效条件依赖 `nfs`；前置读取这四个跨字段依赖是必要状态，不改变逐字段处理闭环。

### Decision: local 与 volumeMode 默认值

- requirements：`local 与 volumeMode 的关联`
- choice：`volumeMode` 经 `base.string.enum` 归一化为 `Filesystem` 或 `Block`；缺省时按 API 默认值 `Filesystem` 处理；仅当有效值为 `Filesystem` 时调用 `core.persistentVolumeSpec.source` 渲染 `local`。
- rationale：本地 v1.36 API 镜像明确 `volumeMode` 未设置时隐含 `Filesystem`；`local` 在 `Block` 下不符合 API 语义，故不输出。

### Decision: definitions.volumeNodeAffinity 渲染

- requirements：`claimRef 与 nodeAffinity 渲染`
- choice：新增 `templates/api-resources/Definitions/_VolumeNodeAffinity.tpl`，只接受 map 并只读取 `required`；`required` 先按 `fromYaml` 恢复为 NodeSelector map；解析失败时用 `fromYamlArray` 排除数组，非空 array 组装为 `nodeSelectorTerms`，空 array 中断；仍失败时由 `base.scalar` 解码标量，string 组装为单个 NodeSelectorTerm 的 `matchExpressions` 条目，其他标量中断；归一化结果非空时委托 `definitions.nodeSelector` 并以 `base.map` 输出 `required`；`preferred`、`podAffinity`、`podAntiAffinity` 静默忽略。
- rationale：`VolumeNodeAffinity` 只有 `required`；draft 指定 required 复用 Deployment 的 NodeSelector 格式，并接受 NodeSelectorTerm array 与 string 简写；委托 `definitions.nodeSelector` 复用既有 nodeSelectorTerms 校验与 string 条目归一化。

### Decision: claimRef 渲染

- requirements：`claimRef 与 nodeAffinity 渲染`
- choice：`claimRef` 经 `base.get` 取值；map 直接使用，string 以合成 `x target(<内容>)` 复用 `K8S.ENDPOINT_ADDRESS`，取第 4–10 组映射为 `name`、`namespace`、`kind`、`apiVersion`、`uid`、`resourceVersion`、`fieldPath`，再交 `definitions.objectReference`；子模板输出非空时以 `base.map` 输出。
- rationale：draft 已确认 claimRef 的 string 形式参考 `ENDPOINT_ADDRESS` 的 target 内容；父模板解析、Definitions 只渲染。

### Decision: 字符串与枚举字段

- requirements：`字符串字段与枚举字段`
- choice：`storageClassName`、`volumeAttributesClassName` 经 `base.string.normalize` + `trim`，非空时以 `quote` + `base.rawString` 输出；`persistentVolumeReclaimPolicy` 与 `volumeMode` 经 `base.string.enum` 归一化后交 `base.field` 的允许值列表输出。
- rationale：与 `core.persistentVolumeClaimSpec` 的同名字段处理一致；枚举失败由 `base.string.enum` 报告允许值，本模板不重复枚举匹配。

### Decision: definitions.localVolumeSource 渲染

- requirements：`fc / hostPath / iscsi / nfs / local 卷源渲染与字符串简写`
- choice：新增 `templates/api-resources/Definitions/_LocalVolumeSource.tpl`，定义 `definitions.localVolumeSource`，只接受 LocalVolumeSource 字段 map。`path` 经 `base.get` 必填、`base.path` 的 `abs` 模式归一并以 `quote` 输出；`fsType` 可选，经 `base.string.enum` 按 `ext4`、`xfs`、`ntfs` 归一化后输出；输出顺序为 `fsType`、`path`；非 map 输入由 `base.get` 或字段门禁中断。
- rationale：按“父模板解析、Definitions 只渲染”的边界，`<path> [fsType]` string 由 `core.persistentVolumeSpec.source` 解析；本地 v1.36 API 镜像字段顺序为 `fsType`、`path`；本模板不新增正则常量，`local` string 的正则由 `base.env` 的 `K8S.VOLUME.LOCAL` 承担。

### Decision: 失败前缀与委托错误

- requirements：`失败边界与错误前缀`
- choice：本模板自身校验的失败统一以 `[core.persistentVolumeSpec] <字段路径>: <原因>` 中断；`base.*` 与 `definitions.*` 的失败不包装、不改写，保留其自身前缀。
- rationale：`helm-templates.md` 的失败消息格式；Helm 模板无法捕获并改写被委托模板的 `fail`。

### Decision: 父模板可用性注释

- requirements：`命名模板标识与调用上下文`
- choice：保持 `core.persistentVolume` 整体契约注释中“`core.persistentVolumeSpec` 由 Core 层提供”的可用性说明；不修改任何渲染逻辑。
- rationale：该注释已在实现中更新并与当前事实一致；仅注释，不改变可观察行为。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list [ctx, "<field>"]`；`capacity`、`accessModes` 以及各新模板的必填字段使用 `dict "required" true`；`portals` 使用 `dict "type" "toStrings"`；其余字段使用默认选项。
- output：可 `fromYaml`/`fromYamlArray` 恢复的 YAML 字符串；必填缺失或为空时中断。
- ownership：取值、别名、数据源优先级与必填检查由 `base.get` 负责；本模板负责字段语义、类型门禁与生效条件。

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`base.get` 返回的 YAML 标量文本。
- output：解码后的 string；空输入返回空字符串；非 string 标量中断。
- ownership：标量解码与类型门禁由该模板负责；trim 与空值省略由本模板负责。

### Dependency: `base.scalar`、`base.scalar.bool`、`base.scalar.int`

- availability：`existing`
- source：`templates/base/_scalar.tpl`
- operation：`consume`
- input：`base.scalar` 接收 `base.get` 返回的 map|string 原文；`base.scalar.bool` 接收 `list [raw, true]`；`base.scalar.int` 接收 `list [raw, true]`。
- output：`base.scalar` 返回含 `kind`/`value` 的 map；`base.scalar.bool` 返回布尔文本或空；`base.scalar.int` 返回整数文本或空；非法输入中断。
- ownership：标量解码、类型分类与整数/布尔归一化由这些能力负责；string 卷源判别、布尔输出与 lun 非负校验由本 change 负责。

### Dependency: `base.bool`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：bool 或 `true`/`false` 字符串。
- output：布尔文本；其他输入中断。
- ownership：最终布尔类型门禁与渲染由该模板负责；字段生效判断由本 change 负责。

### Dependency: `base.net`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：`list [value, "dns"]`，用于 `nfs` string 的 `server`。
- output：校验后的 hostname；非法输入中断。
- ownership：DNS/IP 校验由该模板负责；字段取值与输出由本 change 负责。

### Dependency: `base.net.hostPort`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：`list [value, "3260", strict]`，用于 `iscsi` 的 `portals` 与 `targetPortal`。
- output：补齐端口的 `host:port`；`strict=true` 非法时中断，`strict=false` 非法时为空字符串。
- ownership：host:port 归一化由该模板负责；`portals` 过滤与 `targetPortal` 的必填/格式门禁由本 change 负责。

### Dependency: `base.int.positive`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：`base.scalar.int` 返回的整数文本。
- output：非负整数；负数或非法输入中断。
- ownership：非负整数门禁由该模板负责；字段输出由本 change 负责。

### Dependency: `base.slice.cleanup`

- availability：`existing`
- source：`templates/base/_collection.tpl`
- operation：`consume`
- input：`list [portals 数组, SPLIT.COMMA]`。
- output：拆分、去空、去重后的 YAML 列表。
- ownership：集合清洗由该模板负责；portal 归一化与非法元素过滤由本 change 负责。

### Dependency: `base.string.enum`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`list [string, allows]`，`allows` 为官方枚举列表。
- output：允许值中的官方拼写；未命中时中断并报告允许值。
- ownership：大小写不敏感归一化由该模板负责；调用前的 trim 与调用时机由本模板负责。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list [key, value, "base.map" | "base.slice" | "quote" | "base.rawString" | "base.string", allows?]`。
- output：字段有效时输出 YAML 键值对，否则空内容；枚举不在允许列表时中断。
- ownership：单字段序列化、引号与枚举校验由 `base.field` 负责；字段生效与输出顺序由本模板负责。

### Dependency: `base.map`、`base.slice`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：map 或 slice，作为 `base.field` 的渲染模板。
- output：YAML 结构文本；非目标类型中断。
- ownership：最终类型门禁与序列化由该能力负责；调用方不重复同类类型检查。

### Dependency: `base.rawString`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：经 `quote` 处理的 string。
- output：原样字符串；非 string 中断。
- ownership：阻止 `base.string` 改写字符串；引号由本模板通过 `quote` 提供。

### Dependency: `base.quantity`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：`list [capacity.storage 的 toString 结果, "storage"]`。
- output：归一化的存储类 Quantity 字符串；非法格式或单位中断。
- ownership：类别分派与存储类 Quantity 归一化由该模板负责；单键约束与错误路径由本模板负责。

### Dependency: `base.path`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：`list [path, "abs"]`。
- output：归一化的绝对路径；非绝对路径中断。
- ownership：路径归一化与绝对路径门禁由该模板负责；字段生效与输出由 `definitions.localVolumeSource` 负责。

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`update`
- input：空字符串。
- output：可 `fromYaml` 解析的常量 Map；本 change 新增 `K8S.VOLUME.LOCAL`，并使用 `K8S.VOLUME.FC`、`K8S.VOLUME.HOST_PATH`、`K8S.VOLUME.ISCSI`、`K8S.VOLUME.ISCSI_PORTAL`、`K8S.VOLUME.NFS` 与 `K8S.ENDPOINT_ADDRESS`。
- ownership：正则常量定义由 `base.env` 负责；各卷源与 `claimRef` 的解析、归一化由本 change 负责。

### Dependency: `base.isFromYamlError`、`base.isFromYamlArrayError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` 或 `fromYamlArray` 的返回值。
- output：`true`/`false` 布尔字符串。
- ownership：只识别解析错误形态；中断决策由本模板负责。

### Dependency: `definitions.fcVolumeSource`

- availability：`existing`
- source：`templates/api-resources/Definitions/_FCVolumeSource.tpl`
- operation：`consume`
- input：`FCVolumeSource` 字段 map，可含 `fsType`、`lun`、`readOnly`、`targetWWNs`、`wwids`。
- output：`FCVolumeSource` YAML 字段片段；`targetWWNs`/`wwids` 缺失或非法时中断。
- ownership：字段校验与渲染由该模板负责；本 change 负责 string 简写解析为字段 map 与调用。

### Dependency: `definitions.hostPathVolumeSource`

- availability：`existing`
- source：`templates/api-resources/Definitions/_HostPathVolumeSource.tpl`
- operation：`consume`
- input：`HostPathVolumeSource` 字段 map，含必填 `path` 与可选 `type`。
- output：`HostPathVolumeSource` YAML 字段片段；`path` 缺失或非法时中断。
- ownership：字段校验与渲染由该模板负责；本 change 负责 string 简写解析为字段 map 与调用。

### Dependency: `definitions.nfsVolumeSource`

- availability：`existing`
- source：`templates/api-resources/Definitions/_NFSVolumeSource.tpl`
- operation：`consume`
- input：`NFSVolumeSource` 字段 map，含必填 `path`、`server` 与可选 `readOnly`。
- output：`NFSVolumeSource` YAML 字段片段；`path`/`server` 缺失或非法时中断。
- ownership：字段校验与渲染由该模板负责；本 change 负责 string 简写解析为字段 map 与调用。

### Dependency: `definitions.localVolumeSource`

- availability：`unavailable`
- source：无
- operation：`add`
- input：`LocalVolumeSource` 字段 map，含必填 `path` 与可选 `fsType`。
- output：`LocalVolumeSource` YAML 字段片段；`path` 缺失或非绝对时中断。
- ownership：本 change 在 `templates/api-resources/Definitions/_LocalVolumeSource.tpl` 新增；`core.persistentVolumeSpec` 只负责 string 简写解析为字段 map 与委托。

### Dependency: `definitions.nodeSelector`

- availability：`existing`
- source：`templates/api-resources/Definitions/_NodeSelector.tpl`
- operation：`consume`
- input：含必填 `nodeSelectorTerms` 的 NodeSelector map。
- output：NodeSelector YAML 字段片段；`nodeSelectorTerms` 缺失、为空或非法时中断。
- ownership：`nodeSelectorTerms` 校验与渲染由该模板负责；`definitions.volumeNodeAffinity` 负责 `required` 的取值与输出。

### Dependency: `definitions.objectReference`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectReference.tpl`
- operation：`consume`
- input：`PersistentVolumeSpec.claimRef` 对应的原生 map（由本模板从 map 或 string 归一化）。
- output：ObjectReference YAML 字段片段；全部为空时为空字符串。
- ownership：引用字段的字符串归一化与渲染由该模板负责；本模板负责 map/string 识别、string 解析、空值省略与委托。

## 代码边界

### `templates/base/_env.tpl`

- access：`write`
- operations：在 `K8S.VOLUME` 下新增 `LOCAL` 常量 `^\\s*(/\\S+)(?:\\s+((?i:ext4|xfs|ntfs)))?\\s*$`
- writable-scopes：`K8S.VOLUME.LOCAL` 键的字符串值

### `templates/api-resources/Core/_PersistentVolumeSpec.tpl`

- access：`write`
- operations：按卷源重写 `core.persistentVolumeSpec` 与辅助 `core.persistentVolumeSpec.source`，接入 csi/iscsi/secretReference/volumeNodeAffinity 新模板与 fc/hostPath/nfs/local 现有模板
- writable-scopes：新文件全部内容

### `templates/api-resources/Definitions/_CSIPersistentVolumeSource.tpl`

- access：`write`
- operations：新增 `definitions.csiPersistentVolumeSource` 的 `define` 与整体契约注释
- writable-scopes：新文件全部内容

### `templates/api-resources/Definitions/_ISCSIPersistentVolumeSource.tpl`

- access：`write`
- operations：新增 `definitions.iscsiPersistentVolumeSource` 的 `define` 与整体契约注释
- writable-scopes：新文件全部内容

### `templates/api-resources/Definitions/_SecretReference.tpl`

- access：`write`
- operations：新增 `definitions.secretReference` 的 `define` 与整体契约注释
- writable-scopes：新文件全部内容

### `templates/api-resources/Definitions/_VolumeNodeAffinity.tpl`

- access：`write`
- operations：新增 `definitions.volumeNodeAffinity` 的 `define` 与整体契约注释
- writable-scopes：新文件全部内容

### `templates/api-resources/Core/_PersistentVolume.tpl`

- access：`write`
- operations：更新 `core.persistentVolume` 契约注释中 `core.persistentVolumeSpec` 的可用性说明
- writable-scopes：`core.persistentVolume` 契约注释段

### `templates/api-resources/Definitions/_LocalVolumeSource.tpl`

- access：`write`
- operations：新增 `definitions.localVolumeSource` 的 `define` 与整体契约注释
- writable-scopes：新文件全部内容

### `templates/api-resources/Definitions/_FCVolumeSource.tpl`

- access：`read`
- operations：确认 `fsType`、`lun`、`readOnly`、`targetWWNs`、`wwids` 的 map 契约与失败边界

### `templates/api-resources/Definitions/_HostPathVolumeSource.tpl`

- access：`read`
- operations：确认 `path` 必填与 `type` 枚举的 map 契约

### `templates/api-resources/Definitions/_NFSVolumeSource.tpl`

- access：`read`
- operations：确认 `path`、`server` 必填与 `readOnly` 的 map 契约

### `templates/api-resources/Definitions/_NodeSelector.tpl`

- access：`read`
- operations：确认 `nodeSelectorTerms` 必填、数组元素与 string 条目归一化的调用契约

### `templates/api-resources/Definitions/_ObjectReference.tpl`

- access：`read`
- operations：确认 7 个引用字段的 map 渲染契约

### `templates/api-resources/Definitions/_Volume.tpl`

- access：`read`
- operations：参考 fc、hostPath、nfs 的 string 简写拆分与字段映射

### `templates/api-resources/Definitions/_CSIVolumeSource.tpl`

- access：`read`
- operations：参考 csi 的 secretRef、布尔、枚举与 volumeAttributes 处理模式

### `templates/api-resources/Definitions/_ISCSIVolumeSource.tpl`

- access：`read`
- operations：参考 iscsi 的 string 分组、portals、targetPortal、lun 与布尔处理模式

### `templates/api-resources/Definitions/_NodeAffinity.tpl`

- access：`read`
- operations：参考 required 的 NodeSelector map 委托方式

### `templates/api-resources/Definitions/_Affinity.tpl`

- access：`read`
- operations：参考 `core.podSpec` 的 affinity 委托边界

### `templates/api-resources/Core/_PodSpec.tpl`

- access：`read`
- operations：参考 affinity 取值、别名归一化与委托 `definitions.affinity` 的处理思路

## 验证设计

- 真实依赖：`base.*`、`definitions.fcVolumeSource`、`definitions.hostPathVolumeSource`、`definitions.nfsVolumeSource`、`definitions.nodeSelector`、`definitions.objectReference` 均为当前真实模板；新增 `core.persistentVolumeSpec`、`definitions.csiPersistentVolumeSource`、`definitions.iscsiPersistentVolumeSource`、`definitions.secretReference`、`definitions.volumeNodeAffinity`、`definitions.localVolumeSource` 由本 change 实现，不使用同名 fixture 替代。
- 最小有效：仅 `capacity` 与 `accessModes`；确认输出只含 `accessModes`、`capacity`。
- 较完整有效：全部支持字段、`capacity.storage` 归一化、`accessModes` 大小写变体、csi/iscsi/fc/hostPath/nfs/local 各一次 map 形式、`claimRef` map 与 string 各一次、`nodeAffinity.required`、两类枚举。
- 字符串简写：`fc`、`hostPath`、`iscsi`、`nfs`、`local` 各一个合法简写；`local` 额外覆盖仅 `<path>`；`claimRef` 为 `ENDPOINT_ADDRESS` target 括号内容；`csi` string 作为失败场景。
- `nodeAffinity.required` 形态：NodeSelector map、非空 NodeSelectorTerm array 与 string 各一次，均输出 `nodeAffinity.required.nodeSelectorTerms`。
- 条件行为：`volumeMode: Block` 时 `local` 缺席；`volumeMode` 缺省时 `local` 出现；仅非 `csi/iscsi/nfs` 卷源时 `mountOptions` 缺席；多卷源同时出现时全部输出。
- 关键失败：`capacity`/`accessModes` 缺失或为空；`capacity` 含非 `storage` 键；`accessModes` 元素非 string 或枚举非法；`mountOptions` 元素非 string；`csi` string；`csi` 必填/secretRef/volumeAttributes 非法；`iscsi` 必填缺失；卷源类型非法；`local` 路径非绝对或 `fsType` 非法；`claimRef` 非 map/string 或 string 字段超过 7 个；`nodeAffinity` 非 map、`required` 非 map/array/string 或为空 array；`volumeMode`/`persistentVolumeReclaimPolicy` 枚举非法。
- 实际执行：在 `/tmp/sd-kube-chart/` 新建最小 application Chart，加载上述真实模板并以 `helm template` 运行全部场景。
