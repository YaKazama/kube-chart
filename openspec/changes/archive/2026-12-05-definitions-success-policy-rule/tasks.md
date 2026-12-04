# definitions.successPolicyRule 任务

## 实施

- [x] T1 `templates/api-resources/Definitions/_SuccessPolicyRule.tpl`：新增 define 与整体契约注释；先以 `succeededCount` 经 `base.scalar` 分类后的文本与 `succeededIndexes` 经 `base.string.normalize` + `trim` 后的文本共同判定至少提供一个，再按 `succeededCount`（`base.int` → `base.int.range` 下限 1 → `base.field` 的 `base.int`）与 `succeededIndexes`（`nospace` 拒绝内部空白、`splitList` 分段、`TYPES.POSITIVE_INT` 校验、区间 `a <= b`、上界小于 `completions`、`base.field` 的 `quote`）顺序串行处理，最后以增量区间合并计算去重总数并比较 `succeededCount`；`completions` 经 `base.get` 读取且缺失取 1；对应 `单文件按官方顺序串行输出`、`succeededCount 复用正整数能力并显式拒绝 0`、`succeededIndexes 用既正常量做逐段校验`、`索引去重总数用增量区间合并`、`字段存在性完全由取值结果判定`、`失败消息前缀按校验阶段划分`。
- [x] T2 `templates/api-resources/Definitions/_SuccessPolicy.tpl`：在 `rules` 逐项委托段读取并归一化 `completions` 一次（缺失不注入），对每个规则元素 `mustDeepCopy` 后注入该键再委托 `definitions.successPolicyRule`；同步更新整体契约中 `rules` 行为说明与入参说明；对应 `completions 逐层注入而非读取全局上下文`。
- [x] T3 `templates/api-resources/Batch/_JobSpec.tpl`：在 `successPolicy` 非空分支内解析 `completions`（缺失取 1）并 `set` 进 `$successPolicy` 后再委托；同步更新该字段注释与整体契约中 `successPolicy` 条目；对应 `completions 逐层注入而非读取全局上下文`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小 application Chart（真实 `templates/base/`、`_SuccessPolicyRule.tpl`、`_SuccessPolicy.tpl`、`_JobSpec.tpl`，`core.podTemplateSpec` 与 `definitions.podFailurePolicy` 同名 fixture）：`succeededCount` 为 `1`（原生整数）、`"3"` 时 `/opt/homebrew/bin/helm template` 渲染成功并以 integer 输出；为 `0`、`"0"`、`-1`、`1.5`、`"1.5"` 时渲染失败。
- [x] V2 同上：两字段齐全时输出顺序为 `succeededCount`、`succeededIndexes` 且后者带引号；成功输出不含 `completions`、`successPolicy`、`rules`、`apiVersion`、`kind`；上下文额外包含 `foo` 时渲染不中断且不输出 `foo`。
- [x] V3 同上（每组均同时提供 `succeededCount` 以保证通过存在性判定）：`succeededIndexes` 为 `0`、`0,2-4`、`3-3` 时渲染成功并保持原始文本；为 `"0, 2-4"`、`"0;2"`、`"a"`、`"+1"`、`"0,,2"`、`"0,"`、`"5-2"`、`"1-2-3"`、`"-1"` 时渲染失败并指出 `succeededIndexes`；未加引号而解码为整数的 `0` 由标量解码能力中断。
- [x] V4 同上：`completions` 为 `3` 时 `succeededIndexes` 为 `0,2` 渲染成功、为 `0,3` 与 `1-3` 渲染失败；未提供 `completions` 时 `0` 成功、`1` 失败；`completions` 为 `0` 时 `0` 失败。
- [x] V5 同上：`succeededIndexes` 为 `0-2` 时 `succeededCount` 为 `3` 成功、为 `4` 失败并指出 `succeededCount`；`0-4` 与 `2` 成功；`0-2,1-3` 与 `4` 成功、与 `5` 失败。
- [x] V6 同上：两字段均缺失时渲染失败且失败消息以 `[definitions.successPolicyRule]` 开头；只提供 `succeededCount: ""`、只提供 `succeededIndexes: ""` 或只提供 `succeededIndexes: "   "` 时均渲染失败并报「至少需要其一」；`succeededCount` 为 `0` 且 `succeededIndexes` 为 `5-2` 时渲染失败，失败消息来自 `succeededCount` 的正整数范围校验且不含 `succeededIndexes`；`succeededIndexes` 经 `.Values` 提供且 `succeededCount` 同时提供时，内部空白仍以 `succeededIndexes` 路径中断。
- [x] V7 同上：`batch.jobSpec` 的 `successPolicy.rules` 使用真实 `_SuccessPolicy.tpl` 与 `_SuccessPolicyRule.tpl`，同层 `completions` 为 `3` 且规则 `succeededIndexes` 为 `2` 时渲染成功、为 `3` 时渲染失败；`completions` 缺失时规则 `succeededIndexes` 为 `0` 成功、为 `1` 失败。
- [x] V8 静态检查三个写文件的注释位置、空白、冲突标记、块开闭与文件末尾换行；不声明完整 Chart 发布检查。
