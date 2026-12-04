# definitions.successPolicy 任务

## 实施

- [x] T1 `templates/api-resources/Definitions/_SuccessPolicy.tpl`：新增 define 与整体契约注释，`rules` 经 `base.get` 必填模式取值、`fromYamlArray` 恢复并排除解析错误后，以 `or (lt $count 1) (gt $count 20)` 校验 1-20 区间；逐项 `kindIs "map"` 门禁后以元素自身为上下文委托 `definitions.successPolicyRule`，仅做 `fromYaml` 与 `base.isFromYamlError` 解析保护并 `mustAppend` 收集，最终以 `base.field` 的 `base.slice` 输出；对应 `单文件单字段直出`、`取值与数量边界对齐 definitions.podFailurePolicy`、`逐项委托仅做解析保护`、`失败消息前缀按归属划分`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小 application Chart（真实 `templates/base/`、`_SuccessPolicy.tpl`、`definitions.successPolicyRule` 同名最小 fixture）：`rules` 为 1、3、20 个 map 元素时 `/opt/homebrew/bin/helm template` 渲染成功，输出只含 `rules` 且顺序与输入一致。
- [x] V2 同上：`rules` 缺失、为 `null`、为 `[]`、为 string、为 map、提供 21 个元素时渲染失败；缺失、`null` 与 `[]` 保留 `[base.get]` 前缀，string 与 map 以 `[definitions.successPolicy] rules` 开头，21 元素场景失败消息含 `21`。
- [x] V3 同上：`rules` 元素为 string 或 array 时渲染失败，失败消息以 `[definitions.successPolicy] rules[` 开头；fixture 返回非法 YAML 时渲染失败并指出对应下标。
- [x] V4 同上：fixture 返回空内容时本模板不中断，渲染成功。
- [x] V5 同上：上下文额外包含 `foo` 时渲染不中断且输出不含 `foo`；成功输出不含 `successPolicy`、`apiVersion`、`kind`。
- [x] V6 静态检查写文件的注释位置、空白、冲突标记、块开闭与文件末尾换行；不声明完整 Chart 发布检查。
