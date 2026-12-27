---
change-id: kustomize-templates
updated_at: "2026-12-27T17:59:10Z"
---

# Kustomize 模板与完整示例

## 目标

- 按 <https://kubectl.docs.kubernetes.io/references/kustomize/kustomization/> 及其全部子项，新增覆盖 Kustomize `Kustomization` 的 Helm 模板与完整示例。
- 模板按现有 `templates/extensions/` 约定落位，输出单个 `kustomize.config.k8s.io/v1beta1` `Kustomization` YAML 字符串。
- 正式实施时同步提供 `examples/kustomize/Kustomization.yaml` 结构参考与完整示例。

## 需求

- 模板规划以 `tmp-draft.md` 已确认内容为准，包含顶层模板 `kustomize.kustomization`、`Definitions/` 共享结构、字段顺序与各 Definitions 契约。
- 固定输出 `apiVersion: "kustomize.config.k8s.io/v1beta1"` 与 `kind: "Kustomization"`，字段平铺顶层，无 `spec` 包装；输入中的 `apiVersion`、`kind` 忽略。
- 输出字段顺序按 `api/types/kustomization.go` 声明顺序：`metadata → openapi → namePrefix → nameSuffix → namespace → commonLabels → labels → commonAnnotations → patchesStrategicMerge → patchesJson6902 → patches → images → replacements → replicas → vars → sortOptions → resources → components → crds → bases → configMapGenerator → secretGenerator → helmGlobals → helmCharts → generatorOptions → configurations → generators → transformers → validators → buildMetadata`。
- 覆盖主页面及全部子项字段，并支持 `metadata`、`helmGlobals`、`configurations`、`labels[].fields`、`images[].tagSuffix`、`helmCharts[].debug`/`devel`、`fieldOptions.encoding`、`kvPairSources.env` 等 API 类型存在但参考页未完整描述的字段。
- `bases`、`commonLabels`、`patchesJson6902`、`patchesStrategicMerge`、`vars` 原样支持，不自动迁移、不输出弃用警告。
- `imageTags`、`helmChartInflationGenerator` 两个无子页遗留字段排除。
- `vars[].fieldref` 兼容 `fieldPath` 与 `fieldpath`：`fieldPath` 优先，值冲突中断，输出统一为 `fieldPath`。
- `openapi` 限定为 `path` 或 `version` 二选一且互斥，其他键忽略；不校验 `version` 是否为 kustomize 内置版本。
- `crds` 按路径列表投影，不解析文件内容；示例按 kustomize 实际要求的 OpenAPI definition map 格式给出。
- `patches`、`patchesJson6902` 每项 `path` 与 `patch` 严格二选一；`patchesJson6902` 每项必须提供 `target` 且 `target.name` 非空。
- `replacements` 每项 `path` 与内联配置互斥；内联时 `source` 与 `sourceValue` 严格二选一且 `targets` 非空。
- 枚举 `behavior`、`valuesMerge`、`sortOptions.order`、`buildMetadata[]` 大小写不敏感归一化为官方拼写；boolean、整数按现有字段规则统一处理；必填、互斥、必填对象字段与列表元素为空对象时使用 `fail` 中断并给出规范失败消息。
- 正式实施时同时创建 `examples/kustomize/Kustomization.yaml` 结构参考与完整示例。
- `examples/kustomize/` 只提交单文件 `Kustomization.yaml`（结构参考 + 可复制的最小示例、完整示例、nameTemplate 片段）；可构建支撑文件树仅作为验证 fixture，不随仓库提交。
- 本 change 同步更新 `examples/README.md` 新增 `kustomize.kustomization` 章节，以及 `templates/extensions/README.md` 新增 Kustomize 文档参考。
- `/opsx:spec` 时将 `tmp-draft.md` 的字段契约、校验边界与示例要求完整沉淀进 `spec.md`/`design.md`，使 change 自包含，不依赖未跟踪的临时文件。

## 期望输入格式

- 模板输入为可写 map 上下文，字段位于上下文自身，遵循 `base.get` 的数据源优先级与别名规则。
- 示例 values 以 `Kustomization:` 为根键，字段结构与 `Kustomization` 各字段一一对应；抽象类型用 `<占位>` 表示。

## 约束

- 遵循仓库现有 Helm library Chart 约定：`base.get`、`base.field`、`base.map`、`base.slice`、`base.scalar.*`、`base.string.enum` 等核心能力，不重复实现。
- 目录归属 `templates/extensions/kustomize/`；主模板命名 `kustomize.kustomization`，共享结构命名 `kustomize.definitions.<能力>`，文件使用 `_<名称>.tpl`。
- 不校验路径、文件、URL、镜像、正则、fieldPath 语法是否存在或可解析；不模拟 `kustomize build` 运行期语义；不解析 `generators`、`transformers`、`validators` 中的内联 KRM 内容。
- 不注入 kustomize 默认值；不输出 `status`、`---`、弃用警告或自动生成注释。
- 示例必须能用当前环境 `kubectl kustomize --enable-helm`（kustomize v5.8.3）实际构建通过。

## 非目标

- 不新增 `Component` 资源模板（`kustomize.config.k8s.io/v1alpha1` `Component`）。
- 不处理 `imageTags`、`helmChartInflationGenerator` 遗留字段。
- 不向仓库提交可构建支撑文件树；它只作为验证 fixture。
- 本 change 不修改 `docs/` 与根 `README.md`；用户文档由文档流程单独更新。

## 验收

- `templates/extensions/kustomize/` 下模板按 `tmp-draft.md` 的目录与命名创建，渲染结果字段顺序与契约一致。
- 完整示例配合验证 fixture 支撑文件树通过 `kubectl kustomize --enable-helm` 构建（exit 0）。
- 必填、互斥、类型非法、枚举非法、空对象等关键失败场景中断渲染并带规范前缀。
- `examples/kustomize/Kustomization.yaml` 单文件结构参考与可复制示例存在且描述与已实现模板一致；`examples/README.md` 与 `templates/extensions/README.md` 已同步。
- `spec.md`/`design.md` 自包含 `tmp-draft.md` 的字段契约与校验边界，不依赖未跟踪文件。

## 开放问题

- 无。
