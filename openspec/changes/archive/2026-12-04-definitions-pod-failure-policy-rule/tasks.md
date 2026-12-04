# definitions.podFailurePolicyRule 任务

## 实施

- [x] T1 `templates/api-resources/Definitions/_PodFailurePolicyRule.tpl`：新增 define `definitions.podFailurePolicyRule` 与整体契约注释，`action` 经 `base.get` 必填取值、`base.string.normalize` 解码并 `trim`、`base.string.enum` 归一后由 `base.field` 带引号输出；`onExitCodes` 与 `onPodConditions` 以 `hasKey` 或非空序列化值作为出现信号做恰好一个判定，生效值经包装恢复、`kindIs "invalid"` 拒绝后分别做空 object 拒绝与 1 至 20 数量门禁，逐项委托子模板并经 `base.isFromYamlError` 解析保护后以 `base.map`、`base.slice` 输出；对应 `单文件承载并经 base.field 输出`、`action 三段归一`、`按键存在的互斥计数`、`互斥字段的生效值恢复`、`onExitCodes 空值拒绝与委托`、`onPodConditions 数量门禁与逐项委托`、`数量校验统一写法`、`子模板错误只做解析保护`。
- [x] T2 `templates/api-resources/Definitions/_PodFailurePolicy.tpl`：把 `rules` 数量校验统一为 `$count := len $_rules` 单次取值与 `or (lt $count 1) (gt $count 20)` 条件，失败消息复用 `$count`；删除逐项委托后不可达的空内容判断，只保留解析保护；同步整体契约注释与字段注释；对应 `数量校验统一写法`、`删除不可达的空内容判断`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小 Chart（真实 `templates/base/`、`_PodFailurePolicyRule.tpl`，两个子模板使用同名 fixture 回显上下文）：`action` 为 `FailJob`、`failindex`、`COUNT` 时 `/opt/homebrew/bin/helm template` 渲染成功，输出分别为带引号的 `FailJob`、`FailIndex`、`Count`。
- [x] V2 同上：`action` 缺失、为 `null`、为 `"   "`、为 `Abort` 时渲染失败并指出 `action`，非枚举失败消息包含 `Count`、`FailIndex`、`FailJob`、`Ignore`。
- [x] V3 同上：只提供 `onExitCodes`、只提供 `onPodConditions` 时渲染成功且输出不含另一个互斥字段；两个字段并存、都缺失、`onExitCodes` 为 `null` 且并存 `onPodConditions`、提供非空 `onExitCodesAlias` 且并存 `onPodConditions` 时渲染失败，失败消息包含实际字段名或指明必须提供一个。
- [x] V4 同上：`onExitCodes` 为原生 map 时输出以 `onExitCodes` 为顶层键；`{}`、`null`、string 分别渲染失败并指出 `onExitCodes`。
- [x] V5 同上：`onPodConditions` 提供 1 项、3 项、20 项时渲染成功，输出顺序与输入一致且项数相同；`[]` 与 21 项分别渲染失败并给出元素数量；元素为 string 时渲染失败并指出 `onPodConditions[<index>]`；string、number、object 输入渲染失败并指出 `onPodConditions`。
- [x] V6 同上：上下文额外包含 `foo` 时渲染不中断且输出不含 `foo`；成功输出不含 `podFailurePolicy`、`rules`、`status`、`apiVersion`、`kind`。
- [x] V7 同上（加载真实 `_PodFailurePolicy.tpl` 与 `definitions.podFailurePolicyRule` 同名 fixture）：`rules` 20 项渲染成功；21 项以 `[definitions.podFailurePolicy] rules: must contain 1-20 items, got '21'` 中断；空数组以 `[base.get] 'rules'` 中断。
- [x] V8 同上（加载真实 `_PodFailurePolicy.tpl`、真实 `_PodFailurePolicyRule.tpl` 与两个孙级同名 fixture）：`rules` 中 4 种合法 `action` 均渲染成功并输出对应官方拼写；把子模板 fixture 替换为返回非法 YAML 时以 `[definitions.podFailurePolicy] rules[0]: definitions.podFailurePolicyRule returned invalid YAML` 中断；不验证已删除的空输出分支。
- [x] V9 静态检查两个写文件 `templates/api-resources/Definitions/_PodFailurePolicy.tpl` 与 `templates/api-resources/Definitions/_PodFailurePolicyRule.tpl` 的注释位置、空白、冲突标记、块开闭与文件末尾换行；均无冲突标记、无 tab、无 CRLF、块开闭匹配且末尾单换行；不声明完整 Chart 发布检查。
