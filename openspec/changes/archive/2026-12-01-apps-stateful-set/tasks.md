# apps.statefulSet任务

## 实施

- [x] T1 `templates/base/_env.tpl`：在 `APPS.STATEFUL_SET` 下新增 `UPDATE_STRATEGY` 与 `PERSISTENT_VOLUME_CLAIM_RETENTION_POLICY` 两个锚定正则常量；对应 `Decision: 正则常量集中登记` 与 `Dependency: base.env`。
- [x] T2 `templates/api-resources/Definitions/_StatefulSetOrdinals.tpl`：新增 `definitions.statefulSetOrdinals`，处理 `start` 的类型、`[0, 2147483647]` 范围与渲染；对应 `Decision: ordinals 多形态归一化与跨字段校验` 与 `Requirement: ordinals`。
- [x] T3 `templates/api-resources/Definitions/_StatefulSetPersistentVolumeClaimRetentionPolicy.tpl`：新增该定义，处理 `whenDeleted`、`whenScaled` 的归一化、`Retain`/`Delete` 枚举校验与渲染；对应 `Decision: PVC 保留策略简写解析` 与 `Requirement: PVC 保留策略`。
- [x] T4 `templates/api-resources/Definitions/_RollingUpdateStatefulSetStrategy.tpl`：新增该定义，处理 `maxUnavailable` 的 IntOrString 形态与零值拒绝、`partition` 的 `[0, 2147483647]` 范围与显式 0 渲染；对应 `Decision: 滚动更新参数校验` 与 `Requirement: 更新策略`。
- [x] T5 `templates/api-resources/Definitions/_StatefulSetUpdateStrategy.tpl`：新增该定义，处理 `type` 归一化、`OnDelete` 守卫、`rollingUpdate` 委托与渲染；对应 `Decision: 更新策略简写与 type 守卫` 与 `Requirement: 更新策略`。
- [x] T6 `templates/api-resources/Apps/_StatefulSetSpec.tpl`：新增 `apps.statefulSetSpec`，按官方顺序处理 `minReadySeconds`、`ordinals`、`persistentVolumeClaimRetentionPolicy`、`podManagementPolicy`、`replicas`、`revisionHistoryLimit`、`selector`、`serviceName`、`template`、`updateStrategy`、`volumeClaimTemplates`，并完成两类字符串简写分派、`ordinals` 跨字段校验与 `volumeClaimTemplates` 占位；对应 `Decision: ordinals 多形态归一化与跨字段校验`、`Decision: PVC 保留策略简写解析`、`Decision: 更新策略简写与 type 守卫`、`Decision: volumeClaimTemplates 占位`。
- [x] T7 `templates/api-resources/Apps/_StatefulSet.tpl`：新增 `apps.statefulSet`，设置 `_kind` 并渲染 `apiVersion`、`kind`、`metadata` 与 `spec`；对应 `Decision: 资源层与 spec 分层` 与 `Requirement: StatefulSet 资源封装`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小有效输入：仅提供 `selector.matchLabels`、`template.spec.containers` 与 `serviceName`，加载本 change 新增模板与真实 `base.*` 依赖执行 `helm template`，预期渲染出 `apiVersion`、`kind`、`metadata`、`selector`、`serviceName`、`template`，且不输出 `ordinals`、`replicas`、`updateStrategy`、`volumeClaimTemplates`。
- [x] V2 `/tmp/sd-kube-chart/` 完整有效输入：覆盖 `replicas: 0`、`ordinals` 的 integer 与 map 形态、PVC 保留策略与更新策略的 map 与 string 形态、`podManagementPolicy: parallel`、`minReadySeconds: 0`、`revisionHistoryLimit: 0` 与空 `volumeClaimTemplates`，预期字段顺序符合官方定义、`minReadySeconds` 省略、`revisionHistoryLimit: 0` 渲染、`ordinals.start: 0` 渲染。
- [x] V3 `/tmp/sd-kube-chart/` 字符串简写边界：覆盖 PVC 保留策略与更新策略的典型匹配、空引号占位、可选捕获为空与不匹配输入，加载真实 `templates/base/_env.tpl` 常量，预期合法输入渲染为等价 map、不匹配输入中断。
- [x] V4 `/tmp/sd-kube-chart/` 关键失败输入：覆盖缺失 `selector` / `template` / `serviceName`、负值 `replicas`、`ordinals.start` 超出 `replicas`、`ordinals` 非法类型、PVC 保留策略与更新策略的 map 形态非法枚举、`maxUnavailable` 为 `0` 与 `0%`、`partition` 为负、`volumeClaimTemplates` 非数组与元素非对象，预期全部中断，错误信息包含模板名或字段路径。
- [x] V5 `/tmp/sd-kube-chart/` 占位边界：提供非空 `volumeClaimTemplates` 且不添加同名 fixture，预期渲染因 `core.persistentVolumeClaim` 未定义而失败。
