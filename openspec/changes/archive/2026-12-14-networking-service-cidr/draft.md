---
change-id: networking-service-cidr
updated_at: "2026-12-14T09:47:34Z"
---

# networking.serviceCIDR

## 目标

- 新增顶层模板 `networking.serviceCIDR`，按上下文 `.` 渲染 `ServiceCIDR` 资源。
- 新增子模板 `networking.serviceCIDRSpec`，渲染 `ServiceCIDR` 的 spec 字段片段。

## 需求

- 顶层模板 `networking.serviceCIDR` 使用上下文 `.`。
- apiVersion 固定渲染为 `networking.k8s.io/v1`，kind 固定渲染为 `ServiceCIDR`。
- 不渲染 `status`。
- metadata 以当前上下文透传 `.` 委托 `definitions.objectMeta` 渲染；ServiceCIDR 为集群级资源，metadata 不输出 namespace。
- spec 以当前上下文透传 `.` 委托 `networking.serviceCIDRSpec` 渲染；spec 为空 map 或空字符串时失败。
- 子模板 `networking.serviceCIDRSpec` 只输出 `cidrs` 字段片段，不包含 `spec` 父键与 `status`。
- `cidrs` 为 string array，至少包含 1 个元素；单个元素内允许以逗号或空白分隔多个 CIDR。
- 每个 CIDR 复用 `base.net.cidr` 校验合法 CIDR 格式与前缀范围，并以该模板的规范化结果输出；非 string 元素或非法 CIDR 中断渲染。
- 拆分、trim、去空并校验规范化后静默去重，再按输入顺序输出。
- 去重后仍须满足官方说明：最多 2 个 CIDR，每种 IP 地址族至多 1 个；不满足时中断渲染。
- 按官方文档字段顺序渲染：apiVersion、kind、metadata、spec；spec 内为 cidrs。

## 期望输入格式

- `cidrs`：string array，至少 1 个元素；单个元素可包含以逗号或空白分隔的多个 CIDR。

## 约束

- CIDR 校验复用现有 `base.net.cidr`，不新增 CIDR 校验实现。
- `definitions.objectMeta` 的集群级 namespace 排除列表新增 `ServiceCIDR`；本次变更涉及第三个模板文件。

## 非目标

- 不输出 `status`。
- 不重构 `definitions.objectMeta` 的其他行为，仅新增 `ServiceCIDR` 的集群级排除。
- 不处理 `networking.serviceCIDR` 与 `networking.serviceCIDRSpec` 之外的其他资源或其他字段变更。

## 验收

- 正常输入渲染出的字段顺序为 apiVersion、kind、metadata、spec，且不包含 status 与 namespace。
- metadata 由 `definitions.objectMeta` 渲染，`ServiceCIDR` 身份下不输出 namespace。
- 子模板被直接引用时只返回 `cidrs` 字段片段；顶层模板在 spec 为空 map 或空字符串时中断。
- `cidrs` 缺失、非 array、元素非 string、拆分去空后为空、超过 2 个或同一地址族超过 1 个时中断渲染。
- 非法 CIDR 格式或前缀越界时中断渲染。
- 单个元素包含多个 CIDR 时可拆分、校验与去重，并以规范化结果按输入顺序输出。
