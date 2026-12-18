# 分层与依赖

`templates/` 下的一级目录 `base`、`api-resources`、`cloud` 和 `extensions` 平级。目录内部的模板可以互相调用，目录之间也允许相互调用；`base` 作为公共模板，只能依赖自身，不得调用其他目录下的模板。跨目录调用不得形成循环依赖。`templates/` 根目录文件对应父 Chart 层，可调用平级目录下的模板，`base` 不得调用根目录模板。

```text
父 Chart（跨资源编排、Hooks）
  ↓
平级目录（目录内、目录间均可相互调用）
  api-resources/<APIGroup> · cloud/<Provider> · extensions/<Project>
  ↓  单向调用
base（公共模板）：只被调用，不调用其他目录
```

| 依赖域 | 资源层 | 共享结构层 |
|---|---|---|
| Kubernetes 原生 API | `api-resources/<APIGroup>` | `api-resources/Definitions`、`api-resources/Old` |
| 云厂商 | `cloud/<Provider>` | `cloud/<Provider>/Definitions` |
| 扩展项目 | `extensions/<Project>` | `extensions/<Project>/Definitions` |

- `base` 提供取值、校验、转换、序列化、路径、错误及 Kubernetes 基础值等无状态原子能力和项目级基础类型；只能依赖 `base` 内模板，不得感知或调用其他目录下的模板。
- 新资源所需的通用校验与归一化先放在 `api-resources/Definitions` 所属定义内；两个及以上 API 组共用时才提升到 `base`。新增能力遵循 [依赖组合](designs.md#依赖组合)。
- `api-resources/Definitions` 保存 Kubernetes 原生 API 中可跨资源复用的结构；`api-resources/Old` 保存 Kubernetes 官方文档中同一结构名出现在多个 API 组的旧版/legacy 形态，二者平级，可互相调用。
- `api-resources/<APIGroup>` 对齐 Kubernetes 官方 API；只有目标 API 字段确实嵌套其他 API 组结构时才允许跨组依赖，不得借此组合多个独立资源。
- `cloud/<Provider>/Definitions` 与 `extensions/<Project>/Definitions` 分别保存所属域内可跨资源复用的结构；跨目录调用不改变模板与结构的归属域。
- cloud 或 extensions 的 API schema 明确嵌套 Kubernetes 原生类型时，可以依赖对应的 `api-resources/<APIGroup>` 类型模板；该依赖不得用于组合独立资源。extensions 模板必须明确对应的 CRD API group 和 version。
- 多个独立资源的组合、执行顺序和 Helm Hooks 只由父 Chart 负责。

## 目录、文件与模板命名

- 模板目标产物必须记录 define 名称和 `templates/` 下的路径，并符合本节的命名空间、依赖域、目录和文件名规则。
- 一级分类目录只使用 `base`、`api-resources`、`cloud` 和 `extensions`。`<APIGroup>` 使用 Kubernetes 官方 API group 的稳定目录名；`<Provider>` 与 `<Project>` 使用对应厂商或扩展项目的正式名称，禁止为同一来源创建大小写或别名不同的重复目录。`Definitions` 与 `Old` 只允许出现在上表规定的同域共享结构层位置；`Old` 只接收官方文档中同一结构名在多个 API 组都有定义的旧版/legacy 形态，仅有单组定义的结构留在 `Definitions`。
- [`templates/`](../../templates/) 下除 `NOTES.txt` 外的文件必须以 `_` 开头。
- `templates/base/` 文件使用 `_<小写能力名>.tpl`；`templates/` 根目录文件使用 `_<小写能力名>.tpl`；资源、共享结构和 CRD 文件使用与 Kubernetes Kind 或结构名一致的 `_<名称>.tpl`，保留 `API` 等官方缩写，例如 `_Deployment.tpl` 和 `_APIGroup.tpl`。
- 命名模板使用稳定命名空间：`templates/` 根目录为 `chart.<能力>`；base 为 `base.<能力>`；Kubernetes 共享结构与资源分别为 `definitions.<能力>`、`old.<能力>` 和 `<小写 API 组>.<能力>`；云厂商资源与共享结构分别为 `cloud.<小写厂商>.<能力>` 和 `cloud.<小写厂商>.definitions.<能力>`；扩展项目资源与共享结构分别为 `extensions.<小写项目>.<能力>` 和 `extensions.<小写项目>.definitions.<能力>`。
- 能力名使用小驼峰；官方缩写可以保留大写，例如 `apps.deployment`、`definitions.objectMeta` 和 `definitions.APIGroup`。
- Helm 命名模板位于全局命名空间；新增 `define` 前必须查重。已发布名称属于调用契约，未经规格迁移不得改名或复用为其他语义。
- 非 base 文件围绕与文件名对应的主模板组织；辅助模板沿用同一命名空间和能力前缀，不得在同一文件混入无关能力。
