# core.service 顶层模板任务

## 实施

- [x] T1 `templates/api-resources/Core/_Service.tpl`：新增 `core.service` define，含整体契约注释、`Service` 身份键写入与 `_pkind` 移除、固定 `apiVersion`/`kind` 头部、`.Context.service` 覆盖合并、`metadata` 与 `spec` 委托及失败消息；对应 `入口归一化与调用形态共存`、`合并隔离方向`、`资源身份与字段顺序`、`metadata 与 spec 委托边界`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/core-service-verify`：格式一（`.Context` 直接承载服务字段）输出固定头部、`metadata` 与 fixture 回显的 `spec`。
- [x] V2 同上：`.Context.service` 覆盖合并，断言标量覆盖、嵌套 map 递归合并、`service` 子键不进入输出。
- [x] V3 同上：直接传服务字段 map，断言 fixture 回显与格式一一致。
- [x] V4 同上：调用后原 `.Values` 来源 map 未被修改。
- [x] V5 同上：`.Context.service` 非 map 时以 `[core.service] Context.service: must be map type` 中断。
- [x] V6 同上：fixture 空输出时以 `[core.service] spec: core.serviceSpec returned empty output` 中断。
- [x] V7 同上：fixture 非法 YAML 时以 `[core.service] spec: core.serviceSpec returned invalid YAML` 中断。
- [x] V8 同上：`.Context` 同时提供 `service` 与 `serviceAlias` 时，`serviceAlias` 优先参与合并。
