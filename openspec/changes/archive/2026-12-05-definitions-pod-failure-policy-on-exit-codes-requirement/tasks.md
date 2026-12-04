# definitions.podFailurePolicyOnExitCodesRequirement 任务

## 实施

- [x] T1 `templates/base/_collection.tpl`：新增 `base.slice.ascending`，入参为 `list <数值 slice> <严格 bool>`，非 slice、元素非 int/int64/整值 float64 或顺序不满足时以 `[base.slice.ascending]` 前缀中断，通过时以 `toYamlPretty` 返回同一列表；新增 `base.slice.excludes`，入参为 `list <slice> <禁止值 slice>`，任一元素命中禁止值时以 `[base.slice.excludes]` 前缀中断，通过时以 `toYamlPretty` 返回同一列表；两者均写整体契约注释；对应 `严格递增下沉为公共能力`、`零值约束按归一化 operator 判定`、`新能力置于 base 集合层`。
- [x] T2 `templates/api-resources/Definitions/_PodFailurePolicyOnExitCodesRequirement.tpl`：新增 define 与整体契约注释，按 `containerName` → `operator` → `values` 顺序串行处理：`containerName` 经 `base.get` 可选取值、`base.string.normalize` 解码并 `trim` 后为空则省略、非空经 `base.rfc` 的 `1123` 校验并以 `quote` 输出；`operator` 经 `base.get` 必填、`base.string.normalize`、`trim`、`base.string.enum` 归一后以 `base.field` 的枚举列表输出；`values` 经 `base.get` 必填、`fromYamlArray` 与 `base.isFromYamlArrayError`、`base.int.range` 的 1-255 数量校验、逐项 `base.int.positive` 归一为 `int` 收集，`In` 时再经 `base.slice.excludes (list $values (list 0))`，最后经 `base.slice.ascending (list $values true)` 并以 `base.slice` 输出；对应 `单文件按官方顺序串行输出`、`containerName 复用容器名规则`、`operator 三段归一`、`values 归一化复用 base.int.positive`、`失败消息前缀按归属划分`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小 application Chart（真实 `templates/base/`、`_PodFailurePolicyOnExitCodesRequirement.tpl`，无 fixture）：三字段齐全时 `/opt/homebrew/bin/helm template` 输出顺序为 `containerName`、`operator`、`values`；省略 `containerName` 时输出从 `operator` 开始。
- [x] V2 同上：`containerName` 为 `worker-1` 时渲染成功；为 `Worker`、64 个合法字符、含下划线时渲染失败；为 `"   "` 时渲染成功且输出不含 `containerName`。
- [x] V3 同上：`operator` 为 `NotIn`、`in`、`NOTIN` 时分别输出 `NotIn`、`In`、`NotIn`；缺失、为 `null`、为 `"   "`、为 `Equals` 时渲染失败，非枚举失败消息包含 `In`、`NotIn`。
- [x] V4 同上：`values` 为 `[1, "137", 255]` 输出三项整数；为 `["0137"]` 输出 `137`；为 `[]`、`null`、缺失、空字符串与字符串、map 等非数组类型时渲染失败；含 `1.5`、`"1.5"`、`-1`、`"-1"`、`"+3"`、`""`、`"abc"` 时渲染失败；1 项与 255 项渲染成功；256 项渲染失败并给出元素数量。
- [x] V5 同上：`operator` 为 `In` 且 `values` 含 `0` 时渲染失败；为 `in` 且含 `0` 时渲染失败；为 `NotIn` 且 `values` 为 `[0, 137]` 时渲染成功并输出 `0`。
- [x] V6 同上：`values` 为 `[1, 137, 255]` 渲染成功且顺序一致；为 `[1, 1, 2]`、`[1, "1"]`、`[137, 1]` 时分别渲染失败。
- [x] V7 同上：上下文额外包含 `foo` 时渲染不中断且输出不含 `foo`；成功输出不含 `onExitCodes`、`rules`、`status`、`apiVersion`、`kind`。
- [x] V8 同上（仅加载真实 `templates/base/`）：`base.slice.ascending` 对 `[1 2 3]`、`[1 3]` 严格模式通过，对 `[1 1]`、`[3 2]`、非 slice 入参、含非数值元素中断；`base.slice.excludes` 对 `[1 2]` + `[0]` 通过，对 `[0 1]` + `[0]` 与非 slice 入参中断。
- [x] V9 静态检查两个写文件的注释位置、空白、冲突标记、块开闭与文件末尾换行；不声明完整 Chart 发布检查。
