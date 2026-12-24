# 分层与依赖

- [`templates/`](../../templates/) 根目录对应父 Chart 层，可调用各一级目录的模板。多个独立资源的组合、执行顺序和 Helm Hooks 只由父 Chart 负责。
- 一级目录平级，允许目录内和跨目录调用。跨目录调用不得形成循环依赖，也不改变模板与结构的归属域。`base` 只能依赖自身，不得感知或调用其他目录及根目录的模板。
- `cloud` 或 `extensions` 的 API schema 明确嵌套 Kubernetes 原生类型时，可依赖对应的 `api-resources/<APIGroup>` 类型模板。
- `Definitions` 与 `Old` 仅允许出现在目录专项规则指定的同域共享结构层。

## 目录、文件与模板命名

- 模板目标产物必须记录 `define` 名称和 `templates/` 下的路径。
- 除 `NOTES.txt` 外，文件名必须以 `_` 开头。根目录文件使用 `_<小写能力名>.tpl`，模板名使用 `chart.<能力>`。
- 资源、共享结构和 CRD 文件使用与 Kubernetes Kind 或结构名一致的 `_<名称>.tpl`，保留官方缩写，例如 `_Deployment.tpl` 和 `_APIGroup.tpl`。
- 非 `base` 文件围绕与文件名对应的主模板组织。辅助模板沿用同一命名空间和能力前缀，不得在同一文件混入无关能力。
- 能力名使用小驼峰，官方缩写可以保留大写。Helm 命名模板共享全局命名空间，新增 `define` 前必须按 design 或目标文件声明的完整名称查重；查重只检索 `templates/` 中已有 `define` 名称，未命中即完成，命中后只读取冲突文件，不得以查重为由读取其他模板内容或将其他厂商模板作为实现范例。已发布名称属于调用契约，未经规格迁移不得改名或复用为其他语义。
- 资源、Spec 与共享结构的文件路径和 `define` 名称以当前 design 技术目标为准；实现和规格核对直接读取 design，不得通过搜索同目录、同 API 组或其他厂商模板推断命名。

## 目录专项规则

一级目录仅限以下四个。新增模板、移动文件、调整命名或依赖边界时，按变更涉及的目录合并读取。仅调用已有模板时，无需读取被调用方的目录规则。

- `base/` 见 [公共模板](helm-layout/base.md)，新增通用校验或归一化能力时也读取该规则。
- `api-resources/` 见 [Kubernetes 原生 API](helm-layout/api-resources.md)。
- `cloud/` 见 [云厂商](helm-layout/cloud.md)。
- `extensions/` 见 [扩展项目](helm-layout/extensions.md)。
