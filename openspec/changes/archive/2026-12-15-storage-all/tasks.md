# 存储类资源模板任务

## 实施

- [x] T1 `templates/api-resources/Definitions/_TopologySelectorLabelRequirement.tpl`：新增 `definitions.topologySelectorLabelRequirement`，实现 map 上下文、`key` 必填与标签键校验、`values` 必填 string array 清洗与空值中断；对应 `TopologySelectorLabelRequirement 渲染` 与 Decision `TopologySelectorLabelRequirement 字段渲染`。
- [x] T2 `templates/api-resources/Definitions/_TopologySelectorTerm.tpl`：新增 `definitions.topologySelectorTerm`，实现 `matchLabelExpressions` 数组恢复、`null`/空对象清理、requirement 委托、去重与空输出；对应 `TopologySelectorTerm 渲染` 与 Decision `TopologySelectorTerm 清洗与委托`。
- [x] T3 `templates/api-resources/Definitions/_ObjectMeta.tpl`：在 `definitions.objectMeta` 的 namespace 排除清单加入 `StorageClass` 与 `VolumeAttributesClass` 并同步契约注释；对应 `集群级资源 metadata 不渲染 namespace` 与 Decision `objectMeta namespace 排除`。
- [x] T4 `templates/api-resources/Storage/_StorageClass.tpl`：新增 `storage.storageClass`，实现固定身份与字段顺序、`allowVolumeExpansion`、`allowedTopologies` 混用解析、`metadata`、`mountOptions`、`parameters`、`provisioner`、`reclaimPolicy` 与 `volumeBindingMode`；对应 `StorageClass 资源渲染`、`StorageClass allowedTopologies 输入` 与 Decision `StorageClass 字段闭环`、`StorageClass allowedTopologies 混用解析`。
- [x] T5 `templates/api-resources/Storage/_VolumeAttributesClass.tpl`：新增 `storage.volumeAttributesClass`，实现固定身份与字段顺序、`driverName`、`metadata`、`parameters` 必填与键值/512/262144 校验；对应 `VolumeAttributesClass 资源渲染` 与 Decision `VolumeAttributesClass 字段与 parameters 限制`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小 application Chart fixture：实际执行 `helm template` 渲染最小有效输入，覆盖 `storage.storageClass`（metadata.name 与 provisioner）、`storage.volumeAttributesClass`（metadata.name、driverName 与一项 parameters）、`definitions.topologySelectorLabelRequirement` 与 `definitions.topologySelectorTerm` 最小有效结构，并验证两资源 metadata 均不包含 namespace；预期成功且字段身份、顺序与最小字段集正确。该隔离 fixture 只证明本次模板与 `definitions.objectMeta` 命名空间排除的调用和分支，不替代完整 Chart 发布检查。
- [x] V2 同一 `/tmp/sd-kube-chart/` fixture：实际执行 `helm template` 渲染较完整有效输入，覆盖 StorageClass 的 `allowVolumeExpansion: false`、混用字符串与原生对象的 `allowedTopologies`（空格/逗号分隔、重复与空项）、缺失/`null`/空数组或仅空条目的 `allowedTopologies` 不输出、大小写混合枚举、`mountOptions` 清洗、`parameters`、labels/annotations，以及 VolumeAttributesClass 多组参数和空字符串值、topology term 的 `null`/空对象/重复 requirement 清洗与空 term 输出；预期字段顺序、官方枚举、清洗去重和空输出均符合规格。
- [x] V3 同一 `/tmp/sd-kube-chart/` fixture：实际执行 `helm template` 验证关键失败输入，覆盖 StorageClass 的 provisioner 缺失/空白、allowVolumeExpansion 非布尔、allowedTopologies 非法条目或缺少 values、枚举非法、mountOptions 非数组/非字符串元素、parameters 非对象/非字符串值；VolumeAttributesClass 的 driverName 缺失/空白、parameters 缺失/空/空键或空白键/非字符串键值/513 项/262145 字节；TopologySelectorLabelRequirement 的 key 缺失/空白/非法、values 缺失/空/非数组/非字符串/仅空白；TopologySelectorTerm 的非数组 matchLabelExpressions 与非对象条目；预期对应命令均失败并命中规格定义的失败边界。
