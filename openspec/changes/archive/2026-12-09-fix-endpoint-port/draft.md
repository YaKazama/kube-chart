---
change-id: fix-endpoint-port
updated_at: "2026-12-09T11:24:22Z"
---

# 迁移 endpointPort 到 old 结构层

## 目标

- 修正 `definitions.endpointPort` 的归属：它属于旧版/legacy Kubernetes 共享结构，应归入 `old` 命名空间。
- 同步修正调用方 `definitions.endpointSubset`，并把 `Old/` 与 `old.*` 正式纳入工程规则。

## 需求

- 将 `templates/api-resources/Definitions/_EndpointPort.tpl` 移动到 `templates/api-resources/Old/_EndpointPort.tpl`。
- 模板定义名由 `definitions.endpointPort` 改为 `old.endpointPort`，契约注释、示例与失败前缀同步更新。
- `definitions.endpointSubset` 的委托参数与注释同步指向 `old.endpointPort`。
- 模板注释和用户文档中的 `definitions.endpointPort` 全部纳入本次清理，仓库不得残留旧名称。
- `_EndpointSubset.tpl`、`_EndpointAddress.tpl` 保持 `definitions.*`，不迁移。
- 正式定义 `templates/api-resources/Old/` 为 Kubernetes 共享结构目录，与 `api-resources/Definitions/` 平级；成员判据：同一结构名在官方文档多个 API 组中都有定义时，本项目把旧版/legacy 形态收进 `Old/`。
- 更新 `openspec/rules/helm-templates.md`：加入 `api-resources/Old` 共享结构目录和 `old.<能力>` 命名空间，并把目录依赖模型改为：`base`、`api-resources`、`cloud`、`extensions` 平级，目录内与目录间均可相互调用，`base` 只被调用、不调用其他目录。

## 约束

- 本次仅改名与路径，字段顺序、校验规则、类型归一化、失败条件完全不变。

## 非目标

- 不迁移 `definitions.endpointSubset`、`definitions.endpointAddress`、`definitions.objectReference`。
- 不调整其他 `definitions.*` 或 `old.*` 模板。

## 验收

- 仓库中不存在 `definitions.endpointPort` 残留，`old.endpointPort` 只有 `Old/_EndpointPort.tpl` 定义与 `_EndpointSubset.tpl` 调用。
- `_EndpointPort.tpl` 位于 `templates/api-resources/Old/`。
- `helm-templates.md` 已定义 `Old` 共享结构目录、`old.<能力>` 命名空间与平级目录依赖模型。
- `endpointPort` 的渲染输出与失败条件不变：本模板自身校验的失败前缀由 `[definitions.endpointPort]` 改为 `[old.endpointPort]`，委托 `base.*` 的失败前缀保持不变。

## 开放问题

- 无。
