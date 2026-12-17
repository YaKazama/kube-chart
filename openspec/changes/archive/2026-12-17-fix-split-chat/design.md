# 收束正则分隔符为逗号或空格设计

## 技术目标

- capability：`base.env`
- artifact-type：`Helm library template`
- target：`templates/base/_env.tpl`

- capability：`definitions.capabilities`
- artifact-type：`Helm library template`
- target：`templates/api-resources/Definitions/_Capabilities.tpl`

- capability：`definitions.endpointSubset`
- artifact-type：`Helm library template`
- target：`templates/api-resources/Definitions/_EndpointSubset.tpl`

- capability：`definitions.endpoint`
- artifact-type：`Helm library template`
- target：`templates/api-resources/Definitions/_Endpoint.tpl`

- capability：`core.persistentVolumeSpec`
- artifact-type：`Helm library template`
- target：`templates/api-resources/Core/_PersistentVolumeSpec.tpl`

## 设计决策

### Decision: A 族分隔符字符类拼写统一

- requirements：`A 族简写分隔符拼写统一`
- choice：同时含逗号与空白的正负字符类统一为逗号在前（`[,\s]` / `[^,\s]`），覆盖 `ENDPOINT_ADDRESS` 外层与其余 A 族常量（清单见 writable-scopes）。
- rationale：字符类顺序不改变正则语言；统一后消除拼写漂移，行为完全等价。

### Decision: ENDPOINT_ADDRESS target 改为紧凑引用格式

- requirements：`ENDPOINT_ADDRESS target 紧凑引用格式`
- choice：target 内改为 `[apiVersion][:kind][:namespace][/name]` 紧凑段，后接 uid、resourceVersion、fieldPath 三段 `(?:\s*,\s*|\s+)` 逐槽位；捕获组 `$4-$10` 依次为 apiVersion、kind、namespace、name、uid、resourceVersion、fieldPath。
- rationale：紧凑段可直接表达 group/version 与 name，尾段逐槽位仍保留空占位能力。

### Decision: ENDPOINT_ADDRESS 消费方解析顺序同步

- requirements：`ENDPOINT_ADDRESS target 紧凑引用格式`
- choice：`_EndpointSubset.tpl`、`_Endpoint.tpl`、`_PersistentVolumeSpec.tpl` 的字段映射列表改为 apiVersion、kind、namespace、name、uid、resourceVersion、fieldPath，失败消息与契约注释同步为该格式。
- rationale：捕获组语义变化后，消费方必须按新顺序取组，否则字段错位。

### Decision: SCALING_RULES 分隔符收窄

- requirements：`SCALING_RULES 分隔符收窄`
- choice：分隔类 `[\s,;]+`/`[\s,;]*` 与 token 负类 `[^\s,;]+`/`[^\s,;()]+` 中的 `;` 全部移除并统一 `[,\s]` 顺序；同步更新该常量注释。
- rationale：分号为全库孤例；分号分隔输入在 mustRegexMatch 守卫失败，token 内嵌分号由下游枚举与 Quantity 校验精确中断。

### Decision: SPACE_COMMA_SEMICOLON 移除与 capabilities 切换

- requirements：`capabilities 列表分隔符收窄`
- choice：删除 `SPLIT.SPACE_COMMA_SEMICOLON` 常量；`_Capabilities.tpl` 的 base.slice.cleanup 拆分参数改用 `SPLIT.SPACE_COMMA`，同步更新契约注释拆分行。
- rationale：收窄后分号无剩余消费者；删除未引用条目遵循 _env.tpl 既有清理规则。

## 依赖契约

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`update`
- input：任意占位值，不读取其内容
- output：可由 fromYaml 解析的常量 Map；变更后 `SPLIT` 仅含 ALL、COMMA、SPACE_COMMA、SPACE 四键
- ownership：本 change 负责常量值与常量注释的正确性；消费方负责使用常量完成自身校验与报错

### Dependency: `base.slice.cleanup`

- availability：`existing`
- source：`templates/base/_collection.tpl`
- operation：`consume`
- input：list [数据, 拆分正则]；本次调用拆分正则固定传 `SPLIT.SPACE_COMMA`，其余参数省略
- output：YAML string array；失败消息使用其自身前缀
- ownership：cleanup 负责拆分、空项移除与去重；definitions.capabilities 负责名称正则校验与大写归一

### Dependency: `definitions.objectReference`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectReference.tpl`
- operation：`consume`
- input：包含 apiVersion、fieldPath、kind、name、namespace、resourceVersion、uid 的字段 map，全部可选
- output：ObjectReference YAML 字段片段；全部为空时为空字符串
- ownership：本 change 只决定 targetRef、claimRef string 解析出的字段值；字段渲染与顺序由 definitions.objectReference 负责

## 代码边界

### `templates/base/_env.tpl`

- access：`write`
- operations：`update`
- writable-scopes：`SPLIT.SPACE_COMMA_SEMICOLON` 条目（删除）；`K8S.ENDPOINT_ADDRESS`；`K8S.CONTAINER_RESTART_RULE`；`K8S.GRPC_ACTION`；`K8S.HORIZONTAL_POD_AUTOSCALER.SCALING_RULES` 及其注释行；`K8S.HORIZONTAL_POD_AUTOSCALER.SCALING_POLICY`、`METRIC_TARGET`、`METRIC_SPEC_RESOURCE`、`METRIC_SPEC_CONTAINER_RESOURCE`；`K8S.VOLUME.KEY_TO_PATH_SOURCE`、`KEY_TO_PATH_ITEM`、`CSI`、`DOWNWARD_API_FIELD_ITEM`、`DOWNWARD_API_RESOURCE_ITEM`；`K8S.SELECTOR.NODE_TERM_VALUES_FOR_APPS`；`APPS.DAEMON_SET.UPDATE_STRATEGY`、`APPS.DEPLOYMENT.STRATEGY`、`APPS.STATEFUL_SET.UPDATE_STRATEGY`、`APPS.STATEFUL_SET.PERSISTENT_VOLUME_CLAIM_RETENTION_POLICY`

### `templates/api-resources/Definitions/_Capabilities.tpl`

- access：`write`
- operations：`update`
- writable-scopes：契约注释「按分号、逗号或空白拆分」行为描述；`base.slice.cleanup` 调用的拆分常量参数

### `templates/api-resources/Definitions/_EndpointSubset.tpl`

- access：`write`
- operations：`update`
- writable-scopes：`definitions.endpointSubset.normalize` 中 target 捕获变量 `$4-$7` 映射、地址格式失败消息、契约注释捕获顺序描述与示例值

### `templates/api-resources/Definitions/_Endpoint.tpl`

- access：`write`
- operations：`update`
- writable-scopes：`targetRef` string 解析字段顺序列表、格式失败消息与契约注释

### `templates/api-resources/Core/_PersistentVolumeSpec.tpl`

- access：`write`
- operations：`update`
- writable-scopes：`claimRef` string 解析字段顺序列表、格式失败消息与契约注释

## 验证设计

- 最小有效：kube-chart 根目录 `helm lint` 通过。
- 较完整有效：`/tmp/sd-kube-chart/` 最小 application Chart 加载本 chart 真实模板执行 `helm template`——Endpoints subsets address 的 ENDPOINT_ADDRESS 新格式（紧凑段、部分省略、`apps/v1`、尾段逗号/空白分隔）与空占位场景；Endpoint `targetRef` 与 PersistentVolumeSpec `claimRef` 的新格式解析渲染；HPA behavior 简写的 SCALING_RULES 逗号/空格分隔渲染；securityContext capabilities 的逗号/空格分隔渲染；拼写统一常量抽查（METRIC_TARGET 经 HPA metrics、DEPLOYMENT.STRATEGY 经 Deployment strategy）行为不变。
- 关键失败：ENDPOINT_ADDRESS 超长尾段或 `/` 尾随空段匹配失败；SCALING_RULES 分号分隔中断并报 does not match 错误，token 内嵌分号由枚举或 Quantity 校验中断；capabilities 含分号元素中断并报非法名称错误。
- 依赖边界：全部场景使用本 chart 真实模板，无同名 fixture 替代；最小 application Chart 仅负责组装与触发渲染。
