---
change-id: definitions-endpoint
updated_at: "2026-12-09T15:21:23Z"
---

# definitions.endpoint

## 目标

- 新增 `definitions.endpoint` 核心命名模板，并配套创建 conditions、hints、forNode 与 forZone 子模板。

## 需求

- `addresses` 必填，为 string array；用 `base.slice.cleanup` 拆分、trim、去重、去空，再做 1–100 数量校验与逐项 IPv4/IPv6 校验。
- `hostname` 按 Kubernetes Endpoint 文档校验：trim 后必须为小写 DNS Label（RFC 1123）。
- `nodeName`、`zone` 只做非空 string 渲染，不做格式校验。
- 其他字段可选，为空或缺失时不渲染。
- 字段按 Kubernetes v1.36 Endpoint 官方文档顺序渲染：`addresses`、`conditions`、`deprecatedTopology`、`hints`、`hostname`、`nodeName`、`targetRef`、`zone`；只输出上述字段，不输出 Endpoint 父键。
- `deprecatedTopology` 只接受原生 map；非空 map 原样渲染，空或缺失时不输出，不做键值校验，非 map 时中断。
- 创建子模板 `definitions.endpointConditions`，按 Kubernetes EndpointConditions 官方文档处理 `ready`、`serving`、`terminating`；显式 `false` 照常渲染，仅缺失或 `null` 时跳过；只接受原生 map。
- 创建子模板 `definitions.endpointHints` 处理 hints；只接受原生 map；按 `forNodes`、`forZones` 顺序输出。
  - `forNodes` / `forZones` 可选，缺失或为空时不渲染。
  - 接受 string 或 map 元素；string 元素归一化为 `name` map；空 `name` 由子模板省略；重复 `name` 按首次出现保留；去重使用 Helm/Sprig 函数。
  - 归一化后的 `forNodes` / `forZones` 最多 8 个元素，超过 8 个中断报错。
  - `forNodes` 逐元素委托 `definitions.forNode`，`forZones` 逐元素委托 `definitions.forZone`。
- 创建孙模板 `definitions.forNode` 与 `definitions.forZone`；上下文均为原生 map，只渲染可选 `name`；空 `name` 不输出，非空 `name` 按 Kubernetes Node 命名规则校验（RFC 1123 子域名）；不执行去重或最多 8 个校验。
- `targetRef` 复用 `definitions.objectReference`；string 类型沿用 `core.persistentVolumeSpec` 中 `claimRef` 的 `<name>[,namespace][,kind][,apiVersion][,uid][,resourceVersion][,fieldPath]` 解析格式，归一化为 map 后向下传递，格式非法时中断。

## 期望输入格式

- `definitions.endpoint`：原生 map。
- `addresses`：string array。
- `definitions.endpointConditions`：原生 map。
- `definitions.endpointHints`：原生 map。
- `definitions.forNode` / `definitions.forZone`：原生 ForNode/ForZone map。
- `targetRef`：原生 map 或 string。

## 约束

- 优先直白写法。

## 非目标

- 不修改上述模板之外的其他核心模板。

## 验收

- 合法输入按官方文档顺序渲染全部已提供字段。
- `addresses` 缺失、不是 string array、不是合法 IP 或清洗后数量不在 1–100 时失败。
- `addresses` 可清洗、去重、去空。
- `hostname` 非法时失败。
- `nodeName`、`zone` 接受任意非空 string，不做格式校验。
- 可选字段缺失或为空时不产生输出。
- `deprecatedTopology` 非空 map 原样渲染，空或缺失时不输出；非 map 时中断。
- `conditions` 显式 `false` 时输出 `false`；非法布尔值时中断。
- `forNodes` / `forZones` 为 string array 或 map array 时逐元素渲染；空 `name` 被丢弃，重复 `name` 只保留首次；归一化后超过 8 个元素时中断。
- `forNodes` / `forZones` 包含非 string、非 map 元素时中断。
- `definitions.forNode` / `definitions.forZone` 空 `name` 不输出；非 string `name` 或非空且不符合 Node 命名规则的 `name` 中断。
- `targetRef` 为 string 时按 claimRef 格式可归一化渲染；非 map/非 string 或 string 格式非法时中断。
