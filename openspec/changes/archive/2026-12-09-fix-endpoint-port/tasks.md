# 迁移 endpointPort 到 old 结构层任务

## 实施

- [x] T1 `templates/api-resources/Old/_EndpointPort.tpl`：新增 `old.endpointPort`，内容等值迁移现 `_EndpointPort.tpl`，契约注释、示例与字段注释改用 `old.endpointPort`，3 处自身失败前缀改为 `[old.endpointPort]`；对应 `Decision: endpointPort 归入 Old 目录`。
- [x] T2 `templates/api-resources/Definitions/_EndpointPort.tpl`：删除旧文件；对应 `Decision: endpointPort 归入 Old 目录`。
- [x] T3 `templates/api-resources/Definitions/_EndpointSubset.tpl`：`ports` 的 `definitions.endpointSubset.array` 调用 `"define"` 参数改为 `old.endpointPort`，并同步 3 处注释中的端口校验归属引用；对应 `Decision: 调用方改指 old.endpointPort`。
- [x] T4 `openspec/rules/helm-templates.md`：依赖域表格的 Kubernetes 行加入 `api-resources/Old`，把「分层与依赖」改为一级目录平级互调、`base` 只被调用的模型，命名空间增加 `old.<能力>`，目录条目登记 `Old` 的目录名与成员判据；对应 `Decision: Old 目录规则化`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` fixture：调用 `old.endpointPort` 仅传 `port: 80`，预期只输出 `port: 80`。
- [x] V2 `/tmp/sd-kube-chart/` fixture：传全部字段且 `protocol: tcp`，预期按 `appProtocol`、`name`、`port`、`protocol` 顺序输出且协议为 `TCP`；另以 `definitions.endpointSubset` 的 `ports` 混合字符串简写与 map，预期输出与迁移前一致。
- [x] V3 `/tmp/sd-kube-chart/` fixture：分别以缺少 `port`、`port` 为空白字符串、`port` 越界、`protocol` 非法、`name` 非法、`appProtocol` 非法触发中断，预期前缀依次为 `[base.get]`、`[old.endpointPort]`、`[base.port]`、`[base.string.enum]`、`[base.rfc]`、`[old.endpointPort]`。
- [x] V4 `/tmp/sd-kube-chart/` fixture：以 `definitions.endpointPort` 调用，预期渲染中断（命名模板未定义）。
