---
change-id: fix-discovery-endpoint-slice
updated_at: "2026-12-09T14:20:29Z"
---

# 修复 discovery.endpointSlice 的 fromYamlArray 错用

## 目标

- 修正 `discovery.endpointSlice` 模板中 `fromYamlArray` 的错用。

## 需求

- `endpoints` 与 `ports` 两处 `fromYamlArray` 用法都需要修正。
- `endpoints` 与 `ports` 接受 array 输入；保留 `base.get` 取值方式。
- `fromYamlArray` 直接处理 `base.get` 输出，不再先用 `if` 跳过空值；空输入由 `fromYamlArray` 处理。
- `endpoints` 保留原有逐元素处理：元素必须为 map，委托 `definitions.endpoint`，`fromYaml` 解析，跳过空结果，经 `mustCompact | mustUniq` 去空、按完整对象去重，并保留 1000 上限。
- `endpoints` 为空时由 `base.field` + `base.slice` 输出 `endpoints:` 后换行缩进的 `[]`；不再使用单行 `endpoints: []` 分支。
- `endpoints` 输入不是 array 或元素不是 map 时由既有检查中断。
- `ports` 只修正 array 读取；保留 map/string 处理、去重、去空和 100 上限。

## 期望输入格式

- `endpoints` 为 array，元素为 map。
- `ports` 为 array，元素为 map 或 string。

## 约束

- 仅修改 `discovery.endpointSlice`。
- 不改变字段顺序、`addressType`、`metadata` 等与 `fromYamlArray` 和 endpoints 处理无关的行为。

## 非目标

- 不新增字段。

## 验收

- 两处 `fromYamlArray` 直接处理 `base.get` 输出；空输入由 `fromYamlArray` 处理，不再先用 `if` 跳过。
- `endpoints` 保留逐元素处理、去空、去重和 1000 上限；为空时输出 `endpoints:` 后换行缩进的 `[]`。
- `ports` 保留 map/string 处理、去重、去空和 100 上限；为空时不输出。
- 验证场景按新契约调整后通过。

## 开放问题

- 无。
