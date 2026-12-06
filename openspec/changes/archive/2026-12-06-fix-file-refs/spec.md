---
updated_at: "2026-12-05T17:50:46Z"
---

# FileRefs 与原生字段合并规格

## Purpose

把现有 `<key>FileRefs` 的覆盖语义统一修正为向原生字段合并，并固化字段引用来源、样例说明与 OpenSpec 版本治理约定。

## ADDED Requirements

### Requirement: FileRefs 合并模型

系统 MUST 把每个 `<key>FileRefs` 作为低优先级来源合并到原生 `<key>`，原生字段优先。合并前 MUST 校验两侧类型；类型不一致时 MUST 中断渲染，MUST NOT 做隐式类型转换。`<key>FileRefs` 缺失或结果为空时 MUST 按目标类型视为空值（map 为 `{}`、array 为 `[]`、string 为空字符串），再与原生字段正常合并；原生字段缺失、`null` 或空字符串时 MUST 按未提供处理，`string` 的 `null` 与空字符串按 coalesce 规则回退。合并后整体为空的 Kubernetes 字段 MUST 省略，必填字段 MUST 中断。文件缺失、字段路径未命中、文件内容非 YAML map 等既有读取失败 MUST 保持中断。

- map：原生键 MUST 覆盖 FileRefs 同名键；同一键在两侧均为 map 时 MUST 递归合并。每一层级 MUST 校验类型：对象值（包括空对象 `{}`）合法；同一键一侧为对象、另一侧为 `null`、空字符串或其他非对象时 MUST 中断；`null` 作为任一层级的值 MUST 中断；两侧均为非对象且类型不同时 MUST 中断；两侧均为同类型非对象时 MUST 使用原生值，空字符串在该情形下作为合法 string 叶子保留。
- array：MUST NOT 使用 patch merge key；MUST 使用 Helm 函数合并并去重，原生条目在前、FileRefs 独有条目随后；完全重复的条目 MUST 保留原生条目。
- string：MUST 使用 `coalesce` 语义；原生 string 非空时 MUST 覆盖 FileRefs 非空值；原生 string 缺失、`null` 或为空字符串时 MUST 使用 FileRefs 非空值；两侧皆为空时 MUST 省略可选字段，必填字段 MUST 中断。

#### Scenario: map 递归合并

- **WHEN** 原生字段与 FileRefs 结果均为 object，且同名嵌套键在两侧均为 object
- **THEN** 两侧递归合并，冲突叶子使用原生值，FileRefs 独有键保留

#### Scenario: map 空对象

- **WHEN** 任一侧的 map 值为空对象 `{}`
- **THEN** 空对象作为合法值参与合并，不按缺失处理

#### Scenario: map 对象与非对象冲突

- **WHEN** map 合并中同名键一侧为 object，另一侧为 `null`、空字符串或其他非对象
- **THEN** 渲染中断并给出字段路径与类型错误

#### Scenario: map 中的 null

- **WHEN** map 合并中任一层级出现 `null`
- **THEN** 渲染中断并给出字段路径

#### Scenario: map 非对象类型不一致

- **WHEN** 同名键两侧均为非对象但类型不同
- **THEN** 渲染中断，不做隐式转换

#### Scenario: array 合并顺序与去重

- **WHEN** 原生字段与 FileRefs 结果均为 array
- **THEN** 原生条目在前、FileRefs 独有条目随后，完全重复的条目只保留原生条目

#### Scenario: array 单侧为空

- **WHEN** 原生数组为空或 FileRefs 结果为空
- **THEN** 另一侧数组原样输出；两侧均为空时不输出该字段

#### Scenario: string 原生覆盖

- **WHEN** 原生 string 非空且 FileRefs 结果非空
- **THEN** 输出原生 string

#### Scenario: string FileRefs 回退

- **WHEN** 原生 string 缺失、`null` 或为空字符串，且 FileRefs 结果非空
- **THEN** 输出 FileRefs 结果

#### Scenario: 两侧皆空

- **WHEN** 原生字段与 FileRefs 结果均为空且字段可选
- **THEN** 不输出该 Kubernetes 字段
- **WHEN** 原生字段与 FileRefs 结果均为空且字段必填
- **THEN** 渲染中断

#### Scenario: 类型不一致

- **WHEN** 原生字段与 FileRefs 结果的类型类别不一致
- **THEN** 渲染中断并给出字段路径与两侧类型

#### Scenario: 文件引用读取失败

- **WHEN** FileRefs 的文件缺失、为空、非 YAML map、路径逃逸、字段路径未命中或字段值为 `null`/`~`
- **THEN** 渲染按既有 `FileRefs` 失败语义中断

### Requirement: FieldRefs 来源协议

`*FieldRefs` 的来源 MUST 统一为 `<key>FileRefs` 与原生字段两类，`<key>FileRefs` MUST 作为低优先级来源向原生字段合并，原生字段优先。协议 MUST NOT 保留结构化字段层级。`filePath` MUST 为 Chart 内相对路径且在读取前按 `rel` 模式校验并拒绝根目录逃逸；`fieldPaths` MUST 继续按点分路径提取字段；配置级 MUST NOT 引入 `key` 语义。

#### Scenario: 来源只有两类

- **WHEN** 规格描述任一 `<key>FieldRefs` 能力
- **THEN** 只列出 `<key>FileRefs` 与原生字段，不再列出结构化字段层级

#### Scenario: 原生字段优先

- **WHEN** 同时提供 `<key>FileRefs` 与原生字段
- **THEN** 按 FileRefs 合并模型处理，原生字段优先

#### Scenario: 路径边界保持不变

- **WHEN** `filePath` 为绝对路径、为空或逃逸 Chart 根目录
- **THEN** 渲染中断，失败语义与既有 `FileRefs` 一致

### Requirement: 样例与文档合并说明

稳定能力规格、稳定样例与最终用户文档中出现的 `<key>FileRefs` 说明 MUST 把 `<key>FileRefs` 描述为向原生字段合并的低优先级来源，MUST NOT 出现“有有效结果时优先”“有效结果时取代”或“空对象结果不回退”等旧语义。`imageRefs` MUST 不出现在当前代码、稳定能力规格、稳定样例或最终用户文档中；本 change 的说明性文字不构成该字段仍被支持。

#### Scenario: 样例描述合并

- **WHEN** 阅读 `examples/` 中任一 `<key>FileRefs` 注释
- **THEN** 注释说明原生字段优先，并按 map、array、string 三类说明合并结果

#### Scenario: 旧覆盖表述移除

- **WHEN** 搜索稳定样例和用户文档
- **THEN** 不再出现“有有效结果时优先”“有效结果时取代”或“空对象结果不回退”等旧表述

#### Scenario: imageRefs 保持移除

- **WHEN** 搜索当前代码、稳定能力规格、稳定样例和最终用户文档
- **THEN** 不出现 `imageRefs` 字段定义或用法

### Requirement: OpenSpec 版本治理

`openspec/specs/<capability>/spec.md` 的 frontmatter MUST 使用 `version: "x.y.z"`，并 MAY 使用 `changeType: major|minor|patch`。`version` MUST 能追溯到对应调整，`changeType` MUST 与调整级别一致。OPSX 命令版本 MUST 只在 `openspec/config.yaml` 的 `opsxVersion` 字段定义为 `0.4.4`；任何 `spec.md` MUST NOT 定义 OPSX 命令版本。`AGENTS.md` MUST 引用该唯一版本定义，MUST NOT 硬编码 `OPSX v0.4.4` 或其他命令版本字面量。

#### Scenario: 稳定能力规格 frontmatter

- **WHEN** `openspec/specs/` 中存在稳定能力规格
- **THEN** 其 frontmatter 使用 `version: "x.y.z"`，可选 `changeType: major|minor|patch`

#### Scenario: OPSX 版本唯一来源

- **WHEN** 需要确认 OPSX 命令版本
- **THEN** 只读取 `openspec/config.yaml` 的 `opsxVersion`，其值为 `0.4.4`

#### Scenario: AGENTS 引用版本

- **WHEN** 阅读 `AGENTS.md` 的 OPSX 说明
- **THEN** 其中引用 `openspec/config.yaml` 的 `opsxVersion`，不出现硬编码的 `OPSX v0.4.4`

## MODIFIED Requirements

### Requirement: Container 文件引用合并

`definitions.container` MUST 按 FileRefs 合并模型合并 `imageFileRefs`、`envFileRefs`、`envFromFileRefs`、`resourcesFileRefs` 与对应原生字段 `image`、`env`、`envFrom`、`resources`。`imageRefs` MUST 保持移除，不得重新引入；`imageFileRefs` 的解析结果 MUST 仅接受 string，非 string MUST 中断；`image` 在合并结果为空时 MUST 中断。`envFrom` 的 string 简写与 `env` 的逐项委托 MUST 保持既有语义。

#### Scenario: image 合并

- **WHEN** 同时提供 `imageFileRefs` 与 `image`，或只提供其中之一
- **THEN** 按 string coalesce 规则输出非空镜像；两者皆空时中断

#### Scenario: imageFileRefs 非 string

- **WHEN** `imageFileRefs` 的解析结果为 map、array、数字、布尔或其他非 string 值
- **THEN** 渲染中断

#### Scenario: env 与 envFrom 合并

- **WHEN** 同时提供 `envFileRefs` 与 `env`，或 `envFromFileRefs` 与 `envFrom`
- **THEN** 按 array 规则合并，原生条目在前、FileRefs 独有条目随后并去重

#### Scenario: resources 合并

- **WHEN** 同时提供 `resourcesFileRefs` 与 `resources`
- **THEN** 按 map 规则递归合并且原生键优先

### Requirement: PodSpec 文件引用合并

`core.podSpec` MUST 按 FileRefs 合并模型把 `resourcesFileRefs` 合并到 Pod 级 `resources`，并按既有 `_kind=PodSpec` 语义委托资源校验；Pod 级 claims 忽略、资源键收窄等既有行为 MUST 保持不变。

#### Scenario: Pod 级 resources 合并

- **WHEN** 同时提供 Pod 级 `resourcesFileRefs` 与 `resources`
- **THEN** 按 map 规则递归合并且原生键优先，再按 Pod 级资源规则渲染

#### Scenario: Pod 级单侧来源

- **WHEN** 只提供 `resourcesFileRefs` 或只提供 `resources`
- **THEN** 该来源按空值归一后正常渲染

#### Scenario: Pod 级类型不一致

- **WHEN** `resourcesFileRefs` 结果或 `resources` 不是 map
- **THEN** 渲染中断

### Requirement: ConfigMap 文件引用合并

`core.configMap` MUST 按 FileRefs 合并模型把 `dataFileRefs` 合并到 `data`、`binaryDataFileRefs` 合并到 `binaryData`。合并结果 MUST 再执行既有键与 string 值校验；`binaryData` MUST 在合并后统一 Base64 编码。合并后整体为空时 MUST 省略对应字段；`data` 与 `binaryData` 的键重叠 MUST 继续保持不校验。

#### Scenario: data 合并

- **WHEN** 同时提供 `dataFileRefs` 与 `data`
- **THEN** 按 map 规则合并，原生同名键优先，FileRefs 独有键保留

#### Scenario: FileRefs 空对象不再屏蔽原生字段

- **WHEN** `dataFileRefs` 或 `binaryDataFileRefs` 解析为空对象且原生字段非空
- **THEN** 原生字段正常输出

#### Scenario: binaryData 编码

- **WHEN** `binaryData` 经过合并后非空
- **THEN** 合并后的每个值统一 Base64 编码后输出

#### Scenario: ConfigMap 合并失败

- **WHEN** 合并两侧类型不一致、map 合并出现对象与非对象冲突或 `null`、合并后键或值非法
- **THEN** 渲染中断并给出字段路径

### Requirement: Secret 文件引用合并

`core.secret` MUST 按 FileRefs 合并模型把 `dataFileRefs` 合并到 `data`、`stringDataFileRefs` 合并到 `stringData`。合并结果 MUST 再执行既有键与 string 值校验；`data` MUST 在合并后统一 Base64 编码，`stringData` MUST 保持明文。`type` 专属必需键 MUST 继续按合并后的 `data` 与 `stringData` 键集合校验；`data` 与 `stringData` 同名键 MUST 继续中断；`dockerRegistry` 生成的键 MUST 与合并结果共存并保留既有互斥规则。

#### Scenario: data 与 stringData 合并

- **WHEN** 同时提供 `dataFileRefs` 与 `data`，或 `stringDataFileRefs` 与 `stringData`
- **THEN** 按 map 规则合并，原生同名键优先，FileRefs 独有键保留

#### Scenario: FileRefs 空对象不再屏蔽原生字段

- **WHEN** `dataFileRefs` 或 `stringDataFileRefs` 解析为空对象且原生字段非空
- **THEN** 原生字段正常输出

#### Scenario: 类型必需键

- **WHEN** `type` 要求特定数据键，且该键由原生字段或 FileRefs 任一来源提供
- **THEN** 必需键校验通过

#### Scenario: 同名键冲突

- **WHEN** 合并后的 `data` 与 `stringData` 包含同名键
- **THEN** 渲染中断

#### Scenario: Secret 合并失败

- **WHEN** 合并两侧类型不一致、map 合并出现对象与非对象冲突或 `null`、合并后键或值非法
- **THEN** 渲染中断并给出字段路径

## 非目标

- 不重新引入 `imageRefs`，不新增 `<key>FileRefs` 之外的配置来源类型。
- 不保留或新增结构化字段来源层级。
- 不对 `<key>FileRefs` 之外的 array 合并改用整体去重规则，不改变 Kubernetes 官方 patch merge key 的其他用法。
- 不改变 Kubernetes API 字段语义、默认值、枚举或与本合并模型无关的模板行为。
- 不重构与本次合并语义无关的模板、规则或样例。
- 不创建稳定能力规格，不回填归档 change 的 frontmatter。
- 不引入 Helm 之外的模板函数或外部工具。
