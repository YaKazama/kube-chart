# core.secret 任务

## 实施

- [x] T1 `templates/api-resources/Core/_Secret.tpl`：新增 `core.secret` 与 `core.secret.entries`，实现根上下文身份、metadata 委托、type 默认与归一化、data/stringData 来源与校验、type 专属必需键、immutable、固定字段顺序和错误边界；对应 `Decision: 根上下文与固定资源身份`、`Decision: metadata 委托`、`Decision: type 默认与归一化`、`Decision: data 与 stringData 来源和条目校验`、`Decision: data 编码与 stringData 明文`、`Decision: type 专属必需键`、`Decision: immutable`、`Decision: 错误边界`。
- [x] T2 `templates/api-resources/Core/_Secret.tpl`：新增 `dockerRegistry` 凭据简写，生成 `.dockercfg` / `.dockerconfigjson`、计算 `auth`、校验必填与互斥、其他 type 忽略；对应 `Decision: dockerRegistry 凭据简写`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小有效输入：仅 `name`；断言 `apiVersion`、`kind`、`metadata.name`、`type: "Opaque"` 和字段顺序。
- [x] V2 `/tmp/sd-kube-chart/` 较完整有效输入：8 种 `type` 的必需键、`data`/`stringData`、`immutable` true/false、metadata 字段、type 大小写变体、额外键保留；断言输出与编码。
- [x] V3 `/tmp/sd-kube-chart/` 文件引用：`dataFileRefs`/`stringDataFileRefs` 的 array/map、`filePath`/`fieldPaths`、有效结果优先、无结果回退、空对象省略且不回退；断言合并和 Base64。
- [x] V4 `/tmp/sd-kube-chart/` 关键失败输入：非法 type（空字符串、null、非 string、未命中）、缺必需键、`data`/`stringData` 同名键、非法键、非 string 值、非 object 来源、非法 file refs、缺名称、非法 metadata、非法 immutable、`service-account-token` 缺少 annotation；断言渲染中断和字段路径。
- [x] V5 `/tmp/sd-kube-chart/` 字段顺序与身份隔离：完整字段输入断言 `apiVersion → kind → data → immutable → metadata → stringData → type`；控制字段不输出；额外键保留。
- [x] V6 `/tmp/sd-kube-chart/` dockerRegistry：`dockercfg` / `dockerconfigjson` 的 JSON 与 Base64、`auth`、`email` 默认 `""`、与默认键互斥、非法结构、其他 type 忽略。
