# definitions.podFailurePolicyOnPodConditionsPattern 任务

## 实施

- [x] T1 `templates/api-resources/Definitions/_PodFailurePolicyOnPodConditionsPattern.tpl`：新增 define 与整体契约注释，按 `status` → `type` 顺序串行处理：`status` 先用 `hasKey` 判定 `status` 与 `statusAlias` 存在性，再经 `base.get` 可选、`base.string.normalize` 解码并 `trim`，为空且键存在时以本层前缀中断、键缺失时省略，非空时以 `base.field` 的 `quote` 与允许值列表 `True`、`False`、`Unknown` 输出；`type` 经 `base.get` 必填、`base.string.normalize`、`trim`、空值以本层前缀中断，非空经 `base.labelKey` 语法校验后以 `base.field` 的 `quote` 输出；对应 `单文件按官方顺序串行输出`、`status 键存在性独立于取值判定`、`status 不经大小写不敏感归一化`、`type 语法校验复用 base.labelKey`、`失败消息前缀按归属划分`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小 application Chart（真实 `templates/base/`、`_PodFailurePolicyOnPodConditionsPattern.tpl`，无 fixture）：`status` 与 `type` 均有效时 `/usr/local/bin/helm template` 输出顺序为 `status`、`type`；省略 `status` 时输出只含 `type`。
- [x] V2 同上：`status` 为 `True`、`False`、`Unknown` 时渲染成功且输出带引号；为 `true`、`TRUE`、`false`、`unknown`、`Maybe` 时渲染失败，失败消息包含 `True`、`False`、`Unknown`。
- [x] V3 同上：`status` 键缺失时渲染成功且输出不含 `status`；键存在且为 `null`、`""`、`"   "` 时分别渲染失败并指出 `status`。
- [x] V4 同上：`type` 为 `Ready`、`DisruptionTarget`、`example.com/Ready` 时渲染成功且保持原始拼写；缺失、`null`、`""`、`"   "` 时分别渲染失败并指出 `type`。
- [x] V5 同上：`type` 为 `-bad`、`bad-`、`bad name`、`a/b/c`、64 字符名称段、`Example.COM/Ready`、`-bad/Ready` 时分别渲染失败并指出 `type`。
- [x] V6 同上：上下文额外包含 `foo` 时渲染不中断且输出不含 `foo`；成功输出不含 `onPodConditions`、`rules`、`apiVersion`、`kind`。
- [x] V7 同上：`definitions.podFailurePolicyRule` 以 `action` 加单元素 `onPodConditions` 调用时渲染成功，`onPodConditions` 元素内容来自本模板。
- [x] V8 静态检查写文件的注释位置、空白、冲突标记、块开闭与文件末尾换行；不声明完整 Chart 发布检查。
