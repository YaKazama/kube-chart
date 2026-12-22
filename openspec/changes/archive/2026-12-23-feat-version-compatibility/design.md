# Kubernetes v1.37 API 版本兼容设计

## 技术目标

- capability：`version-compatibility`
- artifact-type：Helm library Chart 命名模板
- target：`templates/base/_helm.tpl`（`base.kubeVersion`、`base.kubeVersionCompare`）、`templates/base/_k8s.tpl`（`base.apiVersion`）与三个资源模板的 `apiVersion` 渲染

## 设计决策

### Decision: 公共模板 `base.apiVersion`

- requirements：`公共 Kubernetes 版本选择模板`
- choice：新增 `base.apiVersion`，入参为 list（`Capabilities`、最低 Kubernetes 版本到 API 版本段的 map），选择不高于当前版本的最高匹配版本段；入参非法、API 版本段为空或无匹配版本时中断。
- rationale：三个模板共享同一版本阈值与版本对，集中判定并拼接 API 组版本，避免重复实现。

### Decision: 版本来源与归一化

- requirements：`公共 Kubernetes 版本选择模板`
- choice：由 `base.kubeVersion` 读取 `.Capabilities.KubeVersion.Version`，去除首个 `-` 起的供应商后缀、校验格式并去除 `v` 前缀；`base.apiVersion` 对调用方传入的映射按 `semverCompare` 选择版本。
- rationale：支持离线渲染覆盖与发行版后缀，遵循 Helm 库版本比较约定并尽早失败。

### Decision: Kubernetes 版本比较

- requirements：`公共 Kubernetes 版本选择模板`
- choice：新增 `base.kubeVersionCompare`，接收 `.Capabilities` 与 semver 约束，委托 `base.kubeVersion` 归一化版本后返回 `true` 或 `false` 字符串。
- rationale：字段新增或移除复用统一版本读取和归一化逻辑，资源模板只声明版本约束。

### Decision: 版本格式常量 `K8S.VERSION`

- requirements：`公共 Kubernetes 版本选择模板`
- choice：在 `templates/base/_env.tpl` 的 `base.env` 中新增 `K8S.VERSION` 常量（可选 `v`、两或三段数字、可选 `+` 构建元数据），由 `base.kubeVersion` 与 `base.apiVersion` 执行匹配。
- rationale：正则常量集中维护于 `base.env`，版本归一化和版本选择共享同一格式约束。

### Decision: 三个资源模板接入公共模板

- requirements：`资源模板按 Kubernetes 版本选择 apiVersion`
- choice：三个资源模板以 `.Capabilities` 与各自兼容映射调用 `base.apiVersion`，再拼接 API 组渲染 `apiVersion`，其余字段处理与校验不变。
- rationale：行为变化仅限 `apiVersion` 选择，复用公共模板并保持既有输出契约。

## 依赖契约

### Dependency: `base.apiVersion`

- availability：`unavailable`
- source：`templates/base/_k8s.tpl`（define `base.apiVersion`）
- operation：`add`
- input：list，包含 `.Capabilities` 与最低 Kubernetes 版本到 API 版本段的 map。
- output：string，返回匹配的 API 版本段；入参、版本非法、API 版本段为空或无匹配版本时中断渲染。
- ownership：负责调用 `base.kubeVersion` 并按映射选择 API 版本段；不修改上下文，不负责 API 组拼接或资源字段渲染。

### Dependency: `base.kubeVersion`

- availability：`unavailable`
- source：`templates/base/_helm.tpl`（define `base.kubeVersion`）
- operation：`add`
- input：`.Capabilities`。
- output：去除 `v` 前缀与供应商后缀的 Kubernetes 版本字符串；版本缺失或非法时中断渲染。
- ownership：负责版本读取、归一化与格式校验，不选择 API 版本或渲染字段。

### Dependency: `base.kubeVersionCompare`

- availability：`unavailable`
- source：`templates/base/_helm.tpl`（define `base.kubeVersionCompare`）
- operation：`add`
- input：list，包含 `.Capabilities` 与 semver 约束字符串。
- output：`true` 或 `false` 字符串；参数、版本或约束非法时中断渲染。
- ownership：负责版本约束比较，不渲染资源字段。

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`（define `base.env`）
- operation：`update`
- input：任意占位值；不读取其内容。
- output：既有 YAML 常量 map，新增 `K8S.VERSION` 键。
- ownership：`base.env` 只维护常量定义；`base.kubeVersion` 与 `base.apiVersion` 负责读取常量并执行匹配与失败报告。

既有只读依赖（均为 `existing + consume`，本次无差异）：
- `definitions.objectMeta`：`templates/api-resources/Definitions/_ObjectMeta.tpl` 的 `definitions.objectMeta`。
- `certificates.podCertificateRequestSpec`：`templates/api-resources/Certificates/_PodCertificateRequestSpec.tpl` 的同名 define。
- `certificates.clusterTrustBundleSpec`：`templates/api-resources/Certificates/_ClusterTrustBundleSpec.tpl` 的同名 define。
- `storagemigration.storageVersionMigrationSpec`：`templates/api-resources/Storagemigration/_StorageVersionMigrationSpec.tpl` 的同名 define。
- `base.field`：`templates/base/_field.tpl` 的 `base.field`（契约见 `openspec/references/core-capabilities.md`）。
- `base.isFromYamlError`：`templates/base/_convert.tpl` 的 `base.isFromYamlError`（契约见 `openspec/references/core-capabilities.md`）。

## 代码边界

### `templates/base/_env.tpl`

- access：`write`
- operations：在 `base.env` 的 `K8S` 常量区段新增 `VERSION` 键。
- writable-scopes：`base.env` 的 `K8S` 区段新增 `VERSION` 条目。

### `templates/base/_helm.tpl`

- access：`write`
- operations：新建文件，新增 `base.kubeVersion` 与 `base.kubeVersionCompare` 模板。
- writable-scopes：整文件（新建）。

### `templates/base/_k8s.tpl`

- access：`write`
- operations：在现有 Kubernetes 基础能力文件中新增 `base.apiVersion` 模板并调用 `base.kubeVersion`。
- writable-scopes：文件末尾新增 `base.apiVersion` 定义。

### `templates/api-resources/Certificates/_PodCertificateRequest.tpl`

- access：`write`
- operations：将 `certificates.podCertificateRequest` 的 `apiVersion` 改为以 `.Capabilities` 和兼容映射调用 `base.apiVersion`，拼接 `certificates.k8s.io`，并更新模板契约注释中的 apiVersion 说明。
- writable-scopes：`certificates.podCertificateRequest` 的 `apiVersion` 头部与整体契约注释中 apiVersion 相关条目。

### `templates/api-resources/Certificates/_ClusterTrustBundle.tpl`

- access：`write`
- operations：将 `certificates.clusterTrustBundle` 的 `apiVersion` 改为以 `.Capabilities` 和兼容映射调用 `base.apiVersion`，拼接 `certificates.k8s.io`，并更新模板契约注释中的 apiVersion 说明。
- writable-scopes：`certificates.clusterTrustBundle` 的 `apiVersion` 头部与整体契约注释中 apiVersion 相关条目。

### `templates/api-resources/Storagemigration/_StorageVersionMigration.tpl`

- access：`write`
- operations：将 `storagemigration.storageVersionMigration` 的 `apiVersion` 改为以 `.Capabilities` 和兼容映射调用 `base.apiVersion`，拼接 `storagemigration.k8s.io`，并更新模板契约注释中的 apiVersion 说明。
- writable-scopes：`storagemigration.storageVersionMigration` 的 `apiVersion` 头部与整体契约注释中 apiVersion 相关条目。

## 验证设计

- 最小有效：在最小 application Chart 中以 `--kube-version v1.36.0` 渲染三个资源模板，`apiVersion` 分别为 `certificates.k8s.io/v1beta1`、`certificates.k8s.io/v1beta1`、`storagemigration.k8s.io/v1beta1`。
- 较完整有效：以 `--kube-version v1.37.0` 与 `v1.38.0` 渲染三个资源模板，`apiVersion` 分别为 `certificates.k8s.io/v1`、`certificates.k8s.io/v1`、`storagemigration.k8s.io/v1`；以 `v1.37.0-eks-...` 渲染时按归一化后的 v1.37.0 选择 `v1`；以包含 `1.38 -> v2`、`1.37 -> v1`、`0.0 -> v1beta1` 的映射调用时验证多版本选择。
- 关键失败：以缺失或非法 `.Capabilities`、非法映射阈值或空 API 版本调用公共模板时，渲染中断且失败信息以 `[base.apiVersion]` 或 `[base.kubeVersion]` 开头。
- 真实依赖与 fixture 边界：验证只装载真实目标模板、真实 `base.*` 与 `definitions.*` 依赖；本次新增或修改的 `base.apiVersion`、`base.kubeVersion`、`base.env` 与三个资源模板不使用 fixture 替代。
