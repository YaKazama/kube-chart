# certificates.certificateSigningRequest 任务

## 实施

- [x] T1 `templates/api-resources/Definitions/_ObjectMeta.tpl`：仅在 namespace 排除列表增加 `CertificateSigningRequest`，其他身份与字段逻辑不变；对应 `Decision: definitions.objectMeta 增加 CSR namespace 排除`。
- [x] T2 `templates/api-resources/Certificates/_CertificateSigningRequestSpec.tpl`：仅新增 `certificates.certificateSigningRequestSpec` 命名模板及其契约注释，按 `expirationSeconds`、`request`、`signerName`、`usages` 顺序实现，校验 request 非空、signerName domain-prefixed path、expirationSeconds 下限 600、usages 23 个官方枚举，并忽略 API server 填充字段；对应 `Decision: 新增 CSR spec 子模板`、`Decision: request 仅做非空字符串校验`、`Decision: signerName 复用 domain-prefixed path 正则`、`Decision: usages 枚举白名单`、`Decision: expirationSeconds 最小值`。
- [x] T3 `templates/api-resources/Certificates/_CertificateSigningRequest.tpl`：仅新增 `certificates.certificateSigningRequest` 命名模板及其契约注释，固定 `certificates.k8s.io/v1` 与 `CertificateSigningRequest`，设置 `_kind`/`_rkind` 并移除 `_pkind`，以 `.` 委托 metadata 与 spec 子模板并校验非空，不做 namespace 后处理；对应 `Decision: 顶层资源结构参考 apps.deployment`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小有效输入：新建最小 application Chart 并加载三个变更模板与真实依赖，执行 `helm template` 渲染含 `name`、`request`、`signerName: example.com/signer` 的 CSR；预期顶层顺序为 `apiVersion`、`kind`、`metadata`、`spec`，metadata 无 `namespace`，spec 只含 `request`、`signerName`，无 `status`。
- [x] V2 `/tmp/sd-kube-chart/` 较完整有效输入：加入 labels、annotations、输入 `namespace`、`signerName: example.com/team/signer`、`expirationSeconds: 3600`、`usages: ["client auth", "Digital Signature"]`，并额外提供 `username`、`uid`、`groups`、`extra`、`status`，执行 `helm template`；预期字段按 API 顺序输出、usages 归一化为官方拼写、namespace 与 API server 填充字段不输出。
- [x] V3 `/tmp/sd-kube-chart/` namespace 回归：在同一隔离 Chart 中直接调用 `definitions.objectMeta`，以 `_kind=Deployment`、`name` 与合法 `namespace` 输入执行 `helm template`；预期仍输出 `namespace`。
- [x] V4 `/tmp/sd-kube-chart/` 关键失败输入：分别测试缺失或仅空白 `request`、缺失 `signerName`、无 `/`、空 domain、空 name、大写 domain、非法 path 字符、总长超过 571、domain 超过 253、name 超过 317、`expirationSeconds: 599`、`usages` 非数组、元素非 string、非法枚举，以及缺失 `name`，执行 `helm template`；预期均失败且不产生部分资源。
