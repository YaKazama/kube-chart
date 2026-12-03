# integer 字段接受纯数字字符串任务

## 实施

- [x] T1 `templates/base/_env.tpl`：更新 `TYPES.POSITIVE_INT`；新增 `K8S.QUANTITY_CPU`、`K8S.QUANTITY_MEMORY`；移除通用 `K8S.QUANTITY`、`K8S.RESOURCE.CPU`、`K8S.RESOURCE.HUGE_PAGES_QUANTITY`、`K8S.DIVISOR_CPU`、`K8S.DIVISOR_SIZE`；对应 `集中式无符号十进制字符串归一化`、`CPU Quantity 收束`、`内存 Quantity 收束`。
- [x] T2 `templates/base/_types.tpl`：更新 `base.int` 的 trim、无符号十进制、前导零折叠与 int64 范围校验；对应 `集中式无符号十进制字符串归一化`。
- [x] T3 `templates/base/_scalar.tpl`：更新 `base.scalar.int`，让 int/int64/float64 分支保留来源数值类型后再交 `base.int`；对应 `标量包装保留来源数值类型`。
- [x] T4 `templates/base/_get.tpl`：新增 `empty` 参数与显式空字符串追踪，仅 integer 字段启用；对应 `显式空值字段级启用`。
- [x] T5 `templates/base/_k8s.tpl`：新增 `base.quantity` 分派器、`base.quantity.cpu`、`base.quantity.memory`、`base.quantity.storage`、`base.quantity.extended`，更新 `base.quantity.ge` 为存储类 Quantity 比较器，并保留 `base.weightField` 的带引号策略；对应 `Quantity 分派器`、`CPU Quantity 收束`、`内存 Quantity 收束`、`存储 Quantity 收束`、`扩展资源纯整数`、`Quantity 分类调用与比较`。
- [x] T6 `templates/api-resources/Apiregistration/_APIServiceSpec.tpl`：归一化 `groupPriorityMinimum`、`versionPriority`；对应 `integer 字段调用点统一`。
- [x] T7 `templates/api-resources/Apps/_DaemonSetSpec.tpl`：归一化 `minReadySeconds`、`revisionHistoryLimit`；对应 `integer 字段调用点统一`。
- [x] T8 `templates/api-resources/Apps/_DeploymentSpec.tpl`：归一化 `minReadySeconds`、`progressDeadlineSeconds`、`replicas`、`revisionHistoryLimit`；对应 `integer 字段调用点统一`。
- [x] T9 `templates/api-resources/Apps/_ReplicaSetSpec.tpl`：归一化 `minReadySeconds`、`replicas`；对应 `integer 字段调用点统一`。
- [x] T10 `templates/api-resources/Apps/_StatefulSetSpec.tpl`：归一化 `minReadySeconds`、`replicas`、`revisionHistoryLimit`、`ordinals.start`；对应 `integer 字段调用点统一`。
- [x] T11 `templates/api-resources/Batch/_CronJobSpec.tpl`：归一化 `failedJobsHistoryLimit`、`startingDeadlineSeconds`、`successfulJobsHistoryLimit`；对应 `integer 字段调用点统一`。
- [x] T12 `templates/api-resources/Batch/_JobSpec.tpl`：归一化 `activeDeadlineSeconds`、`backoffLimit`、`backoffLimitPerIndex`、`completions`、`maxFailedIndexes`、`parallelism`、`ttlSecondsAfterFinished`；对应 `integer 字段调用点统一`。
- [x] T13 `templates/api-resources/Core/_PodSpec.tpl`：归一化 `activeDeadlineSeconds`、`terminationGracePeriodSeconds`；对应 `integer 字段调用点统一`。
- [x] T14 `templates/api-resources/Definitions/_ConfigMapVolumeSource.tpl`：归一化 `defaultMode`；对应 `integer 字段调用点统一`。
- [x] T15 `templates/api-resources/Definitions/_ContainerPort.tpl`：归一化 `containerPort`、`hostPort`；对应 `integer 字段调用点统一`。
- [x] T16 `templates/api-resources/Definitions/_DownwardAPIVolumeFile.tpl`：归一化 `mode`；对应 `integer 字段调用点统一`。
- [x] T17 `templates/api-resources/Definitions/_DownwardAPIVolumeSource.tpl`：归一化 `defaultMode`；对应 `integer 字段调用点统一`。
- [x] T18 `templates/api-resources/Definitions/_FCVolumeSource.tpl`：归一化 `lun`；对应 `integer 字段调用点统一`。
- [x] T19 `templates/api-resources/Definitions/_ISCSIVolumeSource.tpl`：归一化 `lun`；对应 `integer 字段调用点统一`。
- [x] T20 `templates/api-resources/Definitions/_KeyToPath.tpl`：归一化 `mode`；对应 `integer 字段调用点统一`。
- [x] T21 `templates/api-resources/Definitions/_PodCertificateProjection.tpl`：归一化 `maxExpirationSeconds`；对应 `integer 字段调用点统一`。
- [x] T22 `templates/api-resources/Definitions/_PodSecurityContext.tpl`：归一化 `fsGroup`、`runAsGroup`、`runAsUser`，拒绝原生负值；对应 `字段级负值策略`。
- [x] T23 `templates/api-resources/Definitions/_PreferredSchedulingTerm.tpl`：归一化 `weight`；对应 `integer 字段调用点统一`。
- [x] T24 `templates/api-resources/Definitions/_Probe.tpl`：归一化六个 integer 阈值字段；对应 `integer 字段调用点统一`。
- [x] T25 `templates/api-resources/Definitions/_ProjectedVolumeSource.tpl`：归一化 `defaultMode`；对应 `integer 字段调用点统一`。
- [x] T26 `templates/api-resources/Definitions/_RollingUpdateStatefulSetStrategy.tpl`：归一化 `partition`；对应 `integer 字段调用点统一`。
- [x] T27 `templates/api-resources/Definitions/_SecretVolumeSource.tpl`：归一化 `defaultMode`；对应 `integer 字段调用点统一`。
- [x] T28 `templates/api-resources/Definitions/_SecurityContext.tpl`：归一化 `runAsGroup`、`runAsUser`，拒绝原生负值；对应 `字段级负值策略`。
- [x] T29 `templates/api-resources/Definitions/_ServiceAccountTokenProjection.tpl`：归一化 `expirationSeconds`；对应 `integer 字段调用点统一`。
- [x] T30 `templates/api-resources/Definitions/_SleepAction.tpl`：归一化 `seconds`；对应 `integer 字段调用点统一`。
- [x] T31 `templates/api-resources/Definitions/_StatefulSetOrdinals.tpl`：归一化 `start`；对应 `integer 字段调用点统一`。
- [x] T32 `templates/api-resources/Definitions/_Toleration.tpl`：归一化 `tolerationSeconds`，原生负整数按 0 输出；对应 `字段级负值策略`。
- [x] T33 `templates/api-resources/Definitions/_TopologySpreadConstraint.tpl`：归一化 `maxSkew`、`minDomains`；对应 `integer 字段调用点统一`。
- [x] T34 `templates/api-resources/Definitions/_WeightedPodAffinityTerm.tpl`：归一化 `weight`；对应 `integer 字段调用点统一`。
- [x] T35 `templates/api-resources/Old/_ServiceReference.tpl`：归一化 `port`；对应 `integer 字段调用点统一`。
- [x] T36 `templates/api-resources/Definitions/_ResourceRequirements.tpl`：cpu / memory / ephemeral-storage / hugepages / 扩展资源分别使用 `base.quantity` 的 `cpu`、`memory`、`storage`、`extended` 类别；对应 `Quantity 分类调用与比较`。
- [x] T37 `templates/api-resources/Definitions/_ResourceFieldSelector.tpl`：`divisor` 按 `.cpu`、内存或临时存储资源选择 `base.quantity` 的对应类别，归一化后以 `base.rawString` 输出；对应 `Quantity 分类调用与比较`。
- [x] T38 `templates/api-resources/Definitions/_EmptyDirVolumeSource.tpl`：`sizeLimit` 使用 `base.quantity.memory` 归一化后输出；对应 `Quantity 分类调用与比较`。
- [x] T39 `templates/api-resources/Definitions/_Volume.tpl`：emptyDir 的 `sizeLimit` 使用 `base.quantity` 的 `memory` 类别；对应 `Quantity 分类调用与比较`。
- [x] T40 `templates/api-resources/Definitions/_VolumeResourceRequirements.tpl`：`limits` / `requests` 逐值使用 `base.quantity` 的 `storage` 类别归一化并重建 map，`base.quantity.ge` 比较存储类 Quantity；对应 `Quantity 分类调用与比较`。
- [x] T41 `openspec/references/core-capabilities.md`：更新 Quantity 条目为 `base.quantity` 分派器、CPU / 内存 / 存储 / 扩展资源子能力与 `base.quantity.ge` 存储比较；对应 `Quantity 分类调用与比较`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` integer 矩阵：验证纯数字字符串、前导零、首尾空白、原生 `0`、原生正负整数、整数浮点、带符号字符串、小数文本、空字符串、仅空白字符串、int64 越界与字段越界。
- [x] V2 `/tmp/sd-kube-chart/` 特殊字段矩阵：验证 `tolerationSeconds` 原生负值归一化为 `0`、`fsGroup` / `runAsGroup` / `runAsUser` 原生负值中断、`Gt` / `Lt` 带符号值与 `"0644"` 文件模式。
- [x] V3 `/tmp/sd-kube-chart/` Quantity 矩阵：验证 CPU 的 `1`、`"1"`、`"500m"`、`"0500m"` 与非法格式；内存与存储的 `"1Gi"`、`"512Mi"`、`"1G"`、`"01Gi"`、`"0"`、`"0Gi"` 与非法格式；扩展资源的 `1`、`"01"` 与非法格式；并覆盖 `resourceFieldRef.divisor` 的 CPU / 内存 / 存储类别、`emptyDir.sizeLimit`、`volumeResourceRequirements` 的逐值归一化与 requests 不超过 limits。
- [x] V4 `/tmp/sd-kube-chart/` 静态检查：对最小 Chart 执行 `helm lint`，并确认所有被修改模板可渲染。
