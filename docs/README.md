# 用户文档

本目录保存 `kube-chart` 的最终用户文档。内容以当前正式模板、values 与结构参考为准；每个模板的字段级类型、枚举、校验与调用示例见 [`examples/README.md`](../examples/README.md) 与 `examples/` 目录下的参考文件。

- [快速开始](getting-started.md)：导入方式、调用方式、取值与别名、类型约定、FileRefs 与失败处理。
- [模板清单](templates.md)：Kubernetes 官方 API、云厂商与扩展生态模板速查（API 版本、Kind、必填与特殊行为）。
- [核心模板与公共能力](core-templates.md)：`chart.render` 与 `base.*` 公共模板的调用契约。
- [保留的未调用公共能力](base-reserved-templates.md)：当前无资源模板调用但按决策保留的 `base.*` 模板清单、位置与重合情况。
- [常见问题](faq.md)：常见失败原因、资源特殊行为与调试方式。

## 当前能力

- Kubernetes 官方 API：`core.*`、`apps.*`、`batch.*`、`autoscaling.*`、`apiregistration.*`、`certificates.*`、`discovery.*`、`networking.*`、`policy.*`、`rbac.*`、`scheduling.*`、`storage.*`、`storagemigration.*`。
- 云厂商：`gcp.gke.*`、`tencent.tke.*`。
- 扩展生态：`metallb.*`、`cilium.*`、`loxilb.*`、`gateway-api.*`、`traefik.*`、`nginx-config.*`、`kustomize.kustomization`。
- 公共入口：`chart.render` 与 `base.*` 能力。

## 开发与导航

- 开发入口：[`AGENTS.md`](../AGENTS.md)
- 规格与变更：[`openspec/README.md`](../openspec/README.md)
- 开发工作流：[`openspec/workflow.md`](../openspec/workflow.md)
- 模板结构参考：[`examples/README.md`](../examples/README.md)
- 云厂商参考：[`templates/cloud/README.md`](../templates/cloud/README.md)
- 扩展项目参考：[`templates/extensions/README.md`](../templates/extensions/README.md)
