# 修复 gateway-api.routing.udpRoute 约束问题任务

## 实施

- [x] T1 `templates/base/_env.tpl`：删除未使用的 `GATEWAY.UDP_ROUTE.DEFAULT_GATEWAYS`、`GATEWAY.PORT` 与 `GATEWAY.WEIGHT` 常量及对应注释。
- [x] T2 `templates/base/_get.tpl`：为 `base.get` 增加非空 `mergeMode` 合法集合校验，并在 list 合并分支对低优先级来源使用 `mustDeepCopy`。
- [x] T3 `templates/base/_scalar.tpl`：将 `base.normalize.numbers` slice 分支的 `append` 改为 `mustAppend`。
- [x] T4 `templates/base/_types.tpl`：将 `base.int` 的前导零内联正则替换为 `TYPES.ZERO` 常量并保持结果 `trim`。
- [x] T5 `templates/base/_k8s.tpl`：修正 `base.helmLabels`、`base.labels` 契约注释及 `base.rfc` 示例中的 `1123sub` 模式。
- [x] T6 `templates/extensions/gateway-api/Definitions/_ParentReference.tpl`：改为 `extensions.gateway-api.definitions.parentReference`，移除未使用 `_rkind` 参数，端口校验改用 `base.port` 并同步失败前缀与示例。
- [x] T7 `templates/extensions/gateway-api/Definitions/_BackendRef.tpl`：改为 `extensions.gateway-api.definitions.backendRef`，移除未使用 `_rkind` 参数，端口改用 `base.port`、权重改用 `base.int.range` 并同步失败前缀与示例。
- [x] T8 `templates/extensions/gateway-api/_UDPRouteSpec.tpl`：从旧路径迁移并改为 `extensions.gateway-api.udpRouteSpec`，移除 `_rkind` 与手工字段拼接，使用 `base.field` 正常渲染 parentRefs/rules，规则对象仅保留归一化后的 name 与 backendRefs，按未设置处理空 parentRefs，默认网关仅保留 `base.string.enum` 与允许值校验。
- [x] T9 `templates/extensions/gateway-api/Routing/_UDPRouteSpec.tpl`：移除已迁移的旧文件。
- [x] T10 `templates/extensions/gateway-api/_UDPRoute.tpl`：从旧路径迁移并改为 `extensions.gateway-api.udpRoute`，原地设置 `_kind`/`_rkind`、移除 `_pkind`，metadata 与 spec 经解析错误及空输出校验后使用 `base.field` 渲染。
- [x] T11 `templates/extensions/gateway-api/Routing/_UDPRoute.tpl`：移除已迁移的旧文件。
- [x] T12 `examples/UDPRoute.yaml`：将模板名称引用更新为 `extensions.gateway-api.udpRoute`。

## 验证

- [x] V1 `最小 application Chart 合法渲染`：加载仓库真实 `templates/`，通过 `extensions.gateway-api.udpRoute` 渲染 `examples/UDPRoute.yaml` 的字符串简写与原生数组示例，预期输出完整 UDPRoute YAML；旧模板名调用失败。
- [x] V2 `最小 application Chart 字段与失败边界`：覆盖 parentRefs 空值省略、选择组合去重与冲突、useDefaultGateways 枚举归一化、port/weight 边界、rules/backendRefs 类型与数量、Service 端口缺失、非法引用及元数据/规格缺失；预期成功场景结构正确、失败场景匹配原因。
- [x] V3 `最小 application Chart 基础能力回归`：验证 `base.get` 非法 mergeMode 立即中断并列出合法值、合法合并结果隔离、`base.int` 前导零折叠、`base.normalize.numbers` 列表归一化、`base.labels`/`base.helmLabels` 输出与 `base.rfc` 1123sub 示例；真实模板加载，不使用 fixture 替代被验证模板。
