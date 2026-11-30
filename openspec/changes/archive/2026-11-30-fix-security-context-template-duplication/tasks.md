# 收束 container 与 securityContext struct 逻辑同构任务

## 实施

- [x] T1 `templates/base/_k8s.tpl`：新增 `base.structField` 及紧邻中文契约注释；入参 `dict "owner" ... "key" ... "define" ... "raw" ... "extra" ... "typeError" ...`，`owner`、`key`、`define` 必填，`raw`、`extra` 可选，`typeError` 缺省 `must be map type`；完成 raw 解析、空 map 跳过、`extra` 深拷贝合并、子模板委托、YAML 错误保护与非空数据返回，失败消息保留 owner 前缀与字段路径；helper 不调用 `base.field`。对应 `Decision: struct 数据处理下沉 base`、`Decision: 保留现有失败消息文案`。
- [x] T2 `templates/api-resources/Definitions/_Container.tpl`：`definitions.container.struct` 改为向 `base.structField` 传 owner、`extra` 与 `typeError` `must be object type`，恢复返回数据并在非空时以 `base.field` + `base.map` 渲染；保留现有入参与调用点，同步契约注释。对应 `Decision: 三个 struct helper 保留名称并只做适配与渲染`、`Decision: 保留现有失败消息文案`。
- [x] T3 `templates/api-resources/Definitions/_SecurityContext.tpl`：`definitions.securityContext.struct` 改为向 `base.structField` 传 owner，恢复返回数据并在非空时以 `base.field` + `base.map` 渲染；保留现有入参与调用点，同步契约注释。对应 `Decision: 三个 struct helper 保留名称并只做适配与渲染`、`Decision: 保留现有失败消息文案`。
- [x] T4 `templates/api-resources/Definitions/_PodSecurityContext.tpl`：`definitions.podSecurityContext.struct` 改为向 `base.structField` 传 owner，恢复返回数据并在非空时以 `base.field` + `base.map` 渲染；保留现有入参与调用点，同步契约注释。对应 `Decision: 三个 struct helper 保留名称并只做适配与渲染`、`Decision: 保留现有失败消息文案`。

## 验证

- [x] V1 成功场景：在 `/tmp/sd-kube-chart/` 新建最小 application Chart，加载仓库真实 `base.*`、`definitions.*` 与 `core.podSpec`，覆盖 container 的 `lifecycle`（含 `extra` 注入与同名键覆盖）、`livenessProbe`、`readinessProbe`、`resources`、`startupProbe`，`securityContext` 与 `podSecurityContext` 的委托字段（按 linux/windows 适用性分场景），以及空 map、`null` 与缺失字段；预期输出与收束前一致，空结构不输出字段。
- [x] V2 失败场景：在同一最小 Chart 中分别向三个 helper 传入非 map 的 `raw`；预期分别以 `[definitions.container] <key>: must be object type`、`[definitions.securityContext] <key>: must be map type`、`[definitions.podSecurityContext] <key>: must be map type` 中断。
- [x] V3 子模板非法 YAML：在同一最小 Chart 中提供仅用于该分支的 fixture `define` 返回不可解析内容，调用 `base.structField`；预期以 `[<owner>] <key>: invalid YAML output from <define>` 中断；该 fixture 只证明 helper 自身错误保护，不作为真实依赖集成证据。
- [x] V4 静态检查：确认 `base.structField` 不调用 `base.field`、不含 `definitions.` 引用，三个 struct helper 不再重复 raw 解析与子模板委托，include 图无回环，变更文件无冲突标记、行尾空白且末尾单换行。
- [x] V5 `core.podSpec` 端到端：在同一最小 Chart 中通过 `core.podSpec` 注入 `containers` 与 Pod `securityContext`，覆盖三个 helper 的字段，执行 `helm template`；预期完整渲染且无新增失败。
