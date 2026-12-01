# 更新策略双零校验修复设计

## 技术目标

- capability：`apps.deploymentStrategy` 的 `rollingUpdate` 双零校验
- artifact-type：Helm 命名模板（Kubernetes 资源字段片段）
- target：`templates/api-resources/Apps/_DeploymentStrategy.tpl` 中的 `apps.deploymentStrategy`

- capability：`definitions.daemonSetUpdateStrategy` 的 `rollingUpdate` 双零校验
- artifact-type：Helm 命名模板（Kubernetes 共享结构字段片段）
- target：`templates/api-resources/Definitions/_DaemonSetUpdateStrategy.tpl` 中的 `definitions.daemonSetUpdateStrategy`

- capability：`apps.rollingUpdateDeployment` 移除双零省略
- artifact-type：Helm 命名模板（Kubernetes 资源字段片段）
- target：`templates/api-resources/Apps/_RollingUpdateDeployment.tpl` 中的 `apps.rollingUpdateDeployment`

- capability：`apps.rollingUpdateDaemonSet` 移除双零省略
- artifact-type：Helm 命名模板（Kubernetes 资源字段片段）
- target：`templates/api-resources/Apps/_RollingUpdateDaemonSet.tpl` 中的 `apps.rollingUpdateDaemonSet`

## 设计决策

### Decision: 双零校验归属策略孙模板

- requirements：`rollingUpdate 渲染条件`、`DaemonSetUpdateStrategy 渲染条件与枚举`
- choice：在 `apps.deploymentStrategy` 的 `ne $type "Recreate"` 分支和 `definitions.daemonSetUpdateStrategy` 的 `ne $type "OnDelete"` 分支内，于 `rollingUpdate` 通过 map 校验且非空之后、委托滚动更新模板之前读取并校验 `maxSurge` 与 `maxUnavailable`。
- rationale：spec 把双零拒绝定义为两个策略能力的失败边界；复用既有分支可以保持 `Recreate`/`OnDelete` 不读取 `rollingUpdate` 以及非 map 立即中断的现状，避免引入 `maxSurge`、`maxUnavailable` 之外的校验。

### Decision: 零值判据按字符折叠

- requirements：`rollingUpdate 渲染条件`、`DaemonSetUpdateStrategy 渲染条件与枚举`
- choice：每个取值先去外层引号并 `trim`，再以 `and <取值> (ne (trimSuffix "%" <取值>) "") (eq (trimAll "0" (trimSuffix "%" <取值>)) "")` 判定数值等价于 0；不解析数字，也不新增 `base.env` 正则常量。
- rationale：`trimAll "0"` 一次覆盖 `0`、`00`、`0%`、`00%`；要求 `trimSuffix "%"` 后非空可排除 `%` 这类非法形态，使形态错误仍由滚动更新模板按既有消息中断；字符判定不需要共享常量，避免扩大 change 对 `base.env` 的写边界。

### Decision: 取值归一化与渲染一致

- requirements：`rollingUpdate 渲染条件`、`DaemonSetUpdateStrategy 渲染条件与枚举`
- choice：以已恢复的 `rollingUpdate` map 为上下文调用 `base.get` 读取 `maxSurge` 与 `maxUnavailable`，再用 `SYS.YAML_QUOTED` 剥离外层引号并 `trim`；空输出按缺失处理。
- rationale：`base.get` 已承担 `<字段>Alias` 优先、显式 `null` 为空与原生浮点归一化；与滚动更新模板读取同一 map 的同一能力，可保证校验看的值与实际渲染的值一致。

### Decision: 错误消息各自持有

- requirements：`rollingUpdate 渲染条件`、`DaemonSetUpdateStrategy 渲染条件与枚举`
- choice：两个策略模板各自用字面量 `fail` 输出 `[apps.deploymentStrategy] rollingUpdate: maxSurge and maxUnavailable must not both be 0, got '<maxSurge>' and '<maxUnavailable>'` 与 `[definitions.daemonSetUpdateStrategy] rollingUpdate: maxSurge and maxUnavailable must not both be 0, got '<maxSurge>' and '<maxUnavailable>'`；不新增共享校验模板。
- rationale：spec 要求两个能力分别以自己的前缀中断并同时指出两个字段；共享模板会让两个能力共用同一实现，无法保持消息来源可区分。

### Decision: 滚动更新模板移除双零省略

- requirements：`滚动更新参数渲染`、`RollingUpdateDaemonSet 取值`
- choice：删除 `apps.rollingUpdateDeployment` 与 `apps.rollingUpdateDaemonSet` 中包住两字段渲染的 `if not (and ... trimAll ...)` 判断，改为各自对非空取值直接调用 `base.field`。
- rationale：双零判断上移后，该分支在策略调用链上不可达，且与策略模板的中断策略相互矛盾；移除后拒绝策略只有一处来源，直接调用时按 spec 各自渲染两个字段。

### Decision: 契约注释同步

- requirements：`rollingUpdate 渲染条件`、`rollingUpdate 委托渲染`、`DaemonSetUpdateStrategy 渲染条件与枚举`、`滚动更新参数渲染`、`RollingUpdateDaemonSet 取值`
- choice：同步修改两个策略模板文件级契约注释中的 `rollingUpdate` 行为与边界条目，以及两个滚动更新模板文件级契约注释与字段注释中的双零表述。
- rationale：契约注释是该模板对调用方的本地说明，必须与 spec 的失败边界和直接调用行为一致；除这些条目外不改动相邻内容。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list <rollingUpdate map> "maxSurge"` 与 `list <rollingUpdate map> "maxUnavailable"`
- output：YAML 文本；缺失、显式 `null` 与空字符串为空输出；非空同级 `<字段>Alias` 优先于规范键
- ownership：提供取值、别名与空值归并；两个策略模板负责零值判据与失败消息

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`consume`
- input：空 string `""`
- output：可由 `fromYaml` 恢复的非空 YAML map；本 change 只读取既有 `SYS.YAML_QUOTED`
- ownership：提供集中常量；两个策略模板负责剥离外层引号与 `trim`

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list "maxSurge" <取值> "base.rollingUpdate"` 与 `list "maxUnavailable" <取值> "base.rollingUpdate"`
- output：字段 YAML；渲染为空时不输出
- ownership：负责字段序列化与渲染路由；滚动更新模板负责字段生效条件

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`base.get` 返回的 `type` 文本
- output：解码后的 string；空与 `null` 返回空字符串，非 string 标量中断
- ownership：只做 YAML 标量解码；策略模板负责 `trim` 与枚举判断

### Dependency: `base.string.enum`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`list <已 trim 的 type> (list "Recreate" "RollingUpdate")` 或 `(list "OnDelete" "RollingUpdate")`
- output：允许值列表中的官方拼写；未命中中断
- ownership：提供官方拼写归一化；策略模板负责调用时机

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：任意 `fromYaml` 返回值
- output：string boolean，仅错误 map 返回 `"true"`
- ownership：识别 Helm YAML 错误形态；策略模板负责非 map 失败消息

### Dependency: `apps.rollingUpdateDeployment`

- availability：`existing`
- source：`templates/api-resources/Apps/_RollingUpdateDeployment.tpl`
- operation：`update`
- input：`apps.deploymentStrategy` 传入的非空 `rollingUpdate` map，`maxSurge`、`maxUnavailable` 可能缺失、为 `null`、为 0 或其他合法 IntOrString 取值
- output：RollingUpdateDeployment YAML map；两字段均无有效取值时返回空输出；形态非法或 `maxUnavailable` 百分比超过 `100%` 时中断
- ownership：负责 `maxSurge`、`maxUnavailable` 的取值形态校验与渲染；本 change 移除其双零省略，双零拒绝由 `apps.deploymentStrategy` 负责

### Dependency: `apps.rollingUpdateDaemonSet`

- availability：`existing`
- source：`templates/api-resources/Apps/_RollingUpdateDaemonSet.tpl`
- operation：`update`
- input：`definitions.daemonSetUpdateStrategy` 传入的非空 `rollingUpdate` map，`maxSurge`、`maxUnavailable` 可能缺失、为 `null`、为 0 或其他合法 IntOrString 取值
- output：RollingUpdateDaemonSet YAML map；两字段均无有效取值时返回空输出；形态非法或 `maxUnavailable` 百分比超过 `100%` 时中断
- ownership：负责 `maxSurge`、`maxUnavailable` 的取值形态校验与渲染；本 change 移除其双零省略，双零拒绝由 `definitions.daemonSetUpdateStrategy` 负责

## 代码边界

### `templates/api-resources/Apps/_DeploymentStrategy.tpl`

- access：`write`
- operations：`add` 定义体顶部的 `base.env` 常量读取与 `rollingUpdate` 双零校验块；`update` 文件级契约注释中的 `rollingUpdate` 行为、边界条目与 `rollingUpdate` 字段注释
- writable-scopes：`apps.deploymentStrategy` 定义体顶部的常量读取、`ne $type "Recreate"` 分支内 `rollingUpdate` 校验与非空判断段，以及文件级契约注释和 `rollingUpdate` 字段注释中的相关条目

### `templates/api-resources/Definitions/_DaemonSetUpdateStrategy.tpl`

- access：`write`
- operations：`add` 定义体顶部的 `base.env` 常量读取与 `rollingUpdate` 双零校验块；`update` 文件级契约注释中的 `rollingUpdate` 行为、边界条目与 `rollingUpdate` 字段注释
- writable-scopes：`definitions.daemonSetUpdateStrategy` 定义体顶部的常量读取、`ne $type "OnDelete"` 分支内 `rollingUpdate` 校验与非空判断段，以及文件级契约注释和 `rollingUpdate` 字段注释中的相关条目

### `templates/api-resources/Apps/_RollingUpdateDeployment.tpl`

- access：`write`
- operations：`remove` 包住两个字段渲染的双零判断；`update` 文件级契约注释中的行为与边界条目、字段注释
- writable-scopes：`apps.rollingUpdateDeployment` 定义体末尾的字段渲染段，以及文件级契约注释和字段注释中的相关条目

### `templates/api-resources/Apps/_RollingUpdateDaemonSet.tpl`

- access：`write`
- operations：`remove` 包住两个字段渲染的双零判断；`update` 文件级契约注释中的行为与边界条目、字段注释
- writable-scopes：`apps.rollingUpdateDaemonSet` 定义体末尾的字段渲染段，以及文件级契约注释和字段注释中的相关条目

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume` `base.get`

### `templates/base/_env.tpl`

- access：`read`
- operations：`consume` `base.env` 的 `SYS.YAML_QUOTED`

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume` `base.field`

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume` `base.string.normalize`、`base.string.enum`、`base.isFromYamlError`

## 验证设计

- 在 `/tmp/sd-kube-chart/` 新建的最小 application Chart 中加载四个 write boundary 与全部真实 read boundary，不使用同名 fixture 替代。
- Deployment 链路经 `apps.deployment` 渲染 `strategy`，覆盖 `{maxSurge: 0, maxUnavailable: 0}`、`{maxSurge: "0%", maxUnavailable: "00%"}`、`{maxSurge: 0, maxUnavailable: "0%"}`、`{maxSurge: "0", maxUnavailable: "00%"}` 与 `{maxSurgeAlias: 0, maxSurge: 5, maxUnavailable: 0}`，确认以 `[apps.deploymentStrategy]` 前缀中断且消息同时指出两个字段。
- DaemonSet 链路经 `apps.daemonSet` 渲染 `updateStrategy`，覆盖上述同样的双零写法，确认以 `[definitions.daemonSetUpdateStrategy]` 前缀中断。
- 两条链路分别覆盖单零、两侧缺失、两侧均非零与字符串简写 `RollingUpdate 0 0`、`OnDelete 0 0`，确认单零照常渲染、缺失与均非零不失败、`OnDelete` 仍忽略 `rollingUpdate`。
- 直接调用 `apps.rollingUpdateDeployment` 与 `apps.rollingUpdateDaemonSet` 覆盖双零与单零，确认双零各自渲染两个字段且不中断、单零行为不变；同时覆盖 `maxUnavailable: "101%"` 与 `maxSurge: "abc"`，确认形态错误仍由各自滚动更新模板中断。
- 静态检查四个 write boundary 的注释、空白、冲突标记与文件末尾单换行，并检索确认双零判断只存在于两个策略模板。
