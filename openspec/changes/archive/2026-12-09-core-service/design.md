# core.service 顶层模板设计

## 技术目标

- capability：`core.service`
- artifact-type：library Chart 顶层资源模板（`templates/api-resources/Core/`）
- target：`templates/api-resources/Core/_Service.tpl` 内的 `core.service`

## 设计决策

### Decision: 入口归一化与调用形态共存

- requirements：`core.service 调用形态与归一化`
- choice：define 入口以 `get . "Context"` 读取 `.Context`；仅为 map 时以 `include "base.get" (list $context "service") | fromYaml` 读取，`base.isFromYamlError` 判错即中断，恢复结果非空时以 `set` 把 `mustMergeOverwrite (mustDeepCopy $context) $service` 写回根上下文的 `Context` 键；其余情况不做写入。
- rationale：`base.get` 已按「上下文自身 > `.Context`」取值，两种调用形态可共用同一取值链；使用 `base.get` 使 `.Context` 内的 `serviceAlias` 按项目别名规则参与读取（非空别名优先于 `service`），`fromYaml` 把非 map 输入统一收敛为 `base.isFromYamlError` 可识别的失败形态，避免先判真值再判类型时 `false`、`0`、`[]` 被静默跳过。写回 `.Context` 后 `definitions.objectMeta` 与 `core.serviceSpec` 均按同一份归一化上下文工作，与 draft 已确认的归一化语义一致。

### Decision: 合并隔离方向

- requirements：`core.service 调用形态与归一化`
- choice：只对合并目标使用 `mustDeepCopy`，再以 `mustMergeOverwrite` 让 `.Context.service` 作为覆盖方；读取侧由 `base.get` 返回独立副本，本模板不额外复制根上下文。
- rationale：规则要求合并前深拷贝不允许修改的来源，并让高优先级来源作为覆盖方；`mustMergeOverwrite` 只写目标，`.Values` 与 `.Context.service` 的来源对象保持只读。Helm v4.3.2 实测确认递归合并嵌套 map、标量覆盖、保留 `service` 子键且来源 map 未被修改。

### Decision: 资源身份与字段顺序

- requirements：`core.service 输出与 spec 委托`
- choice：define 内先把 `_rkind`、`_kind` 写为 `Service` 并移除 `_pkind`，最先输出固定 `apiVersion: "v1"` 与 `kind: "Service"`，随后按 `metadata`、`spec` 顺序输出。
- rationale：规则要求顶层资源模板最先输出固定头部且源码字段顺序与输出一致；有效身份取 `coalesce _pkind _kind`，委托 metadata 前必须移除用户数据中的 `_pkind`，否则资源身份判定被父级兼容键覆盖。`core.serviceAccount` 采用同构写法。

### Decision: metadata 与 spec 委托边界

- requirements：`core.service 输出与 spec 委托`
- choice：`metadata` 用 `include "definitions.objectMeta" . | fromYaml`，解析错误与非空分别以 `[core.service] metadata: ...` 中断后交 `base.field` 的 `base.map` 输出；`spec` 用 `include "core.serviceSpec" . | fromYaml`，以 `base.isFromYamlError` 判错、`empty` 判空，再交 `base.field` 的 `base.map` 输出。
- rationale：与 `_APIService.tpl` 的 spec 处理同构，空 map 不能作为合法 Service spec，必须按 draft 锁定的消息中断；`definitions.objectMeta` 的字段级失败由其自身收口，本模板只判定 YAML 恢复错误与非空。

## 依赖契约

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`consume`
- input：归一化后的上下文 map，含 `name`、`labels`、`annotations`、`namespace` 等 metadata 字段及 `_kind`、`_rkind`
- output：可嵌入 metadata 下的 ObjectMeta YAML 字段片段；名称缺失等非法入参由其自身中断
- ownership：字段来源选择、校验与渲染由依赖层负责；本模板只负责 YAML 恢复错误与非空判定

### Dependency: `core.serviceSpec`

- availability：`unavailable`
- source：无
- operation：`consume`
- input：归一化后的上下文 `.`
- output：非空 YAML map；空输出与非法 YAML 由调用方中断
- ownership：spec 字段渲染归该模板；本 change 只按 draft 锁定其名称与调用契约，不创建实现

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list [键名, 值, 渲染模板]`，本次传入 `metadata`、`spec` 与渲染模板 `base.map`
- output：YAML 键值对；值为空时不输出
- ownership：序列化、引号、枚举与类型渲染由依赖层负责；本模板只提供键、值与渲染模板

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：map
- output：YAML 字符串；非 map 类型中断
- ownership：类型门禁与序列化由依赖层负责

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list [上下文, 点分路径]`，本次为 `list $context "service"`，使用默认选项（别名启用、非必填、非空串放行）
- output：可由 `fromYaml` 解析的 YAML 字符串；路径缺失或为空时为空输出
- ownership：取值优先级、`<叶子>Alias` 识别、map 深拷贝与序列化由依赖层负责；本模板只负责解析结果与失败判定

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` 返回值
- output：布尔字符串 `"true"` / `"false"`
- ownership：只识别 Helm 的 `fromYaml` 错误形态，不解析错误内容

## 代码边界

### `templates/api-resources/Core/_Service.tpl`

- access：`write`
- operations：`add` 命名模板 `core.service`
- writable-scopes：`core.service` define 块及其紧邻整体契约注释

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`read`
- operations：`consume` 命名模板 `definitions.objectMeta`

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume` 命名模板 `base.field`

### `templates/base/_types.tpl`

- access：`read`
- operations：`consume` 命名模板 `base.map`

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume` 命名模板 `base.isFromYamlError`

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume` 命名模板 `base.get`

## 验证设计

- 最小有效：在 `/tmp/sd-kube-chart/` 最小 Chart 加载真实 `templates/base/`、`templates/api-resources/Definitions/_ObjectMeta.tpl` 与本模板，传入 `.` 且 `.Context` 直接承载服务字段（无 `service` 子键），断言 `apiVersion: v1`、`kind: Service`、`metadata.name` 与 fixture 回显的 `spec`。
- 较完整有效：`.Context` 含非空 `service` 子 map，断言同名标量覆盖、嵌套 map 递归合并、`service` 子键不进入输出。
- 别名优先：`.Context` 同时提供 `service` 与 `serviceAlias`，断言 `serviceAlias` 生效且优先于 `service`。
- 直接形态：上下文为服务字段 map 且无 `Context` 键，断言 fixture 回显与格式一相同的字段。
- 隔离：调用后原 `.Values` 中的 `.Context` 来源 map 未被修改。
- 关键失败：`.Context.service` 为 string 时以 `[core.service] Context.service: must be map type` 中断。
- 关键失败：fixture 返回空输出时以 `[core.service] spec: core.serviceSpec returned empty output` 中断。
- 关键失败：fixture 返回非法 YAML 时以 `[core.service] spec: core.serviceSpec returned invalid YAML` 中断。
- fixture 边界：`core.serviceSpec` 不在本 change 实现，验证以同名 fixture 替代，只证明 `core.service` 自身归一化、委托与失败分支，不代表真实依赖集成通过。
