# FileRefs 与原生字段合并设计

## 技术目标

- capability：`base.fileRefs`、`base.fileRefs.read`、`base.fileRefs.merge`、`definitions.container`、`core.podSpec`、`core.configMap`、`core.secret`
- artifact-type：Helm 命名模板、稳定样例注释、OpenSpec 配置、规则与参考
- target：`templates/base/_fileRefs.tpl` 中的 `base.fileRefs`

## 设计决策

### Decision: 统一合并能力

- requirements：`FileRefs 合并模型`、`Container 文件引用合并`、`PodSpec 文件引用合并`、`ConfigMap 文件引用合并`、`Secret 文件引用合并`
- choice：在 `templates/base/_fileRefs.tpl` 建立唯一对外入口 `base.fileRefs`，接收 `files`、`fileRefs`、`native`、`type`、`owner`、`key`；内部委托 `base.fileRefs.read` 读取、`base.fileRefs.merge` 按 `type` 在 `map | slice | string` 三支间分派。业务模板只调用 `base.fileRefs`；map 分支委托 `base.fileRefs.merge.map`，array 分支使用 `concat` 与 `mustUniq`，string 分支使用 `base.string.normalize` 与 `coalesce`。
- rationale：全部业务调用点同构；把文件读取、类型归一、空来源处理和失败消息集中在 `base.fileRefs` 及其内部能力中，避免重复实现与语义漂移。

### Decision: 合并能力入参与空来源归一

- requirements：`FileRefs 合并模型`
- choice：`base.fileRefs` 接收 `dict`：`files`（Helm `.Files` 对象，`fileRefs` 非空时必填）、`fileRefs`、`native`、`type`、`owner`、`key`。`fileRefs` 非空时校验 `files` 为 map 并委托 `base.fileRefs.read` 读取；`base.fileRefs.merge` 接收已读取的 `fileRefsText` 与 `nativeRaw`，按 `type` 归一空来源：map `{}`、array `[]`、string 空字符串。参数错误使用 `[base.fileRefs]` 前缀，入参不是 dict、`files` 在需要时不是 map、`type` 非法或文本参数类型错误时中断。
- rationale：所有调用方只从 `base.get` 取两侧原始文本并直接传 `.Files`；统一空来源语义可以删除各调用点的“优先/回退”分支，调用方无需再构造上下文 map。

### Decision: map 递归合并与类型校验

- requirements：`FileRefs 合并模型`、`ConfigMap 文件引用合并`、`Secret 文件引用合并`
- choice：`base.fileRefs.merge.map` 先用递归 `base.fileRefs.merge.verify` 校验两侧 map，再用 `mustMergeOverwrite` 把原生 map 合并到 FileRefs map 的 `mustDeepCopy` 上。校验规则：同一键两侧均为 map 时递归；一侧为 map、另一侧为 `null`、空字符串或其他非 map 时中断；任一层级出现 `null` 时中断；两侧均为非 map 且 `kindOf` 不同时中断；空对象 `{}` 合法。顶层合并结果为空时由 `base.fileRefs.merge` 返回空内容。
- rationale：`mustMergeOverwrite` 提供递归 map 合并与原生覆盖；先校验再合并可以阻止 Sprig 将对象与标量静默互相覆盖，同时保留空字符串作为合法 string 叶子。

### Decision: array 整体合并去重

- requirements：`FileRefs 合并模型`、`Container 文件引用合并`
- choice：array 分支把两侧恢复为 list，然后执行 `concat $native $fileRefs | mustUniq`；原生条目在前，FileRefs 独有条目随后，重复项保留首次出现（原生）条目。MUST NOT 使用 patch merge key，不按元素字段合并。合并结果为空时返回空内容。
- rationale：draft 明确要求整体去重；`mustUniq` 使用深度比较，可直接处理 env、envFrom 等 object/string 混合元素。

### Decision: string coalesce

- requirements：`FileRefs 合并模型`、`Container 文件引用合并`
- choice：先拦截 FileRefs 与 native 的 map、slice 结构文本并以 `[owner] key` 前缀中断；再委托 `base.string.normalize` 解码两侧 string 并 `trim`；原生非空时使用原生，否则使用 FileRefs 非空值；两侧为空时返回空内容。非 string 标量由 `base.string.normalize` 中断。
- rationale：与现有 `image` 的 string 解码和去空白行为一致；结构拦截保证多行 YAML 不会作为字段值，并让失败消息带字段路径与实际形态。

### Decision: FileRefs null 字段值拦截

- requirements：`FileRefs 合并模型`
- choice：`base.fileRefs.read` 在 `base.map.dig` 命中后、结果恢复前检查原始文本；trim 后为 `null` 或 `~` 时以 `[base.fileRefs]` 前缀中断。
- rationale：Helm 的 `fromYaml` 会把 `null` 恢复为空 map，与合法空对象 `{}` 无法区分；必须在所有 `FileRefs` 共享的读取边界拦截，才能让 map 合并的 null 失败边界可达。文件缺失、字段未命中等其他既有失败保持原样。

### Decision: 调用点收敛

- requirements：`Container 文件引用合并`、`PodSpec 文件引用合并`、`ConfigMap 文件引用合并`、`Secret 文件引用合并`
- choice：
  - `definitions.container` 的 `env`、`envFrom`、`image`、`resources` 四个来源选择块改为直接调用 `base.fileRefs` 并传 `files .Files`；删除仅用于回退判断的中间变量和 `if`；`image` 的必填判断移到合并结果之后。`imageRefs` 保持移除，`imageFileRefs` 的 string 类型门禁由 `base.fileRefs` 的 string 分支承担。
  - `core.podSpec` 的 `resources` 先把 `resourcesFileRefs` 与 `resources` 合并为 map 文本，再恢复、注入 `_kind=PodSpec` 并委托 `definitions.resourceRequirements`。
  - `core.configMap.entries` 与 `core.secret.entries` 直接用 `base.fileRefs` 并传 `files .ctx.Files` 生成 `$source`，再执行既有 map 恢复、键与 string 值校验；主模板的 Base64 编码位置不变。
  - 合并结果为空时调用方省略可选字段；`image` 为空时中断。
- rationale：所有来源选择与合并收口到共享能力；各资源模板只保留自身字段语义和校验。

### Decision: 样例与协议文档同步

- requirements：`FileRefs 合并模型`、`FieldRefs 来源协议`、`样例与文档合并说明`
- choice：更新 `examples/Deployment.yaml`、`examples/DaemonSet.yaml`、`examples/ReplicaSet.yaml`、`examples/StatefulSet.yaml`、`examples/ConfigMap.yaml`、`examples/Secret.yaml` 与 `examples/README.md` 中的优先级说明为合并说明；把 `openspec/references/core-capabilities.md` 的字段引用扩展协议改为两来源模型并补充 `base.fileRefs` 公开入口与内部 `base.fileRefs.*` 契约；在 `openspec/references/template-snippets.md` 与 `openspec/rules/helm-templates.md` 记录 FileRefs array 不使用 patch merge key 的例外。
- rationale：draft 明确要求 examples 不再出现“FileRefs 有效结果整体覆盖原生字段”的旧表述，且规则不能与新行为冲突。

### Decision: 版本治理

- requirements：`OpenSpec 版本治理`
- choice：在 `openspec/config.yaml` 增加顶层 `opsxVersion: "0.4.4"`；`AGENTS.md` 改为引用该字段并删除 `OPSX v0.4.4` 字面量；在 `openspec/rules/specifications.md` 增加稳定能力规格 frontmatter 约定：`version: "x.y.z"` 与可选 `changeType: major|minor|patch`，并禁止在任何 `spec.md` 中定义 OPSX 命令版本。当前 `openspec/specs/` 无稳定能力规格文件，本 change 只固化约定，不新增或回填 frontmatter 实例。
- rationale：draft 把版本权威集中到单一字段，并区分规范文件版本与命令版本；归档 change 不回填，避免扩大范围。

## 依赖契约

### Dependency: `base.fileRefs`

- availability：`existing`
- source：`templates/base/_fileRefs.tpl`
- operation：`update`
- input：`dict`，包含 `files`（map，可空；`fileRefs` 非空时必填）、`fileRefs`（string，可空）、`native`（string，可空）、`type`（`map | slice | string`，必填）、`owner`（string，必填）、`key`（string，必填）。
- output：`type` 为 `string` 时返回归一化 string；`type` 为 `map`/`slice` 时返回 YAML 字符串；合并结果为空时为空内容；文件读取失败、类型不一致、合并冲突或参数非法时中断。
- ownership：唯一对外入口，负责参数校验、`files` 条件校验、读取委托、空来源归一、类型分派、合并和字段级错误消息；业务调用方只传 `.Files` 与 `base.get` 文本。

### Dependency: `base.fileRefs.read`

- availability：`existing`
- source：`templates/base/_fileRefs.tpl`
- operation：`add`
- input：`list [Files 对象, fileRefs 原始 YAML 字符串]`；Files 必须非空。
- output：YAML 字符串；无有效项时为空内容；文件缺失、为空、非 YAML map、路径非法、字段路径未命中或字段值为 `null`/`~` 时中断。
- ownership：负责文件读取、路径边界、字段路径提取和同一 FileRefs 列表内的累积；失败消息使用公开入口前缀 `[base.fileRefs]`，不暴露内部模板名。

### Dependency: `base.fileRefs.merge`

- availability：`existing`
- source：`templates/base/_fileRefs.tpl`
- operation：`add`
- input：`dict`，包含 `fileRefsText`（string，可空）、`nativeRaw`（string，可空）、`type`（`map | slice | string`，必填）、`owner`（string，必填）、`key`（string，必填）。
- output：`type` 为 `string` 时返回归一化后的 string；`type` 为 `map`/`slice` 时返回 YAML 字符串；合并结果为空时返回空内容；类型不一致、map 合并冲突或任一层级 `null` 时中断。
- ownership：本能力负责空来源归一、类型分派、map/array/string 合并和字段级错误消息；入口参数校验与文件读取由 `base.fileRefs` 负责。

### Dependency: `base.fileRefs.merge.map`

- availability：`existing`
- source：`templates/base/_fileRefs.tpl`
- operation：`add`
- input：`dict`，包含 `native`（map）、`fileRefs`（map）、`owner`（string）、`key`（string）。
- output：合并后的 map YAML 字符串；空 map 返回空内容；类型冲突或 `null` 时中断。
- ownership：本能力负责递归 map 合并与原生覆盖；`base.fileRefs.merge` 负责顶层类型恢复和空来源归一。

### Dependency: `base.fileRefs.merge.verify`

- availability：`existing`
- source：`templates/base/_fileRefs.tpl`
- operation：`add`
- input：递归 `dict`，包含 `native`（map）、`fileRefs`（map）、`owner`（string）、`key`（string）、`path`（string）。
- output：无有效输出；发现对象/非对象冲突、`null`、非对象类型不一致时中断。
- ownership：只做递归类型校验，不产生合并结果；由 `base.fileRefs.merge.map` 在调用 `mustMergeOverwrite` 前调用。

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list [上下文, 点分路径, 可选选项 dict]`；用于读取 `<key>FileRefs` 与原生字段。
- output：YAML 字符串；非必填路径缺失时为空输出，必填路径缺失或为空时中断。
- ownership：`base.get` 负责来源优先级、别名、合并、必填与类型转换；调用方负责字段语义和合并 `type` 选择。

### Dependency: `base.map.dig`

- availability：`existing`
- source：`templates/base/_collection.tpl`
- operation：`consume`
- input：`list [map, 点分路径, 可选默认值]`；用于按 `fieldPaths` 提取字段。
- output：命中时返回 YAML 字符串，未命中或中间节点非 map 时返回默认值。
- ownership：`base.map.dig` 负责点分路径取值与序列化；`base.fileRefs.read` 负责判定未命中、`null` 拦截和结果恢复。

### Dependency: `base.path`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：`list [路径, 模式]`；本次使用 `rel` 模式。
- output：归一化后的相对路径；绝对路径或模式非法时中断。
- ownership：`base.path` 负责路径模式校验与归一化；`base.fileRefs.read` 负责拒绝 `..` 与 `../` 开头的 Chart 根目录逃逸路径。

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：YAML 序列化标量文本。
- output：解码后的 string；空输入返回空字符串；非 string 标量或结构中断。
- ownership：`base.string.normalize` 负责标量解码；`base.fileRefs.merge` 负责 trim、coalesce 和空结果判定。

### Dependency: `base.isFromYamlError` 与 `base.isFromYamlArrayError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` / `fromYamlArray` 返回值。
- output：布尔字符串；分别识别 Helm 的 map 与 array 解析错误形态。
- ownership：解析错误判定由两个能力承担；`base.fileRefs.merge` 负责在识别为错误时以字段路径中断。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list [键名, 值, 渲染模板, 可选允许值列表]`；用于本次涉及字段的最终渲染。
- output：YAML 键值片段；空渲染结果不输出字段。
- ownership：`base.field` 负责单字段渲染；调用方负责字段生效判断和值类型门禁。

### Dependency: `base.map` 与 `base.slice`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：map 或 list。
- output：YAML 字符串；类型错误时中断。
- ownership：负责最终 map/list 类型门禁与序列化；调用方传入已校验集合。

### Dependency: `base.structField`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：`dict`，包含 `owner`、`key`、`define`、`raw`、可选 `extra`、`typeError`。
- output：子模板渲染后的 map YAML 文本；raw 为空或空 map 时为空内容；解析失败或子模板输出非法 YAML 时中断。
- ownership：`base.structField` 负责对象字段解析、空 map 跳过、extra 合并和子模板委托；`definitions.container.struct` 负责复用该能力。

### Dependency: `Definitions` 结构模板

- availability：`existing`
- source：`templates/api-resources/Definitions/_EnvVar.tpl`、`templates/api-resources/Definitions/_EnvFromSource.tpl`、`templates/api-resources/Definitions/_ResourceRequirements.tpl`、`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`consume`
- input：对应结构字段 map；`definitions.resourceRequirements` 额外读取 `_kind=PodSpec`。
- output：对应结构的 YAML 字段片段；非法或空结果按各自契约处理。
- ownership：各结构模板负责自身字段校验与渲染；本次调用方只改变来源合并方式，不改变委托上下文。

### Dependency: `definitions.container.array` 与 `definitions.container.struct`

- availability：`existing`
- source：`templates/api-resources/Definitions/_Container.tpl`
- operation：`consume`
- input：`dict`，包含 `key`、`define`、`raw` 以及可选的 `allowString`、`normalize`、`dedupe`、`extra`。
- output：单字段 YAML 片段；raw 为空或结果为空时为空内容；类型或 YAML 错误时中断。
- ownership：两个辅助模板负责数组/对象字段的恢复、逐项委托、去重和空结果跳过；主模板只传入合并后的 raw。

### Dependency: `base.map.b64enc`

- availability：`existing`
- source：`templates/base/_collection.tpl`
- operation：`consume`
- input：值为标量的 map。
- output：键保持不变、值为 Base64 文本的 YAML 字符串。
- ownership：`base.map.b64enc` 负责 Base64 编码；`core.configMap` 与 `core.secret` 在调用前保证值均为 string。

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`consume`
- input：无。
- output：常量 Map；本次继续使用 `K8S.CONFIG_MAP_KEY` 与 `K8S.DATA_KEY`。
- ownership：`base.env` 负责声明固定正则常量；调用方负责读取并解释键语义。

## 代码边界

### `templates/base/_fileRefs.tpl`

- access：`write`
- operations：`update base.fileRefs`、`add base.fileRefs.read`、`add base.fileRefs.merge`、`add base.fileRefs.merge.map`、`add base.fileRefs.merge.verify`
- writable-scopes：`base.fileRefs` 公开入口及其字典契约与参数校验；新增 `base.fileRefs.read`、`base.fileRefs.merge`、`base.fileRefs.merge.map`、`base.fileRefs.merge.verify` 及契约注释；公开入口位于文件起始，其后按读取、合并、map、verify 顺序排列。

### `templates/api-resources/Definitions/_Container.tpl`

- access：`write`
- operations：`update definitions.container` 的 `env`、`envFrom`、`image`、`resources` 来源选择块与整体契约注释；调用改为 `base.fileRefs` 并传 `files .Files`。
- writable-scopes：上述四个字段处理闭环、`image` 必填判断、引用字段优先级注释；不改动其余字段和两个辅助模板。

### `templates/api-resources/Core/_PodSpec.tpl`

- access：`write`
- operations：`update core.podSpec` 的 `resources` 来源选择块与整体契约注释；调用改为 `base.fileRefs` 并传 `files .Files`。
- writable-scopes：`resourcesFileRefs`/`resources` 合并、`_kind=PodSpec` 注入和对应字段注释。

### `templates/api-resources/Core/_ConfigMap.tpl`

- access：`write`
- operations：`update core.configMap` 的 `data`/`binaryData` 来源说明、`update core.configMap.entries`。
- writable-scopes：`binaryData`/`data` 字段注释与渲染调用、`core.configMap.entries` 的来源合并（`base.fileRefs` 传 `files .ctx.Files`）、契约注释、入参与返回值说明。

### `templates/api-resources/Core/_Secret.tpl`

- access：`write`
- operations：`update core.secret` 的 `data`/`stringData` 来源说明、`update core.secret.entries`。
- writable-scopes：`data`/`stringData` 字段注释与主模板说明、`core.secret.entries` 的来源合并（`base.fileRefs` 传 `files .ctx.Files`）、契约注释、入参与返回值说明。

### `examples/Deployment.yaml`

- access：`write`
- operations：`update` FileRefs 公共说明、Pod 级 `resourcesFileRefs`/`resources` 注释、容器级 `imageFileRefs`/`image`、`envFileRefs`/`env`、`envFromFileRefs`/`envFrom`、`resourcesFileRefs`/`resources` 注释。
- writable-scopes：上述注释行；不改变类型占位符和结构。

### `examples/DaemonSet.yaml`

- access：`write`
- operations：与 `examples/Deployment.yaml` 相同的 FileRefs 注释更新。
- writable-scopes：上述注释行；不改变类型占位符和结构。

### `examples/ReplicaSet.yaml`

- access：`write`
- operations：与 `examples/Deployment.yaml` 相同的 FileRefs 注释更新。
- writable-scopes：上述注释行；不改变类型占位符和结构。

### `examples/StatefulSet.yaml`

- access：`write`
- operations：与 `examples/Deployment.yaml` 相同的 FileRefs 注释更新。
- writable-scopes：上述注释行；不改变类型占位符和结构。

### `examples/ConfigMap.yaml`

- access：`write`
- operations：`update` `data`/`binaryData`/`dataFileRefs`/`binaryDataFileRefs` 的优先级与回退说明。
- writable-scopes：上述注释行；不改变类型占位符和结构。

### `examples/Secret.yaml`

- access：`write`
- operations：`update` `data`/`stringData`/`dataFileRefs`/`stringDataFileRefs` 的优先级与回退说明。
- writable-scopes：上述注释行；不改变类型占位符和结构。

### `examples/README.md`

- access：`write`
- operations：`update` `core.configMap` 与 `core.secret` 注意事项中的 FileRefs 合并说明。
- writable-scopes：对应两条注意事项。

### `AGENTS.md`

- access：`write`
- operations：`update` OPSX 命令版本表述为引用 `openspec/config.yaml` 的 `opsxVersion`。
- writable-scopes：命令入口段落中 `OPSX v0.4.4` 所在句子。

### `openspec/config.yaml`

- access：`write`
- operations：`add` 顶层 `opsxVersion: "0.4.4"`。
- writable-scopes：`schema` 之后的顶层键。

### `openspec/rules/specifications.md`

- access：`write`
- operations：`add` 稳定能力规格 frontmatter 与 OPSX 版本唯一来源约定。
- writable-scopes：新增“稳定能力规格 frontmatter”小节；不改动 change spec frontmatter 规则。

### `openspec/rules/helm-templates.md`

- access：`write`
- operations：`update` 数据合并小节，记录 `<key>FileRefs` array 整体去重例外。
- writable-scopes：`## 数据合并` 中 array 规则及其紧邻说明。

### `openspec/references/core-capabilities.md`

- access：`write`
- operations：`update` `Kubernetes 字段引用扩展协议`、`add base.fileRefs` 公开入口契约与内部 `base.fileRefs.*` 说明。
- writable-scopes：字段引用扩展协议小节；新增 `## base.fileRefs` 小节。

### `openspec/references/template-snippets.md`

- access：`write`
- operations：`update` `## 数据合并`，记录 FileRefs 合并模式。
- writable-scopes：`## 数据合并` 小节新增段落。

### 读取边界

| 文件 | access | operations |
|---|---|---|
| `templates/base/_get.tpl` | `read` | `consume base.get` |
| `templates/base/_convert.tpl` | `read` | `consume base.string.normalize`、`base.isFromYamlError`、`base.isFromYamlArrayError` |
| `templates/base/_field.tpl` | `read` | `consume base.field` |
| `templates/base/_types.tpl` | `read` | `consume base.map`、`base.slice` |
| `templates/base/_k8s.tpl` | `read` | `consume base.structField` |
| `templates/base/_collection.tpl` | `read` | `consume base.map.b64enc`、`base.map.dig` |
| `templates/base/_validate.tpl` | `read` | `consume base.path` |
| `templates/base/_env.tpl` | `read` | `consume base.env` 的 `K8S.CONFIG_MAP_KEY`、`K8S.DATA_KEY` |
| `templates/api-resources/Definitions/_EnvVar.tpl` | `read` | `consume definitions.envVar` |
| `templates/api-resources/Definitions/_EnvFromSource.tpl` | `read` | `consume definitions.envFromSource` |
| `templates/api-resources/Definitions/_ResourceRequirements.tpl` | `read` | `consume definitions.resourceRequirements` |
| `templates/api-resources/Definitions/_ObjectMeta.tpl` | `read` | `consume definitions.objectMeta` |

## 验证设计

- 共享能力最小有效：在 `/tmp/sd-kube-chart/` 最小 application Chart 中直接调用 `base.fileRefs`（传 `files: .Files`），覆盖 map 嵌套合并、原生覆盖、空对象、array 原生在前去重、string 原生覆盖与 FileRefs 回退。
- 共享能力关键失败：两侧类型不一致；string 分支 FileRefs 结果为 object/array；`files` 在 `fileRefs` 非空时缺失、为空或非 map；map 同名键对象与非对象冲突；任一层级 `null`；FileRefs 字段值为 `null`/`~`、文件缺失、为空、非 YAML map、路径逃逸、字段路径未命中；均断言中断消息包含字段路径。
- Container 集成：`imageFileRefs` 与 `image` 的最小/双侧/空结果；`envFileRefs` 与 `env` 的合并顺序与去重；`envFromFileRefs` 与 `envFrom` 的 string/object 混合；`resourcesFileRefs` 与 `resources` 的嵌套合并；失败输入断言中断。
- PodSpec 集成：Pod 级 `resourcesFileRefs` 与 `resources` 的合并、单侧来源、类型不一致；断言 Pod 级 claims 忽略与资源键收窄保持。
- ConfigMap 集成：`dataFileRefs`/`data` 与 `binaryDataFileRefs`/`binaryData` 的合并、空对象身份、Base64 编码、键与值非法、类型不一致；断言合并后整体为空时省略字段，且 `data`/`binaryData` 键重叠继续保持不校验。
- Secret 集成：`dataFileRefs`/`data` 与 `stringDataFileRefs`/`stringData` 的合并、Base64/明文、type 必需键、同名键冲突、dockerRegistry 共存、类型不一致；断言错误路径。
- 真实依赖边界：所有 Helm 验证加载当前 Chart 的真实 `base.*` 与 `definitions.*`，不使用同名 fixture 替代。
- 文档与版本项不产生 `/opsx:verify` 场景；由 T6–T10 实施时的 `rg` 静态检查与 `/opsx:ck:publish` 的文档一致性检查覆盖。
