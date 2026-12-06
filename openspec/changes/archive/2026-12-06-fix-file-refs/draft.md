---
change-id: fix-file-refs
updated_at: "2026-12-05T17:39:57Z"
---

# FileRefs 语义更正为与原生字段合并

## 目标

- 修正现有全部 `<key>FileRefs` 的“有有效结果时整体覆盖原生字段”语义，改为 `<key>FileRefs` 向原生字段合并。
- 同步调整 examples、OpenSpec 规范文件版本和 AGENTS.md 中的版本表述。

## 需求

- 合并方向：原生 key 优先（string 以非空原生值为准），`<key>FileRefs` 作为低优先级来源向原生 key 合并；实现可复用 Helm 函数和公共函数。
- 合并规则：
  - map：两侧合并后由原生 key 覆盖冲突值；同一键在两侧均为 map 时递归合并，每一层级都执行类型校验与非法空值拦截；对象值合法（包括空对象 `{}`），`null`、空字符串及其他非对象类型不得作为 map 合并值，遇到即中断。
  - array：不使用 patch merge key，统一用 Helm 函数合并并去重；原生条目在前、FileRefs 独有条目随后，重复项保留原生条目。
  - string：原生 string 未提供、`null` 或为空字符串时，不覆盖 `<key>FileRefs` 的非空值；原生 string 非空时覆盖 `<key>FileRefs`，即 `coalesce` 语义。两者皆为空时省略该 Kubernetes 字段，必填字段中断。
- 合并前校验两侧类型；类型不一致时中断并报错，不做隐式转换。
- 统一采用合并模型：`<key>FileRefs` 未提供或结果为空时，map 字段视为 `{}`、array 字段视为 `[]`、string 字段视为空字符串，与原生字段正常合并；合并后整体为空时省略该 Kubernetes 字段，必填字段仍按既有规则中断。
- 保留文件缺失、字段未命中等既有失败语义。
- `imageRefs` 已在以前的 change 中移除，本次保持移除；`imageFileRefs` 仅接受 string，`image` 仅由 `imageFileRefs` 与原生 `image` 按 string 规则合并。
- `*FieldRefs` 来源统一为 `<key>FileRefs` 与原生字段两类，不再保留结构化字段层级。
- 受影响字段包括 `imageFileRefs`、`envFileRefs`、`envFromFileRefs`、`resourcesFileRefs`、`dataFileRefs`、`binaryDataFileRefs`、`stringDataFileRefs`。
- examples 中的相关注释、优先级说明和示例值一并调整。
- OpenSpec 规范文件的 frontmatter 统一使用 `version: "x.y.z"`，可选 `changeType: major|minor|patch`。
- OPSX 命令版本的唯一权威位置固定为 `openspec/config.yaml` 的 `opsxVersion` 字段，初始值为 `0.4.4`，禁止散落在各个 `spec.md` 中。
- 从 AGENTS.md 移除 `OPSX v0.4.4` 硬编码，改为引用唯一版本定义。

## 约束

- 合并逻辑与 Helm/Sprig 的合并语义一致；优先复用 Helm 函数和现有公共函数，不重复实现。
- 类型不一致必须中断，不做隐式类型转换。
- 不新增 `<key>FileRefs` 之外的配置来源类型。
- 不使用 patch merge key，避免引入字段级 patch 合并复杂度。
- 版本号必须能追溯到对应调整，并区分变更级别。

## 非目标

- 不引入 Helm 之外的模板函数或外部工具。
- 不重构与本次合并语义无关的模板或规则。

## 验收

- 同时提供 `<key>FileRefs` 与原生 `<key>` 时，map、array、string 三类字段分别按上述规则合并，原生非空值优先，结果可预测。
- map 嵌套合并；array 使用 Helm 函数合并去重，不使用 patch merge key，合并顺序为原生条目在前、FileRefs 独有条目随后。
- 两侧类型不一致，或 map 合并中某键在任一层级以 `null`、空字符串或其他非对象值参与 map 合并时，渲染中断并给出错误。
- `<key>FileRefs` 为空时按 `{}`、`[]` 或空字符串合并；合并后整体为空时省略字段；文件缺失、字段未命中仍中断。
- string 字段按 `coalesce` 语义合并：原生 `nil` 或空字符串不覆盖 FileRefs 非空值；两者皆为空时，可选字段省略，必填字段中断。
- `imageRefs` 不再出现在当前代码、当前规格、examples 或用户文档中；`imageFileRefs` 仍只接受 string。
- examples 不再出现“FileRefs 有效结果整体覆盖原生字段”的旧表述。
- 规范文件 frontmatter 使用 `version: "x.y.z"` 和可选 `changeType`；OPSX 版本仅在 `openspec/config.yaml` 的 `opsxVersion` 定义为 `0.4.4`，AGENTS.md 不再硬编码旧版本。

## 开放问题

- 无。
