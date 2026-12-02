# APIService 模板设计

## 技术目标

- capability：`apiregistration.apiService`
- artifact-type：Helm 命名模板（library Chart）
- target：`templates/api-resources/Apiregistration/_APIService.tpl`

## 设计决策

### Decision: APIService 资源骨架

- requirements：`APIService 资源渲染`
- choice：固定输出 `apiVersion: "apiregistration.k8s.io/v1"` 与 `kind: "APIService"`，原地设置 `_kind=APIService`；按 `apiVersion`、`kind`、`metadata`、`spec` 顺序渲染；`metadata` 委托 `definitions.objectMeta`，`spec` 以原始 `.` 上下文委托 `apiregistration.apiServiceSpec`；不读取或输出 `status`。
- rationale：字段顺序来自本地 API v1.36 镜像；`_kind` 驱动 `definitions.objectMeta` 的 `apiservice` 名称模式；子模板返回无效 YAML 或空内容时由本模板中断。

### Decision: APIServiceSpec 字段边界

- requirements：`APIServiceSpec 字段处理`
- choice：按 `caBundle`、`group`、`groupPriorityMinimum`、`insecureSkipTLSVerify`、`service`、`version`、`versionPriority` 顺序处理；`group`、`groupPriorityMinimum`、`version`、`versionPriority` 缺失或为空即失败；`caBundle` 与 `insecureSkipTLSVerify` 缺失或为空时省略，`insecureSkipTLSVerify` 经 `base.bool` 归一化；`groupPriorityMinimum` 与 `versionPriority` 经 `base.int`，后者再用 `base.int.range` 校验下限 1。
- rationale：draft 已确认 required/optional 边界与 `versionPriority > 0`；类型与整数范围由 base 能力收口。

### Decision: service 多形态归一化

- requirements：`service 输入归一化`
- choice：`base.get` 取值后，非空内容经 `fromYaml` 恢复；`base.isFromYamlError` 为真时进入 string 简写分支，用 `base.string.normalize` 确认 string 后用 `K8S.SERVICE_REFERENCE` 全量匹配，按捕获组 1/2/3 提取 `name`、`namespace`、`port`，逐槽剥离 YAML 引号并构造 map；否则 `kindIs "map"` 时直接下传；其他类型失败。空字符串按 `base.get` 语义视为缺失；空 map 下传后由 `old.serviceReference` 的必填 `name` 校验失败。
- rationale：`base.get` 是统一多层取值入口；正则契约要求全量锚定且由拥有归一化边界的父模板解析；字符串简写与 map 必须收敛为同一 ServiceReference 输入。

### Decision: ServiceReference 字段渲染

- requirements：`ServiceReference 字段渲染`
- choice：`old.serviceReference` 接收归一化 map，按 `name`、`namespace`、`port` 顺序处理；`name` 必填，经 `base.string.normalize` 后由 `base.rfc` 按 RFC1035 校验；`namespace` 非空时以标量委托 `base.namespace` 归一化并按 RFC1123 校验，不使用 map 分支的 `default` 回退；`port` 经 `base.port` 校验并输出整数；`name` 与 `namespace` 以带引号标量输出。
- rationale：官方字段顺序、Service 名称的 RFC1035 约束与 `port` 范围来自 Kubernetes 语义；`base.rfc`、`base.namespace`、`base.port` 统一格式与范围校验；最小传参要求 `namespace` 以标量传递。

### Decision: 正则常量归属

- requirements：`service 输入归一化`
- choice：在 `templates/base/_env.tpl` 的 `K8S` 段新增 `SERVICE_REFERENCE`，值为 `"^\\s*([^,\\s]+)(?:[,\\s]+([^,\\s]+))?(?:[,\\s]+([^,\\s]+))?\\s*$"`。
- rationale：正则契约要求固定解析正则统一定义在 `base.env`，业务模板不得内联；新增独立常量不改变既有键行为，属于本 change 的实现依赖。

## 依赖契约

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`consume`
- input：可写 map 上下文，包含 `_kind=APIService` 与 ObjectMeta 字段
- output：ObjectMeta YAML 字段片段；非法或空名称中断；无 `labels` 且 `name` 含点号时由 `base.labels` 的默认 `name` 标签 RFC1035 校验中断；`namespace` 缺失时由 `base.namespace` 输出 `default`
- ownership：`definitions.objectMeta` 负责 metadata 字段内容与名称、标签、命名空间处理；`apiregistration.apiService` 负责 `metadata` 外层键及空输出保护；默认 `name` 标签与 `namespace` 默认值的约束由 `definitions.objectMeta` 与 `base.labels`/`base.namespace` 所有，本 change 不修改

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list [上下文, 点分路径, 强制类型, 合并模式, 必填, 别名, 调试]`
- output：YAML 字符串；缺失返回空输出，必填缺失中断
- ownership：`base.get` 负责数据源优先级、别名、合并与序列化；调用方负责字段生效条件、类型分支与错误保护

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list [键名, 已归一化值, 渲染模板或 quote, 允许值列表]`
- output：YAML 键值对；渲染结果为空时不输出
- ownership：`base.field` 负责单字段序列化、引号与枚举校验；调用方负责取值、归一化、生效条件与必填校验

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：map
- output：YAML map 字符串；非 map 中断
- ownership：`base.map` 负责 map 类型门禁与序列化；调用方负责恢复与空值判断

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：YAML 标量字符串
- output：解码后的 string；非法 YAML 或非 string 中断
- ownership：`base.string.normalize` 负责 YAML 标量解码；调用方负责 trim 与空值判断

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` 恢复结果
- output：`"true"` 或 `"false"` 字符串
- ownership：`base.isFromYamlError` 只识别解析错误 map；调用方负责后续类型分支

### Dependency: `base.int`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：int、int64、无小数 float64 或整数字符串
- output：十进制数字字符串；非法类型或小数中断
- ownership：`base.int` 负责整数类型归一化；调用方负责业务范围

### Dependency: `base.int.range`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：`list [数值, 最小值, 最大值]`
- output：校验通过的数值；越界中断
- ownership：`base.int.range` 负责数值区间校验；调用方决定业务上下限

### Dependency: `base.bool`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：bool 或字符串 `"true"` / `"false"`
- output：`"true"` 或 `"false"`；其他输入中断
- ownership：`base.bool` 负责布尔类型门禁；调用方负责字段生效条件

### Dependency: `base.port`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：数值或整数字符串
- output：1 至 65535 的 int；非法类型或越界中断
- ownership：`base.port` 负责端口形态与范围校验；调用方负责可选性与渲染

### Dependency: `base.rfc`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：string，或 `list [值, 模式]`，模式为 `1035`、`1123`、`1123sub`、`rbac`
- output：校验通过的字符串；不符合模式或非法入参中断
- ownership：`base.rfc` 负责格式与长度校验；调用方选择业务模式并负责空值判断

### Dependency: `base.namespace`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：namespace 标量字符串
- output：归一化为小写、去空白、去尾部连字符的 RFC1123 字符串；非法入参中断
- ownership：`base.namespace` 负责归一化与 RFC1123 校验；调用方负责可选性、空值判断，并以标量传入避免触发 map 分支的 `default` 回退

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`add`
- input：无
- output：可由 `fromYaml` 恢复的常量 Map，新增 `K8S.SERVICE_REFERENCE`
- ownership：`base.env` 负责常量结构与正则文本；`apiregistration.apiServiceSpec` 负责匹配、捕获与归一化

## 代码边界

### `templates/base/_env.tpl`

- access：`write`
- operations：在 `K8S` 常量段新增 `SERVICE_REFERENCE`
- writable-scopes：`K8S` 映射内的 `SERVICE_REFERENCE` 键

### `templates/api-resources/Old/_ServiceReference.tpl`

- access：`write`
- operations：新增 `old.serviceReference`
- writable-scopes：新文件及 `define "old.serviceReference"` 契约注释

### `templates/api-resources/Apiregistration/_APIServiceSpec.tpl`

- access：`write`
- operations：新增 `apiregistration.apiServiceSpec`
- writable-scopes：新文件及 `define "apiregistration.apiServiceSpec"` 契约注释

### `templates/api-resources/Apiregistration/_APIService.tpl`

- access：`write`
- operations：新增 `apiregistration.apiService`
- writable-scopes：新文件及 `define "apiregistration.apiService"` 契约注释

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`read`
- operations：consume `definitions.objectMeta`

### `templates/base/_get.tpl`

- access：`read`
- operations：consume `base.get`

### `templates/base/_field.tpl`

- access：`read`
- operations：consume `base.field`

### `templates/base/_types.tpl`

- access：`read`
- operations：consume `base.map`、`base.int`、`base.bool`

### `templates/base/_k8s.tpl`

- access：`read`
- operations：consume `base.rfc`、`base.namespace`

### `templates/base/_convert.tpl`

- access：`read`
- operations：consume `base.string.normalize`、`base.isFromYamlError`

### `templates/base/_validate.tpl`

- access：`read`
- operations：consume `base.int.range`、`base.port`

## 验证设计

- 最小有效输入：仅提供 ObjectMeta `name`（使用非点号值，或同时提供 `labels`）与 `group`、`groupPriorityMinimum`、`version`、`versionPriority`，断言固定资源身份、字段顺序、无 `status` 且可选字段省略。
- 较完整有效输入：增加 `caBundle`、`insecureSkipTLSVerify`、`service` map，`service.namespace` 使用混合大小写值，断言 APIServiceSpec 与 ServiceReference 的官方字段顺序及 namespace 归一化。
- service 字符串简写：分别覆盖仅 `name`、`name` + `namespace`、`name` + `namespace` + `port`，以及逗号、空格和混合分隔；空字符串按缺失不输出；断言与等价 map 输出一致。
- ServiceReference 名称与命名空间：`name` 非 RFC1035 失败；`namespace` 非 RFC1123 失败；`namespace` 缺失不输出 `default`。
- 关键失败输入：缺失 `spec`、缺失任一必填 spec 字段、`versionPriority` 为 0/负数/非整数、`service` 非法字符串、空 map、`service` 为 map/string 之外类型、`port` 越界、`name` 缺失；断言 `helm template` 中断并给出对应字段。
- 全部场景在 `/tmp/sd-kube-chart/` 新建的最小 application Chart 中加载当前 change 的模板与真实 base、definitions 依赖后实际执行 `helm template`。
