# definitions.podFailurePolicyOnPodConditionsPattern 设计

## 技术目标

- capability：`definitions.podFailurePolicyOnPodConditionsPattern`
- artifact-type：Kubernetes 结构命名模板
- target：`templates/api-resources/Definitions/_PodFailurePolicyOnPodConditionsPattern.tpl`

## 设计决策

### Decision: 单文件按官方顺序串行输出

- requirements：`definitions.podFailurePolicyOnPodConditionsPattern 字段渲染`
- choice：全部逻辑写入单个 `define`；按 `status` → `type` 顺序"先算后输出"，每个字段判定通过后立即以 `base.field` 输出，不累积片段变量、不排序。
- rationale：本地 v1.36 镜像中 `PodFailurePolicyOnPodConditionsPattern` 字段表顺序为 `status`、`type`；串行输出天然满足该顺序，且单结构仅两个字段，无需片段拼接。

### Decision: status 键存在性独立于取值判定

- requirements：`status 可选枚举渲染`
- choice：以 `hasKey` 在该 change 输入 map 上分别检查 `status` 与同级 `statusAlias` 得到 `$statusPresent`；取值仍走 `base.get` 可选模式并交 `base.string.normalize` 解码、`trim`；解码后为空且 `$statusPresent` 为真时以本层前缀中断，为空且键缺失时省略该字段。
- rationale：`base.get` 将显式 `null` 视为未命中并继续回溯低优先级数据源，`allowEmpty=false` 只覆盖空字符串而不覆盖 `null`，二者都无法单独表达「键存在但值为 `null` 必须中断」。已实测 `hasKey (dict "status" nil) "status"` 为真、`kindOf` 为 `invalid`、`base.get` 返回空输出，因此存在性判断必须前置且不依赖取值结果。存在性范围限定在输入 map 本身，与「上下文：原生 map」的输入契约一致。

### Decision: status 不经大小写不敏感归一化

- requirements：`status 可选枚举渲染`、`输出范围与失败消息归属`
- choice：`base.get` → `base.string.normalize` → `trim` 后直接交给 `base.field (list "status" $status "quote" (list "True" "False" "Unknown"))`，跳过 `base.string.enum`。
- rationale：draft 明确要求严格区分大小写，这是工程规则「先经 `base.string.enum` 归一化再交 `base.field` 终检」的已确认例外；`base.field` 的允许值列表本身按 `toString` 精确比较且失败消息携带合法值列表，可直接承担终检与合法范围提示。`quote` 必须保留，否则 `True`、`False` 会被 YAML 解析为布尔值。

### Decision: type 语法校验复用 base.labelKey

- requirements：`type 必填与语法校验`
- choice：`base.get` 必填取值 → `base.string.normalize` 解码 → `trim` → 去除空白后为空时以本层前缀中断 → `base.labelKey (list $type "definitions.podFailurePolicyOnPodConditionsPattern" "type")` 校验语法 → `base.field` 的 `quote` 输出。
- rationale：已核对 `base.labelKey` 的名称段 `KEY_NAME_FOR_APPS` 与给定的名称正则等价（字母数字首尾、中间 `-`、`_`、`.`、1–63 字符），前缀段 `KEY_PREFIX_FOR_APPS` 与「小写 DNS 子域名」等价并额外校验总长 ≤253，且拒绝多于一个 `/`；实测 `example.com/Ready` 通过、`-bad` 与 `Example.COM/Ready` 中断，失败消息携带本模板名与路径 `type`。复用避免在结构模板内重复一份正则常量与校验逻辑。

### Decision: 失败消息前缀按归属划分

- requirements：`输出范围与失败消息归属`
- choice：只在 `status` 键存在但值为空与 `type` 去除空白后为空两处由本模板 `fail`，使用 `[definitions.podFailurePolicyOnPodConditionsPattern]` 前缀并携带字段路径；`type` 缺失或为 `null` 由 `base.get` 必填模式中断并保留其前缀；其余校验一律 `include` 公共模板，其前缀与消息不被包装或改写。
- rationale：`type` 语法失败由 `base.labelKey` 以本模板名与路径 `type` 报错，`status` 枚举失败由 `base.field` 报错并给出合法列表，前缀归属与职责归属一致，同一规则不在两处重复报错。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list <上下文> "status"`；`list <上下文> "type" (dict "required" true)`。
- output：YAML 字符串；必填路径缺失或为空时中断；可选路径未命中时为空输出。
- ownership：依赖层负责数据源优先级、`<叶子>Alias` 识别、必填校验与序列化；本层负责解码、键存在性、空值判定与结构校验。

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`base.get` 返回的 `status`、`type` 原始文本。
- output：解码后的 string；空输入返回空字符串，非 string 标量或非法 YAML 标量时中断。
- ownership：只负责标量解码；本层负责 `trim` 与后续判定。

### Dependency: `base.labelKey`

- availability：`existing`
- source：`templates/base/_k8s.tpl`
- operation：`consume`
- input：`list <已 trim 的 type> "definitions.podFailurePolicyOnPodConditionsPattern" "type"`。
- output：校验通过的键字符串；名称段不合规、前缀段不合规、超过一个 `/` 或前缀超过 253 字符时中断，语法失败消息使用本模板名与路径 `type`。
- ownership：只负责标签键语法与长度校验；本层负责何时调用、必填判空与输出形态。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list "status" <已校验 status> "quote" (list "True" "False" "Unknown")`；`list "type" <已校验 type> "quote"`。
- output：带缩进的单字段 YAML；允许值列表未命中时中断并给出合法值。
- ownership：只负责字段序列化、允许值终检与引号标记；本层负责字段生效条件与错误上下文。

## 代码边界

### `templates/api-resources/Definitions/_PodFailurePolicyOnPodConditionsPattern.tpl`

- access：`write`
- operations：`add` 文件本身、整体契约注释与 `define "definitions.podFailurePolicyOnPodConditionsPattern"`。
- writable-scopes：新建文件的全部内容。

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume` `base.get`。

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume` `base.string.normalize`。

### `templates/base/_k8s.tpl`

- access：`read`
- operations：`consume` `base.labelKey`。

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume` `base.field`。

## 验证设计

- 在 `/tmp/sd-kube-chart/` 新建最小 application Chart，加载 `_PodFailurePolicyOnPodConditionsPattern.tpl` 与真实 `templates/base/`，无 fixture，因为本模板不依赖未实现的子树。
- 字段顺序：`status`、`type` 齐全时按该顺序输出；省略 `status` 时输出只含 `type`。
- `status` 取值：`True`、`False`、`Unknown` 分别以带引号标量输出；`true`、`TRUE`、`false`、`unknown`、`Maybe` 分别中断且失败消息含三个合法值；键缺失时不输出且不失败；键存在且为 `null`、`""`、`"   "` 时分别中断。
- `type` 取值：`Ready`、`DisruptionTarget`、`example.com/Ready` 渲染成功且保持原始拼写；缺失、`null`、`""`、`"   "` 分别中断；`-bad`、`bad-`、`bad name`、`a/b/c`、64 字符名称段、`Example.COM/Ready`、`-bad/Ready` 分别中断并指出 `type`。
- 输出范围：额外 `foo` 键不中断且不输出；成功输出不含 `onPodConditions`、`rules`、`apiVersion`、`kind`。
- 父模板集成：`definitions.podFailurePolicyRule` 的 `onPodConditions` 单元素路径经本模板渲染成功，验证现有委托点由缺失恢复为可用；不修改父模板。
- 静态检查写文件的注释位置、空白、冲突标记、块开闭与文件末尾换行；本 change 不声明完整 Chart 发布检查。
