# 收束 ConfigMap/Secret items 与 Probe/Lifecycle 动作解析任务

## 实施

- [x] T1 `templates/api-resources/Definitions/_KeyToPath.tpl`：新增 `definitions.keyToPath.item` 及紧邻中文契约注释；入参 `list [element, owner]`，完成 string `<key> <path> [mode]` 归一化、map 透传、`definitions.keyToPath` 委托与 YAML 错误保护，返回 YAML map 或空字符串，不输出字段。对应 `Decision: items 元素归一化下沉 KeyToPath`。
- [x] T2 `templates/api-resources/Definitions/_ConfigMapVolumeSource.tpl`：`definitions.configMapVolumeSource` 的 items 段改用 `definitions.keyToPath.item`，以 `fromYaml` 恢复并排除 YAML 解析错误，保留空白 string 跳过与空结果中断，最终仍由 `base.field` 渲染 items；同步契约注释。对应 `Decision: ConfigMap/Secret 保留差异并渲染`。
- [x] T3 `templates/api-resources/Definitions/_SecretVolumeSource.tpl`：`definitions.secretVolumeSource` 的 items 段改用 `definitions.keyToPath.item`，以 `fromYaml` 恢复并排除 YAML 解析错误，保留空白 string 跳过、空结果剔除与 `mustUniq`，最终仍由 `base.field` 渲染 items；同步契约注释。对应 `Decision: ConfigMap/Secret 保留差异并渲染`。
- [x] T4 `templates/api-resources/Definitions/_HTTPGetAction.tpl`：新增 `definitions.httpGetAction.fromString` 及紧邻中文契约注释；入参 `list [value, owner]`，完成非 string 中断、`K8S.LIFECYCLE_HANDLER.HTTP_GET` 匹配、scheme/host/port/path/headers 提取，返回 YAML map，不输出字段。对应 `Decision: httpGet 字符串解析下沉 HTTPGetAction`。
- [x] T5 `templates/api-resources/Definitions/_TCPSocketAction.tpl`：新增 `definitions.tcpSocketAction.fromString` 及紧邻中文契约注释；入参 `list [value, owner]`，完成非 string 中断、`K8S.LIFECYCLE_HANDLER.TCP_SOCKET` 匹配、host/port 提取，返回 YAML map，不输出字段。对应 `Decision: tcpSocket 字符串解析下沉 TCPSocketAction`。
- [x] T6 `templates/api-resources/Definitions/_Probe.tpl`：`definitions.probe` 的 httpGet/tcpSocket string 分支改用对应 `fromString` helper，`fromYaml` 恢复并排除 YAML 解析错误后继续委托原动作模板；删除重复解析代码并同步契约注释。对应 `Decision: Probe/Lifecycle 保留动作选择并委托`。
- [x] T7 `templates/api-resources/Definitions/_LifecycleHandler.tpl`：`definitions.lifecycleHandler` 的 httpGet/tcpSocket string 分支改用对应 `fromString` helper，`fromYaml` 恢复并排除 YAML 解析错误后继续委托原动作模板；删除顶层 `$const` 与重复解析代码并同步契约注释。对应 `Decision: Probe/Lifecycle 保留动作选择并委托`。

## 验证

- [x] V1 `items`：在 `/tmp/sd-kube-chart/` 新建最小 application Chart，加载仓库真实 `base.*` 与 `definitions.*`，覆盖 ConfigMap/Secret 的 string、map、混合 items、空白元素、Secret 重复项、非法 string 格式、非 string/map 元素、ConfigMap 空子输出；预期输出与失败消息前缀均与收束前一致。
- [x] V2 `probe` / `lifecycleHandler`：在同一最小 Chart 中覆盖两者的 httpGet/tcpSocket 原生 map 与字符串简写、headers、scheme/host/port/path 捕获、非 string、格式不匹配、动作缺失/多选；预期输出与失败消息前缀均与收束前一致。
- [x] V3 静态检查：确认新增 helper 不调用 `base.field`、httpGet/tcpSocket/items 字符串解析各只剩一份、include 图无回环、变更文件无冲突标记/行尾空白且末尾单换行。
- [x] V4 `core.podSpec` 端到端：在同一最小 Chart 中注入 `containers`（含 livenessProbe 与 lifecycle）及 `volumes`（含 configMap/secret items），执行 `helm template`；预期完整渲染且无新增失败。
