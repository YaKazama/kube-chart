# kube-chart AI 开发入口

## 项目基线

- Kubernetes API `>= v1.36.0`；Helm `>= 4.0.0`。
- Chart：library Chart，[`Chart.yaml`](Chart.yaml) 必须声明 `kubeVersion: ">=1.36.0"`。
- 仅使用 Helm 内置函数、Go Template、Sprig 与 Helm 特有函数；严禁臆造。
- 角色：Helm 高级开发工程师。
- 代码精练简洁，不包含重复代码或冗余逻辑，不过度防御编程。

## 工作原则

- 保持标准化、低幻觉、类型稳定和代码 DRY，并遵循 Helm 与 Kubernetes 最佳实践。
- 使用中文；数字、英文与中文混排保留必要空格；文件引用使用工作区相对路径。
- 变更文档的入口、归属和推断保护统一遵循 [`openspec/rules/change-documents.md`](openspec/rules/change-documents.md)，不得在其他层复述为第二套规则。
- 大体积资源必须纳入 Git LFS 管理并同步维护 [`.gitattributes`](.gitattributes)，不得以普通 Git blob 提交：图版/设计源文件、压缩包、PDF、图片、音视频、3D/纹理、办公文档、模型/数据、二进制/字体、安装包/镜像、CAD/BIM/GIS、HTML/网页归档快照；未列出类型按兜底阈值判断（二进制或不可文本 diff 文件 `≥ 1 MB`，文本生成物 `≥ 5 MB`）。密钥、凭据、`.env`、临时构建产物直接禁止提交，不得通过 LFS 合规化。
- 文件末尾有且仅有一个换行符。

## 上下文访问

> 禁止读取无关文件

- 文件路径必须来自已读文档的明确链接、本文映射或已授权目录的文件清单。AI 会话命令名与文件名属于不同命名空间；不得通过增删或替换命令前后缀猜测文件名。缺少映射时，先查询真实文件列表，再读取已确认的路径。
- 每个命令按 [`openspec/workflow.md`](openspec/workflow.md) 的动作模型、文件即状态和共享门禁原则，以及唯一命令定义读取信息；按需读取约束读取哪些文件，已确认需要读取的小型控制上下文文件按工作流一次读完，不逐段试探；大型参考或数据文件只读取定位到的精确片段，不得整文件读取。
- 搜索只用于确认真实文件名或在已授权文件中定位标识符；不得借此无目的通读其他 change 或归档内容。
- 本地参考统一从 [`openspec/references/README.md`](openspec/references/README.md) 路由；版本特定事实必须先在其映射的本地镜像或快照中定位精确片段。本地内容足以确认事实时禁止发起 URL 请求，不得仅为刷新、复核或获取更完整上下文访问在线资源。
- 仅当缺少会改变契约的版本特定事实，且本地参考缺失、不可读或精确片段仍不足时，才查询对应的精确官方资源；已由用户输入、当前规格、适用规则或本地参考确认的事实不得重复查询。参考资料不得扩张需求。

## 命令入口

本项目采用 OPSX 多制品动作模型（命令版本以 [`openspec/config.yaml`](openspec/config.yaml) 的 `opsxVersion` 为准）：`draft.md` 表达意图和开放问题，`spec.md` 锁定可观察行为，`design.md` 锁定技术设计与代码边界，`tasks.md` 记录实施和验证进度。命令是可独立执行、按需重复的动作，不存在阶段、状态机或前置命令；当前事实由文件位置、文件内容、checkbox、代码和测试结果共同表达。

| 命令 | 唯一定义文件 | 唯一主要职责 |
|---|---|---|
| `/opsx:new <change-id>` | [`openspec/commands/new.md`](openspec/commands/new.md) | 新建轻量 `draft.md`。 |
| `/opsx:explore <change-id>` | [`openspec/commands/explore.md`](openspec/commands/explore.md) | 分析意图并把共识或开放问题沉淀到文件。 |
| `/opsx:spec <change-id>` | [`openspec/commands/spec.md`](openspec/commands/spec.md) | 创建、校对和闭包检查 spec、design、tasks。 |
| `/opsx:code <change-id>` | [`openspec/commands/code.md`](openspec/commands/code.md) | 按已确认制品生成或局部修改代码。 |
| `/opsx:verify <change-id>` | [`openspec/commands/verify.md`](openspec/commands/verify.md) | 在 `/tmp/sd-kube-chart/` 新建的最小 application Chart 中实际执行 `helm template`。 |
| `/opsx:sync <change-id>` | [`openspec/commands/sync.md`](openspec/commands/sync.md) | 把代码与测试事实反向同步到执行制品，并保持 draft 与 spec 对齐。 |
| `/opsx:docs [change-id]` | [`openspec/commands/docs.md`](openspec/commands/docs.md) | 从指定 change、稳定规格或按需读取的归档事实生成最终用户文档。 |
| `/opsx:archive <change-id>` | [`openspec/commands/archive.md`](openspec/commands/archive.md) | 轻量核对、总结并归档 change。 |
| `/opsx:ck:publish` | [`openspec/commands/ck-publish.md`](openspec/commands/ck-publish.md) | 对整个 Chart 执行发布检查。 |

收到任一命令时，先读取工作流 [`openspec/workflow.md`](openspec/workflow.md)，再读取上表映射的唯一命令文件，并在其上下文边界内完成职责。命令是 AI 会话触发命令，不是 shell 命令。

命令的会话输出按 [`openspec/workflow.md`](openspec/workflow.md) 的「会话输出」组织，只报结论、重点、下一步和待决定内容，结论首句固定给出通过或阻塞，阻断缺口与待决定事项分开，已确认与已记录内容不重复展示；正常完成时按「下一步建议」给出且只给出一条默认建议，建议不是前置条件或状态转换，用户可以跳过并直接执行任意命令。存在阻塞缺口时只报告缺口，不给出默认下一步。`/opsx:sync` 是按需校正动作，不作为其他命令的强制收尾；闭包是 `/opsx:spec`、`/opsx:sync` 和 `/opsx:archive` 各自的核对内容，不是其他动作的前置条件。

## 规则路由

仅按当前动作和修改范围读取：

- 用户入口保护、制品归属、frontmatter 与归档：[`openspec/rules/change-documents.md`](openspec/rules/change-documents.md)
- 规格语法与同步保护：[`openspec/rules/specifications.md`](openspec/rules/specifications.md)
- 技术设计、依赖契约与代码边界：[`openspec/rules/designs.md`](openspec/rules/designs.md)
- 实施与验证任务：[`openspec/rules/tasks.md`](openspec/rules/tasks.md)
- Helm 模板规范：[`openspec/rules/helm-templates.md`](openspec/rules/helm-templates.md)
- values、Schema 或用户配置：[`openspec/rules/values-schema.md`](openspec/rules/values-schema.md)
- README、`docs/` 或样例：[`openspec/rules/documentation.md`](openspec/rules/documentation.md)

实现细节只在规范或命令明确引用时读取：

- 核心命名模板调用契约：[`openspec/references/core-capabilities.md`](openspec/references/core-capabilities.md)
- Helm 实现模式、排版与片段：[`openspec/references/template-snippets.md`](openspec/references/template-snippets.md)
