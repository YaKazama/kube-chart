---
change-id: gateway-api-grpc-route
updated_at: "2026-12-20T15:12:17Z"
---

# Gateway API GRPCRoute 模板

## 目标

- 为 `gateway.networking.k8s.io/v1` 的 `GRPCRoute` 提供 Helm library Chart 模板渲染能力。
- `GRPCRoute` 涉及的模板若不存在，本次一并创建并处理。

## 需求

- 覆盖 `GRPCRoute` 顶层资源及其 `spec` 涉及的全部模板，模板若不存在则一并创建。
- 不处理 `status`。
- 接受原生格式或抽象正则 string。
- 必填、可选、校验、归一化、array 元素数量上限、模板文件目录划分，以 Gateway API v1.7 官方文档分析为准。
- `useDefaultGateways` 有枚举值校验。
- `rules[].filters[]` 下的 `requestHeaderModifier`、`responseHeaderModifier`、`requestMirror`、`extensionRef` 互斥唯一：`type` 设置时必须恰有一个字段有值；`type` 是枚举值；`percent` 与 `fraction` 互斥；四种抽象格式对应不同 `type` 和字段；原生对象的 `type` 必须与唯一有值的字段匹配。
- `filters` 接受原生 array 和 string array。
- `matches` 只接受原生 array，其中 `method` 接受 string 和原生 map、`headers` 接受原生 array 和 string array。
- `rules` 接受原生 array。
- `rules[].sessionPersistence` 下的 `cookie` 与 `header` 互斥，不能同时出现，但可以同时都不渲染；未设置时省略该字段；两种抽象格式对应不同 `type` 和字段；原生对象只校验 `cookie` 与 `header` 互斥，不强制 `type` 与字段匹配。
- 正则过滤、取值不区分大小写，归一化以官方文档描述为准。
- `GRPCRouteSpec` 字段与 metadata 字段同层扁平输入，values 中不出现 `spec` 外层键。
- header modifier 括号内多个条目仅使用空白分隔；`rules[].backendRefs[]` 的 `filters (...)` 中 `,` 只用于分隔 filters 组。
- 参考 Gateway API v1.7 规范：
  - <https://gateway-api.sigs.k8s.io/reference/api-spec/1.7/spec/#grpcroute>

## 期望输入格式

<!-- 只填写用户明确指定的本次特殊限制。 -->

- `parentRefs[]`：`<name>[@namespace][:port][#sectionName][/kind][/group]`。
- `rules[].matches[].method`：`[type] [service] [method]`；分隔符为空格或逗号，`type` 是枚举值。
- `rules[].matches[].headers[]`：`[type] <name=value>`；分隔符为空格或逗号，`type` 是枚举值，`=` 区分 headers 的 name 和 value。
- `rules[].filters[]`：
  - `<type> -> set|add|remove (<name=value>|[need_remove_key] ...)` # 对应 `requestHeaderModifier`。`set|add|remove` 是固定界定词，前后允许有任意数量的空格；`->` 固定值，前后允许有任意空格；`=` 区分 headers 的 name 和 value。
  - `<type> -> set|add|remove (<name=value>|[need_remove_key] ...)` # 对应 `responseHeaderModifier`。`set|add|remove` 是固定界定词，前后允许有任意数量的空格；`->` 固定值，前后允许有任意空格；`=` 区分 headers 的 name 和 value。
  - `<type> -> <name>[@namespace][:port][/kind][/group][#percent]|[#<numerator>[/denominator]]` # 对应 `requestMirror`。`name`、`namespace`、`port`、`kind`、`group` 为 backendRef 下的字段；`numerator`、`denominator` 为 fraction 下的字段；`->` 固定值，前后允许有任意空格。
  - `<type> -> <group></kind></name>` # 对应 `extensionRef`。`->` 固定值，前后允许有任意空格。
- `rules[].backendRefs[]`：`<name>[@namespace][:port][#weight][/kind][/group][ filters (rules[].filters[], ...)]`；`filters` 后小括号内最多 4 组，`filters` 是固定界定词并指向 `filters` 字段，小括号内是 `filters` 的元素，最多只能写 4 组，每组用 `,` 分隔；`filters` 前后允许有任意数量的空格。
- `rules[].sessionPersistence`：
  - `type -> [lifetime][:name][:path][#absoluteTimeout]` # 对应 `cookie`，`type` 是枚举值。
  - `type -> <name>[#absoluteTimeout]` # 对应 `header`。

## 约束

- 涉及的模板一并创建处理。
- 官方文档分析用于确定全部字段的必填、可选、校验、归一化、数组元素数量上限及模板文件目录划分。
- 不处理 `status`。

## 非目标

- 不修改既有 Gateway API 模板的行为。
- 不渲染 `GRPCRoute.status`。

## 验收

- `GRPCRoute` 资源入口、Spec 与官方文档涉及的全部缺失关联模板均已创建并可渲染。
- 原生格式与抽象正则 string 的等价输入渲染结果一致，并满足官方文档规定的必填、可选、校验、归一化与数组元素数量上限。
- `parentRefs`、`rules[].matches`、`rules[].filters`、`rules[].backendRefs` 与 `rules[].sessionPersistence` 的抽象格式均按期望输入格式解析。
- `filters` 的四种类型、互斥唯一字段及 `percent`/`fraction` 互斥正确校验；`sessionPersistence` 的 `cookie`/`header` 互斥正确校验。
- `useDefaultGateways` 枚举值校验正确；不渲染 `GRPCRoute.status`。

## 开放问题

- 无。
