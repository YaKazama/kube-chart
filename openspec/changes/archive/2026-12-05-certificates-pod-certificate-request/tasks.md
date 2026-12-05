# certificates.podCertificateRequest 任务

## 实施

- [x] T1 `templates/api-resources/Certificates/_PodCertificateRequestSpec.tpl`：仅新增 `certificates.podCertificateRequestSpec` 命名模板及其契约注释，按 `maxExpirationSeconds`、`nodeName`、`nodeUID`、`podName`、`podUID`、`serviceAccountName`、`serviceAccountUID`、`signerName`、`stubPKCS10Request`、`unverifiedUserAnnotations` 顺序实现；对应 `Decision: 新增 PodCertificateRequest spec 子模板`、`Decision: 必填字符串统一校验`、`Decision: signerName 复用 CSR domain-prefixed path 规则`、`Decision: maxExpirationSeconds 区间校验`、`Decision: unverifiedUserAnnotations 严格校验`。
- [x] T2 `templates/api-resources/Certificates/_PodCertificateRequest.tpl`：仅新增 `certificates.podCertificateRequest` 命名模板及其契约注释，固定 `certificates.k8s.io/v1beta1` 与 `PodCertificateRequest`，设置 `_kind`/`_rkind` 并移除 `_pkind`，以 `.` 委托 metadata 与 spec 子模板并校验非空；对应 `Decision: 顶层资源结构参考 apps.deployment`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小有效输入：新建最小 application Chart 并加载两个变更模板与真实依赖，执行 `helm template` 渲染含 `name`、`namespace` 与全部必填 spec 字段的 PodCertificateRequest；预期顶层顺序为 `apiVersion`、`kind`、`metadata`、`spec`，metadata 含 namespace，spec 只含必填字段，无 `status`/`pkixPublicKey`/`proofOfPossession`。
- [x] V2 `/tmp/sd-kube-chart/` 较完整有效输入：加入 `maxExpirationSeconds: 3600` 与合法 `unverifiedUserAnnotations`，执行 `helm template`；预期字段按 API 顺序输出，annotations key/value 保持。
- [x] V3 `/tmp/sd-kube-chart/` 边界有效输入：分别使用 `maxExpirationSeconds: 3600` 与 `7862400`，执行 `helm template`；预期均正常输出。
- [x] V4 `/tmp/sd-kube-chart/` 关键失败输入：分别测试必填字段缺失/空/仅空白/非 string、`maxExpirationSeconds` 为 3599/7862401/非 integer、`signerName` 结构/字符集/长度非法、`unverifiedUserAnnotations` 非 object、key 无 `/`、key 前缀/名称非法、value 非 string，以及缺失 `name`，执行 `helm template`；预期均失败且不产生部分资源。
