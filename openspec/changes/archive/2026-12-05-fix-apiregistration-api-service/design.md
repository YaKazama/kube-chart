# APIService 点号名称与标签校验设计

## 技术目标

- capability：`base.env`、`base.name`、`base.labels`；稳定样例的行为描述
- artifact-type：Helm 命名模板、正则常量与值文件样例（library Chart）
- target：`templates/base/_k8s.tpl`、`templates/base/_env.tpl`、`examples/APIService.yaml`、`examples/Deployment.yaml`、`examples/DaemonSet.yaml`、`examples/ReplicaSet.yaml`、`examples/StatefulSet.yaml`

## 设计决策

### Decision: 标签值正则常量

- requirements：`名称的 label 模式`
- choice：在 `templates/base/_env.tpl` 的 `RFC` 段新增 `LABEL_VALUE`，值为 `^([a-zA-Z0-9]([-a-zA-Z0-9_.]{0,61}[a-zA-Z0-9])?)?$`。
- rationale：正则契约要求固定校验正则统一定义在 `base.env`；该表达式与 Kubernetes `content.IsLabelValue` 的 `labelValueFmt` 一致：允许空串、≤ 63 字符、首尾字母数字、中间允许 `-`、`_`、`.`。表达式自身已含分段长度约束，实测 63 通过、64 不通过，因此判定不需要额外长度校验。

### Decision: APIService 名称正则收窄

- requirements：`APIService 名称至少包含一个点号`
- choice：将 `RFC.APISERVICE` 改为 `^[a-z0-9]([-a-z0-9]{0,61}[a-z0-9])?\.([a-z0-9]([-a-z0-9]{0,61}[a-z0-9])?(\.[a-z0-9]([-a-z0-9]{0,61}[a-z0-9])?)*)?$`。
- rationale：`ValidateAPIService` 以 `spec.version + "." + spec.group` 生成期望名称，故名称至少含一个点号；`group` 为空时仅允许 `version` 为 `v1`，对应核心组形态 `v1.`。第一段后强制 `\.` 使 `v1beta1` 失败，第二段可选使 `v1.` 成立；总长仍由 `base.name` 的 253 校验兜底。

### Decision: label 模式以空串表达不匹配

- requirements：`名称的 label 模式`
- choice：在 `base.name` 的 mode 分派新增 `label` 分支，读取 `RFC.LABEL_VALUE`、`modeLabel` 为 `LABEL_VALUE`、不设 `maxLen`；正则不匹配时把 `$name` 置为空串而不 `fail`，其余模式保持既有 `fail` 与失败消息。未知 mode 消息的合法集合追加 `label`。
- rationale：`base.labels` 需要的降级语义是「不中断、只省略」，而 `base.name` 其余模式在失败时中断。以空串作为唯一的不匹配信号，可让 `base.labels` 用单个 `if` 判定；名称取值优先级、标准化与正则校验仍只有 `base.name` 一处实现，不复制到 `base.labels`。`RFC.LABEL_VALUE` 自身已含分段长度约束，实测 63 通过、64 不通过，无需额外长度校验，故 `label` 分支不设 `maxLen`。

### Decision: 默认 name 标签单次派生

- requirements：`默认 name 标签派生与降级`
- choice：`base.labels` 删除 `justNameLabel` 分支的直接 `set "name"` 与末尾兜底分支的 `include "base.name" .`，改为末尾在 `if empty $labels` 内单次调用 `include "base.name" (list . "label")`；返回值非空时 `set $labels "name"`，为空时不写入。判定入口保持既有 `if empty $labels`，因此已合入 Helm 标准标签的集合不会再派生 `name`。
- rationale：合并两处派生可保证 `justNameLabel` 与兜底分支行为一致且名称只解析一次。改造后 `base.labels` 不需要任何模式控制键，`definitions.objectMeta` 无需注入或清理，也不存在控制键进入输出或影响后续渲染的泄漏面。

### Decision: 不引入名称模式控制键

- requirements：`资源身份与名称模式的既有映射不变`
- choice：保持 `definitions.objectMeta` 按有效资源身份为 `metadata.name` 选择 `rbac`、`apiservice` 或 `name` 模式的既有逻辑不变；`base.labels` 的默认 `name` 标签统一使用 `base.name` 的 `label` 模式，不接受也不读取任何模式控制键。
- rationale：`label` 模式的判定规则与资源身份无关，只关心「名称能否作为标签值」。因此无需让 `base.labels` 感知资源类型，也不必在 `definitions.objectMeta` 中 `set`/`unset` 私有控制键，消除了控制键注入、清理、`omit` 排除与用户伪造取值四类复杂度。既有身份映射对 `metadata.name` 的行为完全保留。

### Decision: 稳定样例同步到当前行为

- requirements：`默认 name 标签派生与降级`、`APIService 名称至少包含一个点号`
- choice：`examples/APIService.yaml` 删除「必须提供 labels」的旧约束说明，改为描述名称至少含一个点号与标签省略行为；五个含 `labels` 说明的样例统一改为「回退为派生 name 标签，名称不满足标签值规则时不输出该标签」。
- rationale：该说明是本缺陷的直接用户可见症状描述，改造后已不成立。稳定样例必须只描述当前已实现且可观察的行为，否则会把已修复的限制继续当作使用要求传播。

## 依赖契约

### Dependency: `base.name`

- availability：`existing`
- source：`templates/base/_k8s.tpl`（`define "base.name"`）
- operation：`update`
- input：`list [上下文, mode]`，上下文为可写 map，mode 为 `name`、`rbac`、`apiservice` 或 `label` 字符串。
- output：标准化名称字符串；`label` 模式在不匹配时返回空串且不中断，其余模式在名称缺失或不匹配时中断，未知 mode 与非 string mode 由本模板中断。
- ownership：`base.name` 负责取值优先级、标准化（小写、去空白、去尾连字符）、mode 校验与 `label` 模式的空串降级信号；`base.labels` 只负责判空与按返回值决定是否写入 `name` 标签，不复制取值与标准化逻辑。

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`（`define "base.env"`）
- operation：`update`
- input：空字符串。
- output：可 `fromYaml` 的 YAML 字符串；新增 `RFC.LABEL_VALUE` 键，并更新既有 `RFC.APISERVICE` 值。
- ownership：`base.env` 是正则常量唯一来源；调用方只读取，不内联、不拼接表达式。

### Dependency: `base.rfc`

- availability：`existing`
- source：`templates/base/_k8s.tpl`（`define "base.rfc"`）
- operation：`consume`
- input：`string` 或 `list [string, mode]`，mode 为 `1035`、`1123`、`1123sub` 或 `rbac`。
- output：校验通过的字符串；空串、不匹配与超长时中断并保留既有失败消息。
- ownership：`base.rfc` 负责按 mode 选择正则与长度上限并执行校验；本次 change 不修改其行为，`base.labels` 不使用它做标签值判定，标签值判定由 `base.name` 的 `label` 模式承担。

### Dependency: `base.labels`

- availability：`existing`
- source：`templates/base/_k8s.tpl`（`define "base.labels"`）
- operation：`update`
- input：含 `labels`、`helmLabels`、`justNameLabel`、`name` 的 map；不额外接受模式控制键。
- output：`toYamlPretty` 格式的标签 YAML 字符串；默认 `name` 标签被省略且无其他标签时输出空字符串。
- ownership：`base.labels` 负责标签合并、布尔控制键归一化与默认 `name` 标签派生；名称取值、标准化与标签值判定全部委托 `base.name` 的 `label` 模式，不感知资源类型。

### Dependency: `base.get`、`base.scalar.bool`、`base.string.normalize`、`base.isFromYamlError`、`base.map`

- availability：`existing`
- source：`templates/base/_get.tpl`（`define "base.get"`）、`templates/base/_scalar.tpl`（`define "base.scalar.bool"`）、`templates/base/_convert.tpl`（`define "base.string.normalize"`、`define "base.isFromYamlError"`）、`templates/base/_types.tpl`（`define "base.map"`）
- operation：`consume`
- input：遵循各自既有契约；`base.get` 在 `base.labels` 内继续用于 `helmLabels`、`justNameLabel`、`labels`。
- output：遵循各自既有契约，本次不改变其可观察行为。
- ownership：各自负责取值、标量归一化、YAML 错误判定与 map 渲染；本次 change 只消费。

## 代码边界

### `templates/base/_env.tpl`

- access：`write`
- operations：在 `RFC` 段新增 `LABEL_VALUE` 键；替换 `APISERVICE` 键的值为强制点号版本。
- writable-scopes：`RFC.APISERVICE`、`RFC.LABEL_VALUE`

### `templates/base/_k8s.tpl`

- access：`write`
- operations：
  - 在 `base.name` 的 mode 分派新增 `label` 分支并同步未知 mode 消息中的合法集合；`label` 不匹配时返回空串而不中断。
  - 在 `base.name` 契约注释的 mode 列表、入参、边界、返回值与示例中补充 `label`，并同步 `apiservice` 模式的描述（至少含一个点号、允许核心组 `v1.`）。
  - 在 `base.labels` 中删除 `justNameLabel` 分支的直接写入与末尾兜底名称调用，改为末尾单次委托 `base.name` 的 `label` 模式。
  - 在 `base.labels` 契约注释中补充 `label` 模式派生与空串省略说明。
- writable-scopes：`base.name` 的 mode 分派、空串降级与契约注释；`base.labels` 的默认派生与契约注释

### `examples/APIService.yaml`

- access：`write`
- operations：
  - 在 `name` 说明中删除「名称含 `.` 时必须提供 labels，否则默认 name 标签会因 RFC1035 校验失败」，改为描述名称必须至少包含一个点号，以及名称不满足标签值规则时省略默认 `name` 标签。
  - 在 `labels` 说明中把「为空且未启用 helmLabels 时回退为 name 标签」改为「回退为派生的 name 标签，名称不满足标签值规则时不输出该标签」。
- writable-scopes：`name` 校验说明、`labels` 键的行为说明行

### `examples/Deployment.yaml`

- access：`write`
- operations：在 `labels` 说明中把回退措辞改为「回退为派生的 name 标签，名称不满足标签值规则时不输出该标签」。
- writable-scopes：`labels` 键的行为说明行

### `examples/DaemonSet.yaml`

- access：`write`
- operations：在 `labels` 说明中把回退措辞改为「回退为派生的 name 标签，名称不满足标签值规则时不输出该标签」。
- writable-scopes：`labels` 键的行为说明行

### `examples/ReplicaSet.yaml`

- access：`write`
- operations：在 `labels` 说明中把回退措辞改为「回退为派生的 name 标签，名称不满足标签值规则时不输出该标签」。
- writable-scopes：`labels` 键的行为说明行

### `examples/StatefulSet.yaml`

- access：`write`
- operations：在 `labels` 说明中把回退措辞改为「回退为派生的 name 标签，名称不满足标签值规则时不输出该标签」。
- writable-scopes：`labels` 键的行为说明行

## 验证设计

- 真实依赖：`/tmp/sd-kube-chart/` 新建最小 application Chart，以 `file://` 依赖仓库内当前 Chart，实际执行 `helm template`；模板与常量均来自被修改的真实文件，不使用同名 fixture。
- 最小有效场景：`apiregistration.apiService` 名称 `v1beta1.metrics.k8s.io`，断言 `metadata.name` 与 `labels.name` 同时输出。
- 较完整有效场景：63 字符与 64 字符 APIService 名称的标签值长度边界、66 字符 APIService 名称、核心组 `v1.`（经 `base.labels` 直接验证）、`justNameLabel=true`、`helmLabels=true`、`labels: {}`、显式合法 `labels`、`Deployment` RFC1035 名称对照、RBAC 名称 `role:admin`（省略 `labels.name`）、`1role` 与 `role.admin`（输出 `labels.name`）。
- 关键失败场景：APIService 名称 `v1beta1`（无点号）、含下划线、点分段超过 63 字符，以及 RBAC 名称 `_admin`。
- 回归场景：`base.rfc` 的 `1035`、`1123`、`1123sub`、`rbac` 四个模式原有合法与非法取值，以及以 `label` 作为 `base.rfc` 的 mode 时仍按未知 mode 中断。
- 模式边界场景：`base.name` 的 `label` 模式对合法值返回标准化名称、对非法值返回空串且不中断。
- 样例场景：`examples/APIService.yaml` 的等价具体值经 `apiregistration.apiService` 渲染成功，且五个样例中不再出现「必须提供 labels」与旧的回退措辞。
