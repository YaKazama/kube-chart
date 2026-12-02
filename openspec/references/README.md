# 参考资料

本目录保存实现细节、代码片段和外部事实入口。参考资料用于确认事实和提供实现模式，不创建用户需求或独立工程规则；规范约束只在 [`openspec/rules/`](../rules/) 定义，可观察行为由 [`openspec/specs/`](../specs/) 或当前 change 的 `spec.md` 定义。规则显式引用本目录文件时，被引用内容是相应规则的实现契约或实现约定。

- [`openspec/references/helm.md`](helm.md)：Helm library Chart、模板能力与真实验证命令的必要官方入口。
- [`openspec/references/kubernetes.md`](kubernetes.md)：Kubernetes API、对象约定与安全边界的必要官方入口。
- [`openspec/references/kubernetes-api-v1.36.html`](kubernetes-api-v1.36.html)：Kubernetes API v1.36 版本特定字段、类型与语义的本地镜像。
- [`openspec/references/core-capabilities.md`](core-capabilities.md)：核心命名模板调用契约；由 [`rules/helm-templates.md`](../rules/helm-templates.md) 引用。
- [`openspec/references/template-snippets.md`](template-snippets.md)：与当前工程规则和正式基础模板一致的实现模式、排版约定与代码片段；仅在模板变更涉及相应处理模式时读取。
- [`openspec/references/regex_example.tpl`](regex_example.tpl)：历史常量组织示例；不构成规则或实现依据，当前常量以正式 [`templates/base/_env.tpl`](../../templates/base/_env.tpl) 为准。
- [旧版 kube-chart 代码](https://git.12334.host/kazama/kube-chart/src/branch/release/v1.34/)：旧版 kube-chart 代码，用于参考旧版实现模式。代码也可以在本地克隆中通过 `git checkout` 切换到旧版分支查看。切换分支操作需在 `/tmp/sd-kube-chart` 目录下执行。

参考资料与当前规格、工程规则或正式能力冲突时停止推导并报告冲突，不得自行选择。
