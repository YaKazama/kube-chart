# certificates.clusterTrustBundle 任务

## 实施

- [x] T1 `templates/base/_env.tpl`：仅在 `RFC` 下新增 `CLUSTER_TRUST_BUNDLE` 正则常量，校验冒号分隔的 RFC 1123 子域名序列；对应 `Decision: 新增 ClusterTrustBundle 专用名称模式`。
- [x] T2 `templates/base/_k8s.tpl`：仅为 `base.name` 新增 `clustertrustbundle` 模式，使用 `RFC.CLUSTER_TRUST_BUNDLE` 并限制 253 字符；该模式保持原值，不做小写、`nospace` 或尾连字符归一化；对应 `Decision: 新增 ClusterTrustBundle 专用名称模式`。
- [x] T3 `templates/api-resources/Definitions/_ObjectMeta.tpl`：在 namespace 排除列表增加 `ClusterTrustBundle`，并在名称模式选择中为 `ClusterTrustBundle` 使用 `clustertrustbundle`；对应 `Decision: definitions.objectMeta 增加 ClusterTrustBundle namespace 排除与名称模式`。
- [x] T4 `templates/api-resources/Certificates/_ClusterTrustBundleSpec.tpl`：仅新增 `certificates.clusterTrustBundleSpec` 命名模板及其契约注释，按 `signerName`、`trustBundle` 顺序实现，校验 trustBundle 非空、signerName domain-prefixed path，复用 CSR signerName 规则，并校验 signerName/metadata.name 前缀；对应 `Decision: 新增 ClusterTrustBundle spec 子模板`、`Decision: signerName 复用 CSR domain-prefixed path 规则`、`Decision: trustBundle 仅做必填非空字符串透传`、`Decision: signerName 非空时校验 metadata.name 前缀`。
- [x] T5 `templates/api-resources/Certificates/_ClusterTrustBundle.tpl`：仅新增 `certificates.clusterTrustBundle` 命名模板及其契约注释，固定 `certificates.k8s.io/v1beta1` 与 `ClusterTrustBundle`，设置 `_kind`/`_rkind` 并移除 `_pkind`，以 `.` 委托 metadata 与 spec 子模板，完成非空校验后立即输出 `metadata` 与 `spec`；对应 `Decision: 顶层资源结构参考 apps.deployment`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小有效输入：新建最小 application Chart 并加载五个变更模板与真实依赖，执行 `helm template` 渲染含 `name` 与非空 `trustBundle` 的 ClusterTrustBundle；预期顶层顺序为 `apiVersion`、`kind`、`metadata`、`spec`，metadata 无 `namespace`，spec 只含 `trustBundle`，无 `status`。
- [x] V2 `/tmp/sd-kube-chart/` 较完整有效输入：输入 `name: example.com:team:signer:abc`、`signerName: example.com/team/signer` 与多行 `trustBundle`，执行 `helm template`；预期字段按 `signerName`、`trustBundle` 顺序输出，字符串值保持，无 `status`/`namespace`。
- [x] V3 `/tmp/sd-kube-chart/` namespace 回归：在同一隔离 Chart 中直接调用 `definitions.objectMeta`，以 `_kind=Deployment`、`name` 与合法 `namespace` 输入执行 `helm template`；预期仍输出 `namespace`。
- [x] V4 `/tmp/sd-kube-chart/` 名称模式回归：通过 `definitions.objectMeta` 以 `_kind=ClusterTrustBundle` 验证 `example.com:team:signer:abc` 通过，`example.com::signer`、`Example.com:signer`、`example_com:signer` 失败；以 `_kind=Deployment` 验证既有名称行为不变。
- [x] V5 `/tmp/sd-kube-chart/` 关键失败输入：分别测试缺失/空/仅空白 `trustBundle`、`signerName` 结构/字符集/长度非法、`signerName` 非空但 `metadata.name` 缺失、`signerName` 前缀不匹配，以及缺失 `name`，执行 `helm template`；预期均失败且不产生部分资源。
