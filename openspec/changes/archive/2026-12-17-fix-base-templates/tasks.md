# 修复公共模板违反「只处理数据、不渲染结果」原则任务

## 实施

- [x] T1 `templates/api-resources/Core/_PersistentVolumeSpec.tpl`：`core.persistentVolumeSpec.source` 移除 `base.field`，返回卷源数据 YAML 文本或空字符串；`core.persistentVolumeSpec` 的 fc/hostPath/iscsi/local/nfs 调用处恢复数据并在原位置以 `base.field` 渲染；同步契约注释。对应 `Decision: 卷源 helper 返回卷源数据`。
- [x] T2 `templates/api-resources/Definitions/_EndpointSubset.tpl`：`definitions.endpointSubset.array` 移除 `base.field`，返回数组数据 YAML 文本或空字符串；`definitions.endpointSubset` 的三个字段调用处恢复数据并以 `base.field` 渲染；同步契约注释。对应 `Decision: 公共模板返回数据不渲染字段`。
- [x] T3 `templates/api-resources/Definitions/_Probe.tpl`：`definitions.probe.render` 返回动作数据 YAML 文本或空字符串，`definitions.probe.integer` 返回整数字符串或空字符串；`definitions.probe` 在各官方字段位置恢复数据并以 `base.field` 渲染；同步契约注释。对应 `Decision: probe 动作与整数 helper 返回数据`。
- [x] T4 `templates/api-resources/Definitions/_Container.tpl`：`definitions.container.array` 返回数组数据 YAML 文本或空字符串，`definitions.container.struct` 返回结构数据 YAML 文本或空字符串；`definitions.container` 的数组与结构字段调用处恢复数据并以 `base.field` 渲染，`securityContext` 内联分支保持在原位置渲染；同步契约注释。对应 `Decision: 消费方恢复数据后渲染`。
- [x] T5 `templates/api-resources/Definitions/_SecurityContext.tpl`：`definitions.securityContext.struct` 移除 `base.field`，直接返回结构数据 YAML 文本或空字符串；`definitions.securityContext` 的结构字段调用处恢复数据并以 `base.field` 渲染；同步契约注释。对应 `Decision: 公共模板返回数据不渲染字段`。
- [x] T6 `templates/api-resources/Definitions/_PodSecurityContext.tpl`：`definitions.podSecurityContext.struct` 移除 `base.field`，直接返回结构数据 YAML 文本或空字符串；`definitions.podSecurityContext` 的结构字段调用处恢复数据并以 `base.field` 渲染；同步契约注释。对应 `Decision: 公共模板返回数据不渲染字段`。
- [x] T7 `templates/api-resources/Definitions/_LimitRangeItem.tpl`：`definitions.limitRangeItem.field` 移除 `base.field`，返回资源数据 YAML 文本或空字符串；`definitions.limitRangeItem` 的资源字段调用处恢复数据并以 `base.field` 渲染；同步契约注释。对应 `Decision: 公共模板返回数据不渲染字段`。
- [x] T8 `templates/api-resources/Definitions/_CSIPersistentVolumeSource.tpl`：`definitions.csiPersistentVolumeSource.secretRef` 移除 `base.field`，返回 SecretReference 数据 YAML 文本或空字符串；`definitions.csiPersistentVolumeSource` 的五个 secretRef 调用处恢复数据并以 `base.field` 渲染；同步契约注释。对应 `Decision: 公共模板返回数据不渲染字段`。
- [x] T9 `templates/api-resources/Definitions/_ResourceRequirements.tpl`：`definitions.resourceRequirements.field` 移除 `base.field`，返回资源 map 数据 YAML 文本或空字符串；`definitions.resourceRequirements` 的 limits/requests 调用处恢复数据并以 `base.field` 渲染；同步契约注释。对应 `Decision: 公共模板返回数据不渲染字段`。
- [x] T10 `openspec/rules/helm-templates.md`：在「分层与依赖」补充公共模板只处理数据、返回结果数据字符串、不调用 `base.field` 渲染的约束条款。对应 `Decision: 规则落实`。

## 验证

- [x] V1 `core.persistentVolumeSpec`：在 `/tmp/sd-kube-chart/fix-base-templates*` 最小 application Chart 中加载仓库真实 `base.*` 与 `definitions.*`，覆盖 fc/hostPath/iscsi/local/nfs 的 map 与 string 简写、volumeMode 条件与非法输入；预期输出与失败消息保持原行为。
- [x] V2 `definitions.endpointSubset`、`definitions.limitRangeItem`、`definitions.csiPersistentVolumeSource`、`definitions.resourceRequirements`：在同一最小 Chart 中覆盖最小/完整有效输入与关键失败输入；预期输出与失败消息前缀保持原行为。
- [x] V3 `definitions.probe`、`definitions.container`、`definitions.securityContext`、`definitions.podSecurityContext`：在同一最小 Chart 中覆盖整数/动作/数组/结构字段的有效与失败输入；预期输出与失败消息保持原行为。
- [x] V4 静态检查：确认 11 个公共模板不再调用 `base.field`，`base.*` 基础能力模板与全仓命名超过 2 段的模板无 `base.field` 调用，`openspec/rules/helm-templates.md` 条款存在，变更文件末尾单换行且无冲突标记。
