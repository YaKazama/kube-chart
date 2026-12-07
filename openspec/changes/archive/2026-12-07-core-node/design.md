# core.node 设计

## 技术目标

- capability：`core.node`
- artifact-type：Kubernetes `core/v1` Node 命名模板
- target：`templates/api-resources/Core/_Node.tpl` 中的 `core.node`

## 设计决策

### Decision: 固定 Node 资源封装

- requirements：`Node 资源输出`
- choice：新增 `core.node`，在当前可写 map 上下文中设置 `_kind` 与 `_rkind` 为 `Node`，移除 `_pkind`，按 `apiVersion`、`kind`、`metadata`、`spec` 顺序输出固定资源封装。
- rationale：遵循本 change 规格和本地 Kubernetes v1.36 API 字段顺序；资源模板只输出单个 Node，不处理 `status`。

### Decision: 委托并收口 Node metadata

- requirements：`Node 元数据范围`
- choice：将当前上下文传给 `definitions.objectMeta`，恢复并检查其 YAML 结果，移除返回 map 中的 `namespace`，再通过 `base.field` 输出 `metadata`。
- rationale：复用现有 ObjectMeta 能力；Node 是集群级资源，现有共享模板对未列入排除项的资源会产生默认 namespace，资源层移除该字段即可满足当前 Node 输出契约，不改变共享模板行为。

### Decision: 透传 NodeSpec 委托

- requirements：`NodeSpec 上下文委托`
- choice：以当前上下文 `.` 调用 `core.nodeSpec`，恢复并检查其 YAML 结果，再通过 `base.field` 输出 `spec`；本 change 不创建 `core.nodeSpec`。
- rationale：保持用户指定的上下文透传和子模板名称边界。

## 依赖契约

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`consume`
- input：当前 Node 上下文 map，包含 `_kind: Node`、`_rkind: Node`，以及 metadata 相关用户字段。
- output：可由 `fromYaml` 恢复的 metadata map；非法 YAML 或空结果由调用方中断，返回 map 中的 `namespace` 由本层移除。
- ownership：依赖负责 ObjectMeta 字段取值、名称、标签、注解和类型校验；本层负责 Node 身份控制键、集群级 namespace 过滤和 metadata 外层输出。

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` 返回值。
- output：表示解析错误的布尔字符串。
- ownership：依赖识别 Helm YAML 错误形态；本层根据结果生成 `[core.node]` 字段错误。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`["metadata", map, "base.map"]` 或 `["spec", map, "base.map"]`。
- output：可嵌入资源 YAML 的字段片段。
- ownership：依赖负责字段格式和缩进；本层决定字段顺序及何时输出。

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：已恢复的 metadata 或 NodeSpec map。
- output：归一化后的 YAML map 字符串；类型不匹配时中断。
- ownership：依赖负责 map 类型门禁和序列化；本层负责上游 YAML 恢复及错误边界。

### Dependency: `core.nodeSpec`

- availability：`unavailable`
- source：无
- operation：`consume`
- input：当前上下文 `.`，保持调用方 map 及其业务字段可见。
- output：可由 `fromYaml` 恢复的 NodeSpec map；非法 YAML 或空结果由本层中断。
- ownership：该子模板负责 NodeSpec 字段；本 change 只负责按名称调用、错误收口和 `spec` 外层输出，不创建其定义。

## 代码边界

### `templates/api-resources/Core/_Node.tpl`

- access：`write`
- operations：新增 `core.node` 命名模板及其契约注释。
- writable-scopes：`core.node` define 块及其紧邻的整体契约注释。

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`read`
- operations：读取 `definitions.objectMeta` 的输入和返回边界。

### `templates/base/_convert.tpl`

- access：`read`
- operations：读取 `base.isFromYamlError` 的错误识别边界。

### `templates/base/_field.tpl`

- access：`read`
- operations：读取 `base.field` 的 map 字段渲染边界。

### `templates/base/_types.tpl`

- access：`read`
- operations：读取 `base.map` 的类型和序列化边界。

## 验证设计

- 在 `/tmp/sd-kube-chart/` 新建最小 application Chart，加载当前 Node 模板及其真实 `definitions.objectMeta`、`base.isFromYamlError`、`base.field`、`base.map` 依赖，并仅为不可用的 `core.nodeSpec` 提供 fixture。
- 最小有效场景提供 Node 名称，fixture 返回有效 NodeSpec map；`helm template` 结果应按 `apiVersion`、`kind`、`metadata`、`spec` 顺序输出。
- 较完整有效场景同时提供标签、注解、输入 namespace、输入 `status` 与覆盖用 `apiVersion`、`kind`；结果应固定为 Node、无 `metadata.namespace` 和 `status`，且 fixture 能读取透传上下文。
- 关键失败场景让 `core.nodeSpec` fixture 返回非法 YAML 或空 map；渲染应以 `[core.node] spec` 前缀失败。另以替代 metadata fixture 返回非法 YAML，验证 `[core.node] metadata` 错误收口。
