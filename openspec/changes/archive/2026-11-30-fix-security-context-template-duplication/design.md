# 收束 container 与 securityContext struct 逻辑同构设计

## 技术目标

- capability：`base.structField`、`definitions.container`、`definitions.securityContext`、`definitions.podSecurityContext`
- artifact-type：Helm library Chart 命名模板
- target：`templates/base/_k8s.tpl`、`templates/api-resources/Definitions/_Container.tpl`、`templates/api-resources/Definitions/_SecurityContext.tpl`、`templates/api-resources/Definitions/_PodSecurityContext.tpl`

## 设计决策

### Decision: struct 数据处理下沉 base

- requirements：`NO SPEC DELTA`（受影响能力 `definitions.container`、`definitions.securityContext`、`definitions.podSecurityContext`）
- choice：在 `templates/base/_k8s.tpl` 新增 `base.structField`，入参 `dict "owner" ... "key" ... "define" ... "raw" ... "extra" ... "typeError" ...`；`owner`、`key`、`define` 必填，`raw`、`extra` 可选，`typeError` 缺省 `must be map type`。helper 依次完成 `raw` trim 与判空、`fromYaml` 解析、`base.isFromYamlError` 保护、空 map 跳过、`extra` 经 `mustDeepCopy` 后以 `mustMerge` 合并（注入值优先）、委托 `define`、子模板输出的 YAML 错误保护与非空数据判定；有有效数据时返回子模板输出的 YAML 文本，否则返回空字符串。失败消息固定为 `[<owner>] <key>: <typeError>` 与 `[<owner>] <key>: invalid YAML output from <define>`。helper 不调用 `base.field`，不输出字段。
- rationale：三份 struct helper 的 raw 解析、空 map 跳过、委托、YAML 错误保护与空输出判定逐行同构，差异只有 owner、类型错误文案和 `extra`；这些差异作为字符串与 map 入参传入，base 不感知 Container、SecurityContext 或 PodSecurityContext 的字段语义。

### Decision: 三个 struct helper 保留名称并只做适配与渲染

- requirements：`NO SPEC DELTA`（受影响能力 `definitions.container`、`definitions.securityContext`、`definitions.podSecurityContext`）
- choice：`definitions.container.struct`、`definitions.securityContext.struct`、`definitions.podSecurityContext.struct` 保持现有名称与入参；各自把固定 owner 传给 `base.structField`，`definitions.container.struct` 额外传 `extra` 与 `typeError` `must be object type`；返回的 YAML map 文本经 `fromYaml` 恢复，非空时以 `base.field` + `base.map` 输出原字段。三个 helper 的现有调用点与入参保持不变，`definitions.container` 内联的 `securityContext` 处理不在 writable scope 内。
- rationale：三个 helper 名称已属于发布契约；owner 前缀选择、`extra` 的使用与最终字段渲染按 draft 留在 Definitions 层，核心数据处理只在 base 保留一份。

### Decision: 保留现有失败消息文案

- requirements：`NO SPEC DELTA`（受影响能力 `definitions.container`、`definitions.securityContext`、`definitions.podSecurityContext`）
- choice：`base.structField` 的 `typeError` 入参分别保留 `definitions.container` 的 `must be object type` 与 `definitions.securityContext`、`definitions.podSecurityContext` 的 `must be map type`；子模板输出非法 YAML 时继续使用 `invalid YAML output from <define>`；消息前缀由各 helper 传入的 owner 决定。
- rationale：验收要求成功与失败场景输出和收束前一致；字段路径与消息文案必须由唯一 owner 唯一决定，不能因共用 helper 被统一改写。

## 依赖契约

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` 返回值。
- output：布尔字符串。
- ownership：`base.structField` 只消费判定结果，不解析错误内容；本 change 不修改该能力。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list [字段名, 已恢复的 map, "base.map"]`。
- output：单字段 YAML 片段；字段未生效时不输出。
- ownership：三个 `definitions.*.struct` helper 只在 `base.structField` 返回非空数据时调用；`base.structField` 不调用 `base.field`。

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：map。
- output：YAML map 文本；非 map 输入中断。
- ownership：由 `base.field` 按第三个参数解析调用；三个 struct helper 只传递 `"base.map"` 名称。

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list [上下文, 点分路径, 强制类型, 合并模式, 必填校验, 别名, 调试]`；现有 struct 调用点只使用前两项与默认值。
- output：可 `fromYaml` 解析的 YAML 字符串。
- ownership：三个 struct helper 的调用点继续负责取值、别名识别与来源优先级；本 change 只消费 `raw`，不修改 `base.get`。

### Dependency: `definitions.lifecycle`

- availability：`existing`
- source：`templates/api-resources/Definitions/_Lifecycle.tpl`
- operation：`consume`
- input：包含 `os`、`postStart`、`preStop`、`stopSignal` 的 Lifecycle 上下文 map。
- output：Lifecycle 字段片段；无有效内容时为空，`stopSignal` 与 Handler 非法时中断。
- ownership：`definitions.container.struct` 只转发调用方提供的 `extra` 并委托；Lifecycle 内部字段与 `os` 适用性由依赖模板负责。

### Dependency: `definitions.probe`

- availability：`existing`
- source：`templates/api-resources/Definitions/_Probe.tpl`
- operation：`consume`
- input：包含 Probe 字段的上下文 map。
- output：Probe 字段片段；无有效内容时为空，动作互斥或字段非法时中断。
- ownership：`definitions.container.struct` 只委托；Probe 内部字段与动作选择由依赖模板负责。

### Dependency: `definitions.resourceRequirements`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ResourceRequirements.tpl`
- operation：`consume`
- input：包含 `claims`、`limits`、`requests` 的上下文 map。
- output：ResourceRequirements 字段片段；全部字段无有效内容时为空，类型或值非法时中断。
- ownership：`definitions.container.struct` 只委托；资源键归一化与校验由依赖模板负责。

### Dependency: `definitions.appArmorProfile`

- availability：`existing`
- source：`templates/api-resources/Definitions/_AppArmorProfile.tpl`
- operation：`consume`
- input：包含 `localhostProfile`、`type` 的上下文 map。
- output：AppArmorProfile 字段片段；`type` 必填，模板恒有输出。
- ownership：`definitions.securityContext.struct` 与 `definitions.podSecurityContext.struct` 只委托；`type` 与 `localhostProfile` 规则由依赖模板负责。

### Dependency: `definitions.capabilities`

- availability：`existing`
- source：`templates/api-resources/Definitions/_Capabilities.tpl`
- operation：`consume`
- input：包含 `add`、`drop` 的上下文 map。
- output：Capabilities 字段片段；无有效内容时为空，数组或元素非法时中断。
- ownership：`definitions.securityContext.struct` 只委托；capability 列表归一化与校验由依赖模板负责。

### Dependency: `definitions.seLinuxOptions`

- availability：`existing`
- source：`templates/api-resources/Definitions/_SELinuxOptions.tpl`
- operation：`consume`
- input：包含 `level`、`role`、`type`、`user` 的上下文 map。
- output：SELinuxOptions 字段片段；全部字段无有效内容时为空。
- ownership：`definitions.securityContext.struct` 与 `definitions.podSecurityContext.struct` 只委托；字段归一化与输出由依赖模板负责。

### Dependency: `definitions.seccompProfile`

- availability：`existing`
- source：`templates/api-resources/Definitions/_SeccompProfile.tpl`
- operation：`consume`
- input：包含 `localhostProfile`、`type` 的上下文 map。
- output：SeccompProfile 字段片段；`type` 必填，模板恒有输出。
- ownership：`definitions.securityContext.struct` 与 `definitions.podSecurityContext.struct` 只委托；`type` 与 `localhostProfile` 规则由依赖模板负责。

### Dependency: `definitions.windowsSecurityContextOptions`

- availability：`existing`
- source：`templates/api-resources/Definitions/_WindowsSecurityContextOptions.tpl`
- operation：`consume`
- input：包含 `gmsaCredentialSpec`、`gmsaCredentialSpecName`、`hostProcess`、`runAsUserName` 的上下文 map。
- output：WindowsSecurityContextOptions 字段片段；全部字段无有效内容时为空。
- ownership：`definitions.securityContext.struct` 与 `definitions.podSecurityContext.struct` 只委托；字段归一化与输出由依赖模板负责。

## 代码边界

### `templates/base/_k8s.tpl`

- access：`write`
- operations：`add base.structField`
- writable-scopes：`base.structField` 及其紧邻中文契约注释

### `templates/api-resources/Definitions/_Container.tpl`

- access：`write`
- operations：`update definitions.container.struct`
- writable-scopes：`definitions.container.struct` 的契约注释、入参转发与字段渲染段

### `templates/api-resources/Definitions/_SecurityContext.tpl`

- access：`write`
- operations：`update definitions.securityContext.struct`
- writable-scopes：`definitions.securityContext.struct` 的契约注释、入参转发与字段渲染段

### `templates/api-resources/Definitions/_PodSecurityContext.tpl`

- access：`write`
- operations：`update definitions.podSecurityContext.struct`
- writable-scopes：`definitions.podSecurityContext.struct` 的契约注释、入参转发与字段渲染段

### `templates/api-resources/Core/_PodSpec.tpl`

- access：`read`
- operations：`consume core.podSpec 的 definitions.container 与 definitions.podSecurityContext 调用点`

### `templates/api-resources/Definitions/_Lifecycle.tpl`

- access：`read`
- operations：`consume definitions.lifecycle contract`

### `templates/api-resources/Definitions/_Probe.tpl`

- access：`read`
- operations：`consume definitions.probe contract`

### `templates/api-resources/Definitions/_ResourceRequirements.tpl`

- access：`read`
- operations：`consume definitions.resourceRequirements contract`

### `templates/api-resources/Definitions/_AppArmorProfile.tpl`

- access：`read`
- operations：`consume definitions.appArmorProfile contract`

### `templates/api-resources/Definitions/_Capabilities.tpl`

- access：`read`
- operations：`consume definitions.capabilities contract`

### `templates/api-resources/Definitions/_SELinuxOptions.tpl`

- access：`read`
- operations：`consume definitions.seLinuxOptions contract`

### `templates/api-resources/Definitions/_SeccompProfile.tpl`

- access：`read`
- operations：`consume definitions.seccompProfile contract`

### `templates/api-resources/Definitions/_WindowsSecurityContextOptions.tpl`

- access：`read`
- operations：`consume definitions.windowsSecurityContextOptions contract`

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume base.isFromYamlError contract`

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume base.field contract`

### `templates/base/_types.tpl`

- access：`read`
- operations：`consume base.map contract`

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume base.get contract`

## 验证设计

- 最小有效输入：在 `/tmp/sd-kube-chart/` 新建最小 application Chart，通过 `core.podSpec` 提供带 `name`、`image` 的 `containers`，每个 struct helper 至少覆盖一个字段（例如 `lifecycle`、`capabilities`、`podSecurityContext.seLinuxOptions`），执行 `helm template`；预期完整渲染。
- 较完整有效输入：container 覆盖 `lifecycle` 的 `extra` 注入与 `os` 相关输出、`extra` 同名键覆盖解析结果、三个 Probe、`resources`；`securityContext` 覆盖 `appArmorProfile`、`capabilities`、`seLinuxOptions`、`seccompProfile`、`windowsOptions`，`podSecurityContext` 覆盖四个委托字段，两者按 linux/windows 适用性分场景；补充空 map、`null` 与缺失字段，确认空结构跳过且输出与收束前一致。
- 关键失败输入：三个 helper 分别传入非 map 的 `raw`，断言消息为 `[definitions.container] <key>: must be object type`、`[definitions.securityContext] <key>: must be map type`、`[definitions.podSecurityContext] <key>: must be map type`。
- 子模板非法 YAML：在最小 Chart 中提供仅用于该分支的 fixture `define`，返回不可解析内容，断言 `[<owner>] <key>: invalid YAML output from <define>`；该 fixture 只证明 helper 自身的错误保护，不作为真实子模板集成证据。
- 真实依赖与 fixture：`base.*`、`definitions.*` 与 `core.podSpec` 均加载仓库真实实现；fixture 只用于无法由真实模板稳定触发的子模板非法 YAML 分支。
- 静态检查：`base.structField` 不调用 `base.field`、不出现 `definitions.` 引用；三个 struct helper 不再重复 raw 解析与子模板委托；include 图无回环，变更文件末尾单换行。
