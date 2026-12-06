# FileRefs 与原生字段合并任务

## 实施

- [x] T1 `templates/base/_fileRefs.tpl`：新增唯一对外入口 `base.fileRefs`（`files`、`fileRefs`、`native`、`type`、`owner`、`key`），把读取逻辑下沉为 `base.fileRefs.read`，新增 `base.fileRefs.merge`、`base.fileRefs.merge.map`、`base.fileRefs.merge.verify`；实现 `files` 条件校验、`null`/`~` 字段值拦截、空来源归一、map 递归校验与合并、array 整体去重、string 结构拦截与 coalesce 和统一错误消息；公开入口位于文件起始；对应 `Decision: 统一合并能力`、`Decision: 合并能力入参与空来源归一`、`Decision: map 递归合并与类型校验`、`Decision: array 整体合并去重`、`Decision: string coalesce`、`Decision: FileRefs null 字段值拦截`、`FileRefs 合并模型`。
- [x] T2 `templates/api-resources/Definitions/_Container.tpl`：把 `env`、`envFrom`、`image`、`resources` 的来源选择改为 `base.fileRefs`（`files` 传 `.Files`），把 `image` 必填判断移到合并结果之后，并同步整体契约与字段注释；对应 `Decision: 调用点收敛`、`Container 文件引用合并`。
- [x] T3 `templates/api-resources/Core/_PodSpec.tpl`：把 Pod 级 `resourcesFileRefs` 与 `resources` 改为 `base.fileRefs`（`files` 传 `.Files`）合并，保留 `_kind=PodSpec` 注入与资源校验，并同步契约与字段注释；对应 `Decision: 调用点收敛`、`PodSpec 文件引用合并`。
- [x] T4 `templates/api-resources/Core/_ConfigMap.tpl`：把 `core.configMap.entries` 的 `*FileRefs`/内联来源改为 `base.fileRefs`（`files` 传 `.ctx.Files`），保留合并后的键、值校验与主模板 Base64 编码，并同步契约与字段注释；对应 `Decision: 调用点收敛`、`ConfigMap 文件引用合并`。
- [x] T5 `templates/api-resources/Core/_Secret.tpl`：把 `core.secret.entries` 的 `*FileRefs`/内联来源改为 `base.fileRefs`（`files` 传 `.ctx.Files`），保留合并后的键、值校验、Base64/明文、type 必需键与 dockerRegistry 共存规则，并同步契约与字段注释；对应 `Decision: 调用点收敛`、`Secret 文件引用合并`。
- [x] T6 `examples/Deployment.yaml`、`examples/DaemonSet.yaml`、`examples/ReplicaSet.yaml`、`examples/StatefulSet.yaml`：把 FileRefs 公共说明、Pod 级与容器级 `resourcesFileRefs`/`resources`、`imageFileRefs`/`image`、`envFileRefs`/`env`、`envFromFileRefs`/`envFrom` 的优先级说明改为合并说明，删除“有效结果优先/取代”旧表述并用 `rg` 确认无残留；对应 `Decision: 样例与协议文档同步`、`样例与文档合并说明`。
- [x] T7 `examples/ConfigMap.yaml`、`examples/Secret.yaml`、`examples/README.md`：把 `dataFileRefs`/`binaryDataFileRefs`/`stringDataFileRefs` 的优先级与回退说明改为合并说明，删除空对象不回退等旧表述并用 `rg` 确认无残留；对应 `Decision: 样例与协议文档同步`、`样例与文档合并说明`。
- [x] T8 `openspec/config.yaml`、`AGENTS.md`：新增 `opsxVersion: "0.4.4"`，把 `AGENTS.md` 的 `OPSX v0.4.4` 改为引用该字段，并用 `rg` 确认 `AGENTS.md` 无 `OPSX v0.4.4`、`openspec/config.yaml` 含 `opsxVersion: "0.4.4"`；对应 `Decision: 版本治理`、`OpenSpec 版本治理`。
- [x] T9 `openspec/rules/specifications.md`、`openspec/rules/helm-templates.md`：新增稳定能力规格 frontmatter 与 OPSX 版本唯一来源约定，并在数据合并规则中记录 `<key>FileRefs` array 不使用 patch merge key 的例外，并用 `rg` 确认 `version` 与 `changeType` 约定存在、本 change spec frontmatter 不含 `opsxVersion`；对应 `Decision: 样例与协议文档同步`、`Decision: 版本治理`。
- [x] T10 `openspec/references/core-capabilities.md`、`openspec/references/template-snippets.md`：把字段引用扩展协议改为 `<key>FileRefs` 与原生字段两来源模型，补充 `base.fileRefs` 公开入口契约，并记录 FileRefs 合并模式；对应 `Decision: 样例与协议文档同步`、`FieldRefs 来源协议`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 共享能力：直接加载真实 `templates/base/_fileRefs.tpl`，通过 `base.fileRefs`（`files: .Files`）验证 map 嵌套合并与原生覆盖、空对象、array 原生在前去重、string 原生覆盖与 FileRefs 回退；断言输出与顺序。
- [x] V2 `/tmp/sd-kube-chart/` 共享能力失败：两侧类型不一致、string 分支 FileRefs 结果为 object/array、`files` 在 `fileRefs` 非空时缺失/为空/非 map、map 对象与非对象冲突、任一层级 `null`、FileRefs 字段值为 `null`/`~`、文件缺失/为空/非 YAML map/路径逃逸/字段路径未命中；断言中断并包含字段路径。
- [x] V3 `/tmp/sd-kube-chart/` Container：加载真实 `definitions.container` 及其依赖，验证 `image`/`env`/`envFrom`/`resources` 的双侧合并、单侧来源、空结果与类型失败。
- [x] V4 `/tmp/sd-kube-chart/` PodSpec：加载真实 `core.podSpec`，验证 Pod 级 `resources` 合并、单侧来源、`_kind=PodSpec` 行为与类型失败。
- [x] V5 `/tmp/sd-kube-chart/` ConfigMap 与 Secret：验证 `data`/`binaryData`/`stringData` 合并、空对象身份、Base64/明文、type 必需键、同名键冲突、dockerRegistry 共存、类型失败，以及 ConfigMap `data`/`binaryData` 键重叠继续不校验。
