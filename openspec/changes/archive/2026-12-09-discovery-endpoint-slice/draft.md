---
change-id: discovery-endpoint-slice
updated_at: "2026-12-09T13:48:43Z"
---

# discovery.endpointSlice 模板

## 目标

- 新增顶层命名模板 `discovery.endpointSlice`，渲染 EndpointSlice 资源。

## 需求

- 模板为顶层模板，上下文为 `.`。
- `apiVersion` 固定为 `discovery.k8s.io/v1`，`kind` 固定为 `EndpointSlice`。
- 顶层字段按 Kubernetes 官方字段顺序处理并渲染；`apiVersion`、`kind` 固定前置，其余字段顺序为 `addressType`、`endpoints`、`metadata`、`ports`。
- `addressType` 从顶层上下文经 `base.get` 取值并必填；按 `IPv4`、`IPv6`、`FQDN` 枚举校验，大小写不敏感，输出官方拼写。
- `metadata` 复用 `definitions.objectMeta`，透传 `.`；`metadata.name` 视为始终存在，不做额外校验。
- `endpoints` 由子模板 `definitions.endpoint` 生成；本次只占位引用，不创建该子模板，验证时在 `/tmp` 验证 Chart 中提供临时同名 stub，并假设其输出正确。
- `endpoints` 列表元素为 map，作为 `definitions.endpoint` 的上下文；`endpoints` 缺失或为空时按空列表处理，显式渲染 `endpoints: []`。
- `endpoints` 回收子模板渲染结果后按完整对象去重、去空；输出数量上限 1000，超限中断。
- `ports` 直接复用现有模板 `old.endpointPort`，不做改名，也不修改其既有校验行为。
- `ports` 子模板接收原生 map 或 string 上下文；string 使用 `K8S.ENDPOINT_PORT` 正则解析，处理逻辑参考 `definitions.endpointSubset.normalize` 第 175 - 194 行：可复用时直接复用该模板，不可复用时在本 change 内重新实现同等逻辑。
- `ports` 回收子模板渲染结果后按完整对象去重、去空；输出数量为 0 时不渲染 `ports`，上限 100，超限中断。

## 期望输入格式

- 顶层上下文为 `.`。
- `addressType` 为顶层字段。
- `endpoints` 列表元素为 map。
- `ports` 列表元素为原生 map 或 string。

## 约束

- `endpoints` 去重、去空后的输出数量为 0 - 1000 个；缺失或为空时渲染 `endpoints: []`。
- `ports` 去重、去空后的输出数量为 0 - 100 个；为 0 时不渲染 `ports`。
- `ports` 的 string 元素必须匹配 `K8S.ENDPOINT_PORT`，否则中断。

## 非目标

- 不在 library 中创建或实现 `definitions.endpoint` 子模板；验证用 stub 仅存在于 `/tmp` 验证 Chart。
- 不修改 `definitions.endpointSubset.normalize` 的既有行为；不可复用时在本 change 内重新实现同等解析逻辑。

## 验收

- 渲染结果包含 `apiVersion: discovery.k8s.io/v1`、`kind: EndpointSlice`，`addressType` 输出官方拼写，且 `metadata` 由 `definitions.objectMeta` 渲染。
- `endpoints` 缺失或为空时，输出显式包含 `endpoints: []`。
- `endpoints` 与 `ports` 按完整对象去重、去空；`ports` 为空时不渲染 `ports` 字段。
- string 形式的 `ports` 元素按 `K8S.ENDPOINT_PORT` 解析。
- `endpoints` 去重、去空后超过 1000 个，或 `ports` 去重、去空后超过 100 个时中断。
- `old.endpointPort` 被直接复用，不执行 `old.endpointSubset` 改名。
- `definitions.endpointSubset.normalize` 的既有行为未被修改。
- 非空 `endpoints` 可通过 `/tmp` 验证 Chart 中的临时 stub 渲染。

## 开放问题

- 无。
