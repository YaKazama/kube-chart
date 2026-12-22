# Kubernetes v1.37 API 版本兼容任务

## 实施

- [x] T1 `templates/base/_env.tpl`：在 `base.env` 的 `K8S` 常量区段新增 `VERSION` 正则，匹配可选 `v` 前缀的 `MAJOR.MINOR` 或 `MAJOR.MINOR.PATCH` 及可选 `+` 构建元数据。
- [x] T2 `templates/base/_helm.tpl`：新建文件并实现 `base.kubeVersion`，读取 `.Capabilities.KubeVersion.Version`，去除供应商后缀与 `v` 前缀并按 `K8S.VERSION` 校验。
- [x] T7 `templates/base/_helm.tpl`：新增 `base.kubeVersionCompare`，接收 `.Capabilities` 与 semver 约束并返回 `true` 或 `false` 字符串。
- [x] T6 `templates/base/_k8s.tpl`：在现有 Kubernetes 基础能力文件末尾新增 `base.apiVersion`，接收 `.Capabilities` 与最低 Kubernetes 版本到 API 版本段的映射，选择不高于当前版本的最高匹配版本段。
- [x] T3 `templates/api-resources/Certificates/_PodCertificateRequest.tpl`：将 `certificates.podCertificateRequest` 的 `apiVersion` 改为以 `.Capabilities` 和兼容映射调用 `base.apiVersion`，拼接 `certificates.k8s.io`，并更新契约注释中的 apiVersion 说明。
- [x] T4 `templates/api-resources/Certificates/_ClusterTrustBundle.tpl`：将 `certificates.clusterTrustBundle` 的 `apiVersion` 改为以 `.Capabilities` 和兼容映射调用 `base.apiVersion`，拼接 `certificates.k8s.io`，并更新契约注释中的 apiVersion 说明。
- [x] T5 `templates/api-resources/Storagemigration/_StorageVersionMigration.tpl`：将 `storagemigration.storageVersionMigration` 的 `apiVersion` 改为以 `.Capabilities` 和兼容映射调用 `base.apiVersion`，拼接 `storagemigration.k8s.io`，并更新契约注释中的 apiVersion 说明。

## 验证

- [x] V1 `/tmp/sd-kube-chart/feat-version-compatibility`：以 `--kube-version v1.36.0` 实跑 `helm template`，三个资源模板输出各自 `v1beta1` apiVersion，退出码 0。
- [x] V2 `/tmp/sd-kube-chart/feat-version-compatibility`：以 `--kube-version v1.37.0` 与 `v1.38.0` 实跑 `helm template`，三个资源模板输出各自 `v1` apiVersion，退出码 0。
- [x] V3 `/tmp/sd-kube-chart/feat-version-compatibility`：实跑 `--kube-version v1.37.0-eks-...` 与多版本映射（`1.38 -> v2`、`1.37 -> v1`、`0.0 -> v1beta1`）场景，公共模板与三个资源模板按归一化版本选择，退出码 0。
- [x] V4 `/tmp/sd-kube-chart/feat-version-compatibility`：实跑缺失或非法 `.Capabilities`、非法映射阈值与空 API 版本场景，渲染中断且失败信息以 `[base.apiVersion]` 或 `[base.kubeVersion]` 开头，退出码非 0。
