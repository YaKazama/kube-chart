# apps.deploymentSpec strategy 修复设计

## 技术目标

- capability：`apps.deploymentSpec` 的 `strategy` 段
- artifact-type：Helm 命名模板（Kubernetes 资源 spec 片段）
- target：`templates/api-resources/Apps/_DeploymentSpec.tpl` 中的 `apps.deploymentSpec`

- capability：`apps.deploymentStrategy` 的 `rollingUpdate` 输入校验
- artifact-type：Helm 命名模板（Kubernetes 资源字段片段）
- target：`templates/api-resources/Apps/_DeploymentStrategy.tpl` 中的 `apps.deploymentStrategy`

- capability：`APPS.DEPLOYMENT.STRATEGY` 字符串简写语法
- artifact-type：集中正则常量
- target：`templates/base/_env.tpl` 的 `APPS.DEPLOYMENT.STRATEGY`

## 设计决策

### Decision: map 与 string 单点分派

- requirements：`strategy 多类型归一化`
- choice：`base.get` 取到 `strategy` 后用 `fromYaml` 结果是否命中 `base.isFromYamlError` 区分两种形态：未命中即 map，直接把恢复后的 map 交给 `apps.deploymentStrategy`；命中即 string，走简写解析后构造 map 再交给同一依赖。
- rationale：两种形态互斥且都不需要额外清洗；map 分支不再 `pick` 键、不再补 `type`、不再深拷贝，未消费的键由子模板自然忽略。

### Decision: type 归一化只做一次

- requirements：`strategy 多类型归一化`
- choice：`apps.deploymentSpec` 的 string 分支只把捕获到的 `type` 原值写入 map 的 `type`，不调用 `base.string.enum`、不做大小写映射；官方拼写归一化、枚举失败与 `Recreate` 的 `rollingUpdate` 抑制全部由 `apps.deploymentStrategy` 承担。
- rationale：避免同一语义在两处实现；string 简写正则只承担语法校验，语义归一化归属字段拥有者。

### Decision: 字符串简写正则收束

- requirements：`strategy 多类型归一化`
- choice：`APPS.DEPLOYMENT.STRATEGY` 改为 `^((?i:recreate|rollingupdate))(?:[\s,]+(""|''|\d+%?))?(?:[\s,]+(""|''|\d+%?))?$`；`type` 段变为唯一必填捕获组，其后两段仍为可选捕获组；分隔符字符类收窄为空白与逗号且不可省略。
- rationale：单条表达式同时承担语法校验与三段提取，避免再引入一次 `mustRegexSplit` 与段数判断；分隔符字符类与 `SPLIT.SPACE_COMMA` 的匹配范围一致，但语法仍需锚定与捕获，因此保留在该常量中而不新增依赖。

### Decision: 非 map rollingUpdate 下沉到字段拥有者

- requirements：`rollingUpdate 渲染条件`
- choice：`apps.deploymentStrategy` 在 `type` 不为 `Recreate` 时对 `rollingUpdate` 先做存在性判断，存在且 `fromYaml` 报错即 `fail "[apps.deploymentStrategy] rollingUpdate: must be map type"`，不再静默降级为空 map；`type` 为 `Recreate` 时仍不读取该键。
- rationale：`apps.deploymentSpec` 改为 map 直传后不再具备该判断位置，输入形态校验应归属读取该字段的模板。

### Decision: 子模板空输出不中断

- requirements：`strategy 多类型归一化`
- choice：`apps.deploymentSpec` 只在 `apps.deploymentStrategy` 返回非空 map 时渲染 `strategy`；返回空输出直接省略字段，无效 YAML 仍中断。
- rationale：`type` 缺省、`rollingUpdate` 为空或全为未消费键时子模板都会返回空，此时省略字段与 Kubernetes API 默认值语义一致，中断没有可观察收益。

### Decision: 捕获值在归一化时清洗

- requirements：`strategy 多类型归一化`
- choice：string 分支在构造 map 时对三个捕获组各自执行一次 `trimAll "\"'"`，把 `""`、`''` 折叠为空字符串，并把结果写入 `type` 与 `rollingUpdate` 下的 `maxSurge`、`maxUnavailable`；不 `trim`、不按空值跳过键。
- rationale：`base.get` 读到空字符串标量时按缺失处理，因此写入空值键后下游会自然省略该字段，本层无需引入分支；清洗留在唯一产生这些捕获值的位置，`apps.rollingUpdateDeployment` 保持原样。

## 依赖契约

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`update`
- input：空 string `""`
- output：可由 `fromYaml` 恢复的非空 YAML map；本 change 修改 `APPS.DEPLOYMENT.STRATEGY`，运行时值为 `^((?i:recreate|rollingupdate))(?:[\s,]+(""|''|\d+%?))?(?:[\s,]+(""|''|\d+%?))?$`
- ownership：常量文件只声明静态表达式；`apps.deploymentSpec` 负责匹配、捕获提取与失败消息

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list <当前上下文> "strategy"`，`apps.deploymentStrategy` 中为 `list <上下文> "type"` 与 `list <上下文> "rollingUpdate"`
- output：YAML string；缺失、`null` 与空字符串为空输出，map 与 list 以 YAML 文本输出
- ownership：提供多层取值与空值归并；调用方负责形态分派、类型与生效判断

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`base.get` 返回的 YAML 标量文本
- output：解码后的 string；非 string 标量中断，空与 `null` 返回空字符串
- ownership：只做 YAML 标量解码；调用方负责 `trim` 与语法校验

### Dependency: `base.string.enum`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`list <已 trim 的 type 字符串> (list "Recreate" "RollingUpdate")`
- output：允许值列表中的官方拼写；未命中中断并给出允许范围
- ownership：`apps.deploymentStrategy` 独占调用，`apps.deploymentSpec` 不再调用

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：任意 `fromYaml` 返回值
- output：string boolean，仅错误 map 返回 `"true"`
- ownership：识别 Helm YAML 错误形态；调用方负责 map/string 分派、非空判定与失败消息

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list <字段名> <已恢复 map> "base.map"`
- output：带缩进的单字段 YAML；渲染模板类型非法时中断
- ownership：只负责字段序列化；调用方负责生效条件与错误上下文

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：map
- output：map YAML string；非 map 输入中断
- ownership：提供最终类型门禁；调用方负责先排除解析错误形态

### Dependency: `apps.deploymentStrategy`

- availability：`existing`
- source：`templates/api-resources/Apps/_DeploymentStrategy.tpl`
- operation：`update`
- input：`apps.deploymentSpec` 传入的 map，可含 `type`、`rollingUpdate` 及其他未消费键；`type` 允许任意大小写或缺失
- output：DeploymentStrategy YAML map；无可渲染字段时返回空输出；`type` 非法或 `rollingUpdate` 非 map 时中断
- ownership：本 change 扩展其 `rollingUpdate` 输入校验并保持 `type` 归一化独占；`apps.deploymentSpec` 只负责分派、构造与返回边界

### Dependency: `apps.rollingUpdateDeployment`

- availability：`existing`
- source：`templates/api-resources/Apps/_RollingUpdateDeployment.tpl`
- operation：`update`
- input：`rollingUpdate` 恢复后的非空 map；`maxSurge`、`maxUnavailable` 在字符串简写路径下已折叠外层引号，在 map 路径下为调用方原始取值
- output：RollingUpdateDeployment YAML map；空字段被省略，两个字段都为空时返回空输出由 `apps.deploymentStrategy` 跳过，非空取值格式非法时中断
- ownership：负责 `maxSurge`、`maxUnavailable` 的取值校验、渲染顺序与两字段同时为 0 的省略逻辑；本 change 只撤销自身早前加入的额外折叠，不扩大其能力

## 代码边界

### `templates/base/_env.tpl`

- access：`write`
- operations：`update` `APPS.DEPLOYMENT.STRATEGY` 表达式与其注释
- writable-scopes：`APPS.DEPLOYMENT.STRATEGY` 常量及其紧邻注释

### `templates/api-resources/Apps/_DeploymentStrategy.tpl`

- access：`write`
- operations：`update` `rollingUpdate` 存在性判断、非 map 中断，以及整体契约注释与 `rollingUpdate` 字段注释中对应说明
- writable-scopes：`apps.deploymentStrategy` 的 `rollingUpdate` 读取段与文件级契约注释中的相关条目

### `templates/api-resources/Apps/_DeploymentSpec.tpl`

- access：`write`
- operations：`update` `strategy` 段的 map 直传、string 简写解析、捕获值在归一化时 `trimAll` 清洗、子模板空输出省略，以及契约注释与 `strategy` 字段注释中对应说明
- writable-scopes：`apps.deploymentSpec` 的 `strategy` 读取与渲染段、文件级契约注释中 `strategy` 相关条目

### `templates/api-resources/Apps/_RollingUpdateDeployment.tpl`

- access：`write`
- operations：`update` 撤销本 change 早前引入的额外引号折叠与 `if and` 合并判断，恢复既有取值形态；同时把文件级契约注释与字段注释恢复为与之匹配的表述
- writable-scopes：`apps.rollingUpdateDeployment` 的 `maxSurge`、`maxUnavailable` 读取段与文件级契约注释中的相关条目

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume` `base.get`

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume` `base.string.normalize`、`base.string.enum`、`base.isFromYamlError`

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume` `base.field`

### `templates/base/_types.tpl`

- access：`read`
- operations：`consume` `base.map`

## 验证设计

- 在 `/tmp/sd-kube-chart/` 新建的最小 application Chart 中加载四个 write boundary 与全部真实 read boundary，不使用同名 fixture。
- 字符串有效场景覆盖空格分隔、逗号分隔、混合分隔、仅 `type`、`type` 大小写不敏感、显式空字符串参数与两个参数均为空字符串，并断言输出与等价写法一致。
- 字符串失败场景覆盖缺少 `type`、非法 `type`、超过 3 段、`:`/`/`/`|`/`*`/`^`/`@`/`#` 分隔符与省略分隔符。
- map 场景覆盖原样透传、不补 `type`、空 map、`Recreate` 忽略 `rollingUpdate`、非 map `rollingUpdate` 在非 `Recreate` 下中断、空字符串与空 map 的 `rollingUpdate`。
- 子模板返回空输出的省略行为用 `{type: ""}` 一类输入间接覆盖，不额外构造 fixture。
