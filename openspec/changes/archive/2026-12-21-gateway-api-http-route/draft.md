---
change-id: gateway-api-http-route
updated_at: "2026-12-21T06:00:33Z"
---

# Gateway API HTTPRoute

## 目标

- 为 library Chart 支持 Gateway API 1.7 `HTTPRoute` 的模板渲染与校验，输入同时支持原生格式与抽象正则 string。

## 需求

- 参考 <https://gateway-api.sigs.k8s.io/reference/api-spec/1.7/spec/#httproute>，链路上的模板文档路径根据情况自行访问解析。
- 涉及的模板一并创建处理。
- 必填、可选、校验、归一化、array 元素数量上限、模板文件目录划分，以官方文档分析为准。
- 按官方文档顺序渲染。
- 接受原生格式或抽象正则 string；各字段抽象 string 格式见「期望输入格式」。
- `rules[].filters[]` 下的 `requestHeaderModifier`、`responseHeaderModifier`、`requestMirror`、`requestRedirect`、`urlRewrite`、`cors`、`externalAuth`、`extensionRef` 互斥唯一；设置 `type` 时必须有一个对应字段有值。
- `HTTPExternalAuthFilter` 中的 `grpc`、`http` 互斥唯一；`protocol` 是枚举值。
- `HTTPPathModifier` 中的 `replaceFullPath` 和 `replacePrefixMatch` 互斥唯一。
- `rules[].filters[]` 抽象 string 不支持 `cors`、`externalAuth`，遇到时应显式中断报错。
- 原生格式与抽象 string 混用时的优先级由 `base.get` 内部处理。
- `cors`、`externalAuth` filter 下属声明允许抽象 string 的字段在原生对象中接受空格或逗号分隔的 string。

## 期望输入格式

```text
parentRefs[]                    `<name>[@namespace][:port][#sectionName][/kind][/group]`
rules[].matches[].path          `[type] [value]` # 分隔符为空格或逗号，type 是枚举值。
rules[].matches[].headers[]     `[type] <name=value>` # 分隔符为空格或逗号，type 是枚举值。`=` 区分 headers 的 name 和 value。
rules[].matches[].queryParams[] `[type] <name=value>` # 分隔符为空格或逗号，type 是枚举值。`=` 区分 headers 的 name 和 value。
rules[].filters[]               `<type> -> set|add|remove (<name=value>|[need_remove_key] ...)` # 对应 requestHeaderModifier。`=` 区分 headers 的 name 和 value。`set|add|remove` 是固定介定词，前后允许有任意数量的空格。`->` 固定值，前后允许有任意空格。
                                `<type> -> set|add|remove (<name=value>|[need_remove_key] ...)` # 对应 responseHeaderModifier。`=` 区分 headers 的 name 和 value。`set|add|remove` 是固定介定词，前后允许有任意数量的空格。`->` 固定值，前后允许有任意空格。
                                `<type> -> <name>[@namespace][:port][/kind][/group][#percent]|[#<numerator>[/denominator]]` # 对应 requestMirror。name namespace port kind group 为 backendRef 下的字段；numerator denominator 为 fraction 下的字段。`->` 固定值，前后允许有任意空格。
                                `<type> -> [schema:][hostname][@<type>[replaceFullPath|replacePrefixMatch]][:port][#statusCode]` # 对应 requestRedirect。schema 是枚举值。`[<type>[replaceFullPath|replacePrefixMatch]]` 指向 `path` 下的字段， `type` 是枚举值。`statusCode` 是枚举值（纯数字）
                                `<type> -> [hostname][@<type>[replaceFullPath|replacePrefixMatch]]` # 对应 urlRewrite。`[<type>[replaceFullPath|replacePrefixMatch]]` 指向 `path` 下的字段， `type` 是枚举值。
                                `<type> -> <group></kind></name>` # 对应 extensionRef。`->` 固定值，前后允许有任意空格。
rules[].filters[].cors.allowOrigins   `[string ...]` # 允许抽象 string ，分隔符为空格或逗号。
rules[].filters[].cors.allowMethods   `[string ...]` # 允许抽象 string ，分隔符为空格或逗号。枚举值列表校验。
rules[].filters[].cors.allowHeaders   `[string ...]` # 允许抽象 string ，分隔符为空格或逗号。
rules[].filters[].cors.exposeHeaders  `[string ...]` # 允许抽象 string ，分隔符为空格或逗号。
rules[].filters[].externalAuth.backendRef `<name>[@namespace][:port][/kind][/group]`
rules[].filters[].externalAuth.grpc         `[string ...]` # 允许抽象 string ，分隔符为空格或逗号。指向 GRPCAuthConfig 下的 allowedHeaders。
rules[].filters[].externalAuth.http.allowedHeaders          `[string ...]` # 允许抽象 string ，分隔符为空格或逗号。
rules[].filters[].externalAuth.http.allowedResponseHeaders  `[string ...]` # 允许抽象 string ，分隔符为空格或逗号。
rules[].filters[].externalAuth.forwardBody  `[maxSize]` # 允许抽象 integer。指向 ForwardBodyConfig 下的 maxSize。
rules[].backendRefs[]       `<name>[@namespace][:port][#weight][/kind][/group][ filters (rules[].filters[], ...)]` # filters 后小括号内最多 4 组。filters 是固定介定词，指向 filters 字段，小括号内的是 filters 的元素，最多只能写 4 组，每组用`,`分隔。filters 前后允许有任意数量的空格。
rules[].timeouts            `[request] [backendRequest]` # 分隔符为空格或逗号。
rules[].retry               `[attempts] [backoff] codes (codes, ...)` # codes 前后的内容分隔符为空格或逗号。codes 是固定介定词，前后允许有任意数量的空格。
rules[].sessionPersistence  `type -> [lifetime][:name][:path][#absoluteTimeout]` # 对应 cookie 。type 是枚举值。
                            `type -> <name>[#absoluteTimeout]` # 对应 header
```

## 约束

- 必填、可选、校验、归一化、array 元素数量上限与模板文件目录划分以官方文档分析为准。
- 字段按官方文档顺序渲染。
- 抽象 string 与原生格式的互斥字段、枚举值、数量上限和报错行为必须覆盖校验。
- `rules[].filters[]` 遇到 `cors` 或 `externalAuth` 抽象 string 时显式中断报错。
- 抽象 string 中 `#` 后的描述内容说明应使用的分隔符；没有说明时以格式中给出的符号为准。
- 分隔符与固定介定词不参与捕获组取值，只用于区分字段和辅助取值；正则中的枚举值用于辅助定位。
- 抽象 string 解析失败的中断报错由各模板持有。
- 模板整体放在 `templates/extensions/gateway-api`；具体模板名与存储目录按官方文档分析及 `openspec/rules/helm-layout/extensions/gateway-api.md` 的约定划分（HTTPRoute 归属 `Routing`，模板名使用 `gateway-api.routing.<能力>`，共用结构归入 `Definitions` 并使用 `gateway-api.definitions.<能力>`）。

## 非目标

- 不处理 `status`。

## 验收

- 模板渲染结果符合 Gateway API 1.7 `HTTPRoute` 官方文档的必填、可选、校验、归一化、array 元素数量上限和字段顺序要求。
- 原生格式与上述抽象正则 string 均可被接受并转换渲染。
- 互斥字段、枚举值、数量上限和 `cors`/`externalAuth` 抽象 string 报错场景可被验证。
- 涉及的模板已按分析确定的目录划分创建。

## 开放问题

- 无
