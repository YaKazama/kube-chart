# 核心能力：ServiceAccount 任务

## 实施

- [x] T1 `templates/api-resources/Core/_ServiceAccount.tpl`：新建文件，在 `writable-scopes` 内 `add` 紧邻 `define` 之前的中文整体契约注释与 `define "core.serviceAccount"` 骨架，完成 `_rkind`/`_kind` 写入与 `_pkind` 移除；对应 `Decision: 目标文件与命名模板归属`、`Decision: 资源身份写入与 metadata 上下文`。
- [x] T2 `templates/api-resources/Core/_ServiceAccount.tpl`：在 `writable-scopes` 内 `add` `automountServiceAccountToken` 与 `imagePullSecrets` 的字段注释和处理闭环，含 `imagePullSecrets` 逐元素归一化、空结果丢弃、`mustUniq` 去重与 `base.field` 渲染；对应 `Decision: 固定头部与字段顺序`、`Decision: automountServiceAccountToken 归一化与渲染`、`Decision: imagePullSecrets 逐元素归一化与结果回收`。
- [x] T3 `templates/api-resources/Core/_ServiceAccount.tpl`：在 `writable-scopes` 内 `add` `metadata` 的字段注释和处理闭环，含 `definitions.objectMeta` 委托、YAML 错误保护、`name` 必填校验与 `base.field` 渲染，并按固定顺序输出 `apiVersion`、`kind`；对应 `Decision: metadata 回收与 name 必填`、`Decision: 失败消息归属`。
- [x] T4 `openspec/rules/helm-templates.md`：在 `writable-scopes` 内 `update` 字段顺序约束条目，要求顶层资源模板先渲染固定 `apiVersion`、`kind` 头部，其后按官方字段表逐字段闭环，且源码字段顺序必须与输出顺序一致；对应 `Decision: 字段顺序工程规则沉淀`。
- [x] T5 `openspec/references/template-snippets.md`：在 `writable-scopes` 内 `update` 字段闭环条目，补齐固定头部先渲染与「源码顺序即输出顺序」的实现序列；对应 `Decision: 字段顺序工程规则沉淀`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小 Chart（加载真实 `base`、`definitions` 与本次模板）：仅提供 `name`，确认输出以 `apiVersion: "v1"`、`kind: "ServiceAccount"` 开头，随后为 `metadata`，且不含 `automountServiceAccountToken`、`imagePullSecrets`、`secrets`。
- [x] V2 `/tmp/sd-kube-chart/` 最小 Chart：`automountServiceAccountToken: false` 时输出该字段；缺失或空字符串时不输出；`labels`、`annotations`、`namespace` 按 `definitions.objectMeta` 输出，字段顺序符合规格。
- [x] V3 `/tmp/sd-kube-chart/` 最小 Chart：`imagePullSecrets` 分别为 string array、原生 array、混合元素，确认三组输出一致；含重复引用与空引用时去重去空；全部丢弃时不输出该字段。
- [x] V4 `/tmp/sd-kube-chart/` 最小 Chart：仅 `generateName` 时渲染中断（`labels` 为空时由 `base.name` 中断，`labels` 非空时包含 `[core.serviceAccount] metadata`）；`imagePullSecrets` 为 map 或标量、元素为数字或布尔时中断并包含 `[core.serviceAccount] imagePullSecrets`；引用名称非法时中断并保留 `[base.rfc]` 前缀。
- [x] V5 `/tmp/sd-kube-chart/` 最小 Chart：`automountServiceAccountToken` 取非布尔文本时渲染中断并保留 `[base.bool]` 前缀；输入包含 `secrets` 时渲染成功且输出不含该字段。
