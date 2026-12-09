# 修复 core.limitRange 的 spec 处理设计

## 技术目标

- capability：`core.limitRange`
- artifact-type：library Chart 顶层资源模板（`templates/api-resources/Core/`）
- target：`templates/api-resources/Core/_LimitRange.tpl` 的 `spec` 段与整体契约注释

## 设计决策

### Decision: spec 段对齐参考实现

- requirements：`core.limitRange 扁平输入与 spec 委托`
- choice：把该模板 `spec` 段改为与 `core.node`、`core.persistentVolume` 等 12 个顶层模板完全同构的四步：`include "core.limitRangeSpec" . | fromYaml` → `base.isFromYamlError` 判错 → `empty` 判空 → `base.field` 的 `base.map` 输出。
- rationale：draft 的「参考实现」段列出 12 个同构模板，`core.limitRange` 是唯一例外；规则要求消除冗余时优先复用既有模式，不得保留仅此一处不同的实现。

### Decision: 删除嵌套 spec 取值

- requirements：`core.limitRange 扁平输入与 spec 委托`
- choice：删除 `base.get (list . "spec" (dict "required" true)) | fromYaml` 与其后的 `must be map type`、`required field is missing or empty` 两条判断。
- rationale：`fromYaml` 已把非 map 输入统一收敛为 `base.isFromYamlError` 可识别的失败，`required` 分支因先执行取值而永不产生预期消息（实测：`spec` 缺失与 `spec: {}` 均输出 `[base.get] 'spec': ...`）。保留它们只会在 `spec` 段产生与参考实现不同的第二套判断。

### Decision: 传值恢复取值链

- requirements：`core.limitRange 扁平输入与 spec 委托`
- choice：`core.limitRangeSpec` 的调用上下文由 `$spec` 改为 `.`。
- rationale：`_LimitRangeSpec.tpl` 的契约示例为 `dict "limits" ...`，实现为 `base.get (list . "limits" (dict "required" true))`，即期望扁平上下文；传 `$spec` 会切断 `.Context`、`.Values`、`.Values.global` 回退（实测 `limits` 仅存在于 `.Values` 时失败），且与 12 个参考实现的调用形态不一致。

### Decision: 注释与示例同步

- requirements：`core.limitRange 扁平输入与 spec 委托`
- choice：整体契约的「行为」「边界」「入参」「示例」四处按扁平形态改写：`spec` 改为「委托 `core.limitRangeSpec` 渲染并校验非空输出」，边界改为「子模板返回非法 YAML 或空输出时中断」，入参列出 metadata 字段与 `limits`，示例改为 `dict "name" "demo" "limits" (list (dict "type" "Container"))`。
- rationale：规则要求整体契约注释与实际行为一致；当前示例是唯一展示嵌套形态的文档，且该形态已不再支持。

## 依赖契约

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`consume`
- input：根上下文 map，含 `name`、`fullname`、`labels`、`annotations`、`namespace` 等 metadata 字段及 `_kind`、`_rkind`
- output：可嵌入 metadata 下的 ObjectMeta YAML 字段片段；名称缺失等非法入参由其自身中断
- ownership：metadata 字段来源选择、校验与渲染由依赖层负责；本模板只负责 YAML 恢复错误与非空判定，本次不修改该段

### Dependency: `core.limitRangeSpec`

- availability：`existing`
- source：`templates/api-resources/Core/_LimitRangeSpec.tpl`
- operation：`consume`
- input：扁平上下文 map，`limits` 必填；由 `base.get` 按上下文自身、`.Context`、`.Values`、`.Values.global` 顺序读取
- output：可嵌入 `spec` 下的 LimitRangeSpec YAML 字段片段；`limits` 缺失、非数组、元素非 map 或渲染后为空时由其自身中断
- ownership：`limits` 的取值、逐项渲染、去重与输出由依赖层负责；本模板只负责返回值恢复与空判定，本次不修改该文件

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list [键名, 值, 渲染模板]`，本次传 `"spec"`、恢复后的 map 与 `base.map`
- output：YAML 键值对；值为空时不输出
- ownership：序列化与类型渲染由依赖层负责

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：map
- output：YAML 字符串；非 map 类型中断
- ownership：类型门禁与序列化由依赖层负责

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` 返回值
- output：布尔字符串 `"true"` / `"false"`
- ownership：只识别 Helm 的 `fromYaml` 错误形态，不解析错误内容

## 代码边界

### `templates/api-resources/Core/_LimitRange.tpl`

- access：`write`
- operations：`update` 命名模板 `core.limitRange` 的 `spec` 段；`update` 整体契约注释的「行为」「边界」「入参」「示例」
- writable-scopes：`spec（LimitRangeSpec, 必填）` 字段注释及其处理闭环；整体契约注释中的 `spec` 行为条目、`spec` 边界条目、入参 `spec` 条目、示例

### `templates/api-resources/Core/_LimitRangeSpec.tpl`

- access：`read`
- operations：`consume` 命名模板 `core.limitRangeSpec`

### `templates/api-resources/Definitions/_ObjectMeta.tpl`

- access：`read`
- operations：`consume` 命名模板 `definitions.objectMeta`

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume` 命名模板 `base.field`

### `templates/base/_types.tpl`

- access：`read`
- operations：`consume` 命名模板 `base.map`

### `templates/base/_convert.tpl`

- access：`read`
- operations：`consume` 命名模板 `base.isFromYamlError`

## 验证设计

- 最小有效：`/tmp/sd-kube-chart/` 最小 Chart 加载真实 `templates/base/`、`_ObjectMeta.tpl`、`_LimitRangeSpec.tpl`、`_LimitRangeItem.tpl` 与修复后模板，输入 `dict "name" "demo" "limits" (list (dict "type" "Container"))`，断言四个顶层字段及 `limits[0].type=Container`。
- `.Context` 取值：`limits` 仅置于 `.Context`，断言 `spec.limits` 正确输出。
- `.Values` 取值：`limits` 仅置于 `.Values`，断言 `spec.limits` 正确输出（修复前该场景失败）。
- 嵌套形态不再接受：`limits` 仅置于 `spec` 键下，断言渲染中断。
- 关键失败：`limits` 缺失时中断，消息来自 `base.get`（已知既有约定）。
- 关键失败：以同名 fixture 替代 `core.limitRangeSpec`，分别返回非法 YAML 与空输出，断言命中两条 `[core.limitRange]` 消息。
- fixture 边界：非法 YAML 与空输出场景使用同名 fixture，只证明本模板的返回值门禁，不代表真实子模板集成；其余场景使用真实子模板。
