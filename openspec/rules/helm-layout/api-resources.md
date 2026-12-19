# Kubernetes 原生 API

`api-resources/` 下的资源对齐 Kubernetes 官方 API，`<APIGroup>` 使用官方 API 组的稳定目录名。只有目标字段确实嵌套其他 API 组的结构时才允许跨组依赖。

| 目录 | 归属 | 模板名 |
|---|---|---|
| `<APIGroup>/` | 对应 API 组的资源 | `<小写 API 组>.<能力>` |
| `Definitions/` | 可跨资源复用的结构，包括仅在单个 API 组中定义的结构 | `definitions.<能力>` |
| `Old/` | 仅限官方文档中同名结构在多个 API 组均有定义的旧版（legacy）形态 | `old.<能力>` |

`Definitions` 与 `Old` 平级，可互相调用。命名示例包括 `apps.deployment`、`definitions.objectMeta` 和 `definitions.APIGroup`。
