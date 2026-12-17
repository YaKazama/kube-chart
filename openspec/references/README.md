# 参考资料

本目录保存实现细节、代码片段和外部事实入口。参考资料用于确认事实和提供实现模式，不创建用户需求或独立工程规则；规范约束只在 [`openspec/rules/`](../rules/) 定义，可观察行为由 [`openspec/specs/`](../specs/) 或当前 change 的 `spec.md` 定义。规则显式引用本目录文件时，被引用内容是相应规则的实现契约或实现约定。

- [`openspec/references/helm.md`](helm.md)：Helm library Chart、模板能力与真实验证命令的必要官方入口。
- [`openspec/references/kubernetes.md`](kubernetes.md)：Kubernetes API、对象约定与安全边界的必要官方入口。
- [Gateway API v1.7 参考规格](https://gateway-api.sigs.k8s.io/reference/api-spec/1.7/spec/#gatewaynetworkingk8siov1)：Gateway API v1.7 版本特定字段、类型与语义的官方入口。
- [`openspec/references/kubernetes-api-v1.36.html`](kubernetes-api-v1.36.html)：Kubernetes API v1.36 版本特定字段、类型与语义的本地镜像；体积较大且默认不进入 Copilot 索引，只按定位到的精确片段读取，不得整文件读取。
- [`openspec/references/core-capabilities.md`](core-capabilities.md)：核心命名模板调用契约；由 [`rules/helm-templates.md`](../rules/helm-templates.md) 引用。
- [`openspec/references/template-snippets.md`](template-snippets.md)：与当前工程规则和正式基础模板一致的实现模式、排版约定与代码片段；仅在模板变更涉及相应处理模式时读取。
- [旧版 kube-chart 代码](https://git.12334.host/kazama/kube-chart/src/branch/release/v1.34/)：参考旧版实现模式；也可在 `/tmp/sd-kube-chart` 目录下 `git checkout` 切换到旧版分支查看。

大体积资源（图版/设计源文件、压缩包、PDF、图片、音视频、3D/纹理、办公文档、模型/数据、二进制/字体、安装包/镜像、CAD/BIM/GIS、HTML/网页归档快照）统一通过 Git LFS 管理；未列出类型按兜底阈值判断：二进制或不可文本 diff 文件 `≥ 1 MB`、文本生成物 `≥ 5 MB` 时纳入 LFS。新增或替换时同步更新 [`.gitattributes`](../../.gitattributes)；新克隆环境需先执行 `git lfs pull` 获取实际内容。

参考资料与当前规格、工程规则或正式能力冲突时停止推导并报告冲突，不得自行选择。
