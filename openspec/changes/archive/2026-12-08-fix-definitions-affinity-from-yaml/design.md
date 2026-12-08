# 修复 definitions affinity 的错误 fromYaml 用法设计

## 技术目标

- capability：`definitions.affinity`
- artifact-type：Helm library Chart 命名模板
- target：`templates/api-resources/Definitions/_Affinity.tpl`

## 设计决策

### Decision: 直接解析 `base.get` 输出

- requirements：`无（NO SPEC DELTA）；依据 openspec/references/core-capabilities.md「YAML 解析保护」与 openspec/references/template-snippets.md「取值与渲染实现」`
- choice：三处改为 `include "base.get" (list . "<字段>") | fromYaml`，删除 `| trim` 中间变量和 `if $_xxxRaw` 原始字符串预检；保留 `base.isFromYamlError` 失败检查和 `if $_xxx` 非空判断。
- rationale：规则要求 `base.get` 返回的 YAML 字符串可直接交 `fromYaml`，且不得在解析前重复检查原始字符串；本地 Helm 4.3.2 实测空输出经 `fromYaml` 恢复为空 map，与现有渲染结果等价。

### Decision: 保持字段委托与失败信息不变

- requirements：`无（NO SPEC DELTA）；依据 openspec/rules/helm-templates.md 与当前 draft 的兼容约束`
- choice：内层 `include "definitions.nodeAffinity|podAffinity|podAntiAffinity" $_xxx | fromYaml`、`base.isFromYamlError` 检查、`fail "... must be map type"` 与 `base.field` 输出全部保持现状，三处结构保持对称。
- rationale：draft 要求保持现有合法输入的渲染结果和失败行为不变，且范围限定为 affinity 取值解析。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list [上下文 map, 点分路径 string]`，省略第三个选项 dict。
- output：可交 `fromYaml` 的 YAML 字符串；路径全部缺失时为空输出。
- ownership：`base.get` 负责取值、合并与序列化；`definitions.affinity` 负责解析为 map、判断错误与非空。

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：任意 `fromYaml` 返回值。
- output：布尔字符串 `"true"` / `"false"`。
- ownership：helper 只识别 Helm 的错误 map 形态，不解析错误内容。

### Dependency: `definitions.nodeAffinity`

- availability：`existing`
- source：`templates/api-resources/Definitions/_NodeAffinity.tpl`
- operation：`consume`
- input：包含 `preferred` / `required` 或其官方长键的上下文 map。
- output：可嵌入 `nodeAffinity` 下的 YAML 字段片段；无有效内容时为空字符串。
- ownership：子模板负责节点亲和性字段语义；`definitions.affinity` 只透传 map 并以 `base.field` 嵌入字段。

### Dependency: `definitions.podAffinity`

- availability：`existing`
- source：`templates/api-resources/Definitions/_PodAffinity.tpl`
- operation：`consume`
- input：包含 `preferred` / `required` 或其官方长键的上下文 map。
- output：可嵌入 `podAffinity` 下的 YAML 字段片段；无有效内容时为空字符串。
- ownership：子模板负责 Pod 亲和性字段语义；`definitions.affinity` 只透传 map 并以 `base.field` 嵌入字段。

### Dependency: `definitions.podAntiAffinity`

- availability：`existing`
- source：`templates/api-resources/Definitions/_PodAntiAffinity.tpl`
- operation：`consume`
- input：包含 `preferred` / `required` 或其官方长键的上下文 map。
- output：可嵌入 `podAntiAffinity` 下的 YAML 字段片段；无有效内容时为空字符串。
- ownership：子模板负责 Pod 反亲和性字段语义；`definitions.affinity` 只透传 map 并以 `base.field` 嵌入字段。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list [字段名, map 值, "base.map"]`。
- output：`key:` 加缩进 map 的 YAML 片段，值为空时不输出。
- ownership：`base.field` 负责单个键值对的渲染与空值省略。

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：map 值。
- output：`toYamlPretty` 序列化结果；非 map 输入中断。
- ownership：作为 `base.field` 的渲染模板执行最终 map 类型门禁。

## 代码边界

### `templates/api-resources/Definitions/_Affinity.tpl`

- access：`write`
- operations：update `definitions.affinity` 中 `nodeAffinity`、`podAffinity`、`podAntiAffinity` 三处原始值解析语句。
- writable-scopes：`definitions.affinity` 内三处 `include "base.get"` 取值、`fromYaml` 解析及其预检语句。

### `templates/base/_get.tpl`

- access：`read`
- operations：consume `base.get` 契约。

### `templates/base/_convert.tpl`

- access：`read`
- operations：consume `base.isFromYamlError` 契约。

### `templates/base/_field.tpl`

- access：`read`
- operations：consume `base.field` 契约。

### `templates/base/_types.tpl`

- access：`read`
- operations：consume `base.map` 契约。

### `templates/api-resources/Definitions/_NodeAffinity.tpl`

- access：`read`
- operations：consume `definitions.nodeAffinity` 契约。

### `templates/api-resources/Definitions/_PodAffinity.tpl`

- access：`read`
- operations：consume `definitions.podAffinity` 契约。

### `templates/api-resources/Definitions/_PodAntiAffinity.tpl`

- access：`read`
- operations：consume `definitions.podAntiAffinity` 契约。

## 验证设计

- 最小有效：仅提供 `nodeAffinity.required` map，渲染出对应 `nodeAffinity` 字段。
- 较完整有效：三类 affinity 同时以 map 提供（含 `*Alias` 写法），按 `nodeAffinity`、`podAffinity`、`podAntiAffinity` 顺序完整输出。
- 关键失败：`nodeAffinity` 传入字符串或列表，渲染失败为 `[definitions.affinity] nodeAffinity: must be map type`。
- 空边界：三类字段均缺失或为空，`definitions.affinity` 返回空输出，不产生空 map。
- 依赖边界：在 `/tmp/sd-kube-chart/` 新建的最小 application Chart 中调用本 Chart 模板，使用真实依赖。
