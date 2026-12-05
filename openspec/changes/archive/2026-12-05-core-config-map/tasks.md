# core.configMap 任务

## 实施

- [x] T1 `templates/base/_env.tpl`：在 `K8S` 下新增 `CONFIG_MAP_KEY` 常量及紧邻注释，值为 `"^(?:\\.?[-_a-zA-Z0-9][-._a-zA-Z0-9]*|\\.)$"`；对应 `Decision: 键校验常量`。
- [x] T2 `templates/api-resources/Core/_ConfigMap.tpl`：新增 `core.configMap` 主模板与 `core.configMap.entries` 辅助模板，并为每个 define 编写紧邻的中文整体契约注释，实现固定资源标识、metadata 完全委托 `definitions.objectMeta`、data/binaryData 条目解析、文件引用优先与回退、键校验、binaryData 最终 Base64 编码、immutable，以及 `binaryData`、`data`、`immutable`、`metadata` 的输出顺序；对应 `Decision: 资源标识与 metadata`、`Decision: data 与 binaryData 条目解析`、`Decision: Base64 编码`、`Decision: immutable 与输出`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小 Chart：最小输入仅 `name`、较完整有效输入（labels/annotations/namespace、`immutable: false`、data/binaryData）均渲染成功，并覆盖 `generateName` + 非空 labels 的共享名称行为；校验 `apiVersion: "v1"`、`kind: "ConfigMap"`、字段顺序、共享 ObjectMeta 默认值、data 原样和 binaryData Base64；对应 `Decision: 资源标识与 metadata`、`Decision: data 与 binaryData 条目解析`、`Decision: Base64 编码`、`Decision: immutable 与输出`。
- [x] V2 `/tmp/sd-kube-chart/` 最小 Chart：用真实 `base.fileRefs` 与 fixture 文件覆盖 `dataFileRefs` / `binaryDataFileRefs` 的优先、空对象、回退、路径逃逸、文件缺失、字段未命中和结果非对象，并确认文件引用值参与 binaryData Base64；对应 `Decision: data 与 binaryData 条目解析`、`Decision: Base64 编码`、`Decision: 键校验常量`。
- [x] V3 `/tmp/sd-kube-chart/` 最小 Chart：加载真实 `base.env`，覆盖键正则的合法与非法边界（`.`、`foo..bar`、`..foo`、`..`、`...`、空键、非法字符）；对应 `Decision: 键校验常量`。
- [x] V4 `/tmp/sd-kube-chart/` 最小 Chart：覆盖关键失败输入（无 name/fullname/generateName、metadata 字段类型非法、data/binaryData 非对象或值非 string、immutable 非布尔）均按预期中断；对应 `Decision: 资源标识与 metadata`、`Decision: data 与 binaryData 条目解析`、`Decision: immutable 与输出`。
