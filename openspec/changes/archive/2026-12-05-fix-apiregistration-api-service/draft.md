---
change-id: fix-apiregistration-api-service
updated_at: "2026-12-05T05:36:56Z"
---

# 修复 APIService 点号名称的标签校验中断

## 目标

- 修复 `apiregistration.apiService` 在资源名称含点号时无法渲染的缺陷。
- 该缺陷为预存缺陷：`git show HEAD` 基线与当前工作区行为一致，均在渲染阶段失败。
- 根因是 `base.labels` 派生 `name` 标签时复用 `base.name` 的 RFC1035 校验，把名称规则套用到标签值上。

## 需求

- `apiregistration.apiService` 接受符合 APIService 名称规则的值（如 `v1beta1.metrics.k8s.io`）时，不得因默认 `name` 标签校验而中断渲染。
- 双轨保留、互不复用：`metadata.name` 按资源身份对应的 `name`、`rbac`、`apiservice` 模式校验；默认 `name` 标签使用 `base.name` 新增的 `label` 模式，底层读取 `base.env` 的独立标签值正则 `RFC.LABEL_VALUE`。标签值规则不得并入名称模式，`name` 标签也不得沿用 `APISERVICE` 正则。
- `base.name` 的 `label` 模式在名称不满足标签值规则时返回空串，不中断渲染；合法时返回标准化名称。标签值规则允许空串，非空值 ≤ 63 字符，且首尾为字母或数字、中间允许 `-`、`_`、`.` 与字母数字。
- 保留 `name` 保底标签：未启用 `justNameLabel`、且合并后的标签为空时，仍按现有行为补充 `name` 标签，不取消保底。
- 保底与 `justNameLabel` 共用「合法则输出、非法则省略」降级：解析出的名称满足标签值规则时输出 `labels.name`；不满足时跳过生成，不报错、不截断、不改写字符。
- `base.labels` 的 `justNameLabel` 分支与空标签兜底分支使用同一降级策略，且默认名称只解析一次。
- `base.labels` 继续复用 `base.name` 取得标准化名称，不复制名称解析或标准化逻辑，不感知具体资源类型，也不引入名称模式控制键；默认 `name` 标签只经 `base.name` 的 `label` 模式取值，因此 `definitions.objectMeta` 无需注入控制字段。
- 修正 `RFC.APISERVICE`：APIService 名称由 `spec.version + "." + spec.group` 构成，MUST 至少包含一个点号；当前常量允许无点号的 `v1beta1`，且拒绝核心组形态 `v1.`。

## 期望输入格式

<!-- 只填写用户明确指定的本次特殊限制。 -->

## 约束

- `base.labels` MUST NOT 复制 `base.name` 已提供的取值、标准化与 mode 校验，包括枚举白名单、类型检查与对应错误消息。
- 除 `label` 外，`base.name` 的既有模式在名称不符合规则时仍中断渲染且失败消息不变；`label` 模式以空串表示不匹配，不产生失败消息。
- `base.rfc` 的 `1035`、`1123`、`1123sub`、`rbac` 四个模式的既有校验语义与失败消息保持不变。
- `name` 长度上限 63，`rbac`、`apiservice` 长度上限 253，不因放宽字符集而移除长度校验。
- `base.name` 与 `base.labels` 的用户可观察行为被触及，需按核心能力契约以独立能力规格与 Helm 场景验证。
- 标签键校验（`base.labelKey`、`K8S.SELECTOR.*`）不在本次范围。

## 非目标

- 不修正 `RFC.RFC1035_RBAC`，`rbac` 模式的名称校验语义本次保持不变。
- 不改变 `Deployment` 等资源 `metadata.name` 的既有 RFC1035 校验。
- 不新增 APIService 之外的资源类型名称模式。
- 不调整 `base.name` 的公开入参形式与既有 mode 命名。
- 不为 `base.rfc` 新增 `label` 模式；标签值判定由 `base.name` 的 `label` 模式承担。
- 不新增 `name`、`rbac`、`apiservice`、`label` 之外的名称模式，也不引入 `base.labels` 的私有控制键。
- 不修改 `base.namespace`、`base.helmLabels` 或标签键相关常量。
- 不为名称与标签值不一致的情况提供截断、转义或字符改写。

## 验收

- 名称 `v1beta1.metrics.k8s.io` 的最小 application Chart 执行 `helm template` 成功，输出包含 `metadata.name: "v1beta1.metrics.k8s.io"` 与 `labels.name: v1beta1.metrics.k8s.io`。
- 66 字符的合法 APIService 名称执行 `helm template` 成功，`metadata.name` 完整输出且不含 `labels.name`。
- 核心组名称 `v1.` 经 `base.labels` 直接调用时返回空字符串且不中断渲染；该形态无法经 `apiregistration.apiService` 端到端验证，因为 `spec.group` 为空时会先被 `base.get` 的必填校验中断。
- APIService 名称 `v1beta1`（无点号）按修正后的 `APISERVICE` 规则中断渲染。
- 「无任何标签输入」、`labels: {}`、`justNameLabel=true` 三条路径对同一名称给出一致的 `name` 标签处置：名称满足标签值规则时均输出 `labels.name`。
- 仅启用 `helmLabels=true` 且未提供 `labels` 时，输出只含 Helm 标准标签、不含 `labels.name`；该行为与改造前一致，本 change 不改变。
- 名称不满足标签值规则时，`metadata` 不出现 `labels` 键，也不输出空的 `labels` 映射。
- 显式提供合法 `labels` 时仍以用户标签为准，不补充默认 `name` 标签。
- `base.name` 的 `label` 模式对 `my-app`、`v1beta1.metrics.k8s.io` 与标准化后合法的值返回非空标准化名称；对 `v1.`、`role:admin`、超过 63 字符的值返回空串且不中断渲染。
- 63 字符的合法 APIService 名称渲染成功且输出 `labels.name`；64 字符的合法 APIService 名称渲染成功且不含 `labels.name`。
- `base.rfc` 的 `1035`、`1123`、`1123sub`、`rbac` 四个模式既有合法与非法场景结果、失败消息不变，且 `base.rfc` 不接受 `label` 模式。
- `Deployment` 等资源使用 RFC1035 合法名称时，渲染输出与改造前一致。
- `ClusterRole`、`Role`、`ClusterRoleBinding`、`RoleBinding` 使用 `role:admin` 时渲染成功、`metadata.name` 完整输出且不含 `labels.name`；使用 `1role`、`role.admin` 时渲染成功且输出 `labels.name`；使用 `_admin` 时按 `rbac` 模式中断渲染。

## 开放问题

<!-- 当前无阻塞性开放问题。 -->
