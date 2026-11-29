# 移除 definitions.nodeSelectorRequirement 空输入守卫设计

## 技术目标

- capability：`definitions.nodeSelectorRequirement`
- artifact-type：Helm library chart 命名模板
- target：`templates/api-resources/Definitions/_NodeSelectorRequirement.tpl` 中的 `definitions.nodeSelectorRequirement`

## 设计决策

### Decision: 删除空输入守卫并同步契约注释

- requirements：`definitions.nodeSelectorRequirement 字段渲染`
- choice：删除 define 体首层 `{{- if . }}` 与对应闭合 `{{- end }}`，主体左移 2 空格；不引入替代空值判定；头注释中的空 map 行为改为触发 key 必填失败。
- rationale：空 map 不再是合法入参，必填边界由既有取值能力统一承担；保留守卫或等价判定会与规格的失败边界冲突，并比其他 Definitions 模板多一层不可达分支。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list <上下文> "key"|"operator" "" "" true` 与 `list <上下文> "values"`
- output：可 `fromYaml`/`fromYamlArray` 解析的 YAML 字符串；必填路径缺失或为空时 `fail`
- ownership：`base.get` 负责数据源优先级、别名识别、合并、类型门禁与必填校验；本层只负责字段语义与输出顺序

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`base.get` 返回的标量文本；不做预 trim
- output：解码后的 string，空输入返回空字符串；非 string 解码结果中断渲染
- ownership：`base.string.normalize` 负责 YAML 标量语义解码；本层负责 trim 与空值判定

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list <key> <value> <渲染模板> [<允许值列表>]`
- output：YAML 键值对；渲染结果为空时不输出字段；枚举不在允许值列表时中断渲染
- ownership：`base.field` 负责单字段渲染、枚举校验与空渲染省略；本层负责字段生效条件

### Dependency: `base.rawString`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：string 值
- output：原字符串，空字符串保留为空；非 string 输入中断渲染
- ownership：`base.rawString` 负责保留 key 原文；本层负责 key 的必填校验

### Dependency: `base.slice`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：slice
- output：YAML 列表文本；非 slice 输入中断渲染
- ownership：`base.slice` 负责列表类型门禁与序列化；本层负责 values 的 operator 约束

### Dependency: `base.isFromYamlArrayError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYamlArray` 返回值
- output：布尔字符串；空列表返回 `"false"`
- ownership：`base.isFromYamlArrayError` 负责识别解析错误；本层负责错误消息

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`consume`
- input：`""`
- output：可 `fromYaml` 解析的常量 Map；本模板只读取 `TYPES.INT`
- ownership：`base.env` 维护常量定义；本层只使用整数形态正则校验 Gt、Lt 的 values

## 代码边界

### `templates/api-resources/Definitions/_NodeSelectorRequirement.tpl`

- access：`write`
- operations：删除 define 体首层 `{{- if . }}` 与对应闭合 `{{- end }}`；主体左移 2 空格；更新头注释中的空 map 行为
- writable-scopes：`definitions.nodeSelectorRequirement` 的契约注释与 define 块体

### `templates/api-resources/Definitions/_NodeSelectorTerm.tpl`

- access：`read`
- operations：核对唯一调用方对 key、operator 非空与空条目跳过的保证

### `templates/base/_get.tpl`

- access：`read`
- operations：核对必填校验与返回值边界

### `templates/base/_convert.tpl`

- access：`read`
- operations：核对 `base.string.normalize`、`base.rawString`、`base.isFromYamlArrayError` 契约

### `templates/base/_field.tpl`

- access：`read`
- operations：核对枚举校验与空渲染省略契约

### `templates/base/_types.tpl`

- access：`read`
- operations：核对 `base.slice` 契约

### `templates/base/_env.tpl`

- access：`read`
- operations：核对 `TYPES.INT` 常量

## 验证设计

- 最小有效：真实 library chart 作为依赖，最小 application Chart 用 `{key: gpu, operator: Exists}` 调用，仅输出 key 与 operator。
- 较完整有效：In 与 values 场景并使用别名按键传入，输出按 key、operator、values 顺序包含三个字段。
- 关键失败：空 map 入参，`helm template` 失败且错误为 `[base.get] 'key': required field is missing or empty`。
- 非空入参失败回归：缺少 operator、非法 operator、Exists 携带 values 分别失败并包含对应字段错误。

fixture 边界：仅最小 application Chart 为 fixture，`base.*` 与 `definitions.*` 均来自当前真实 library chart，不使用同名替代实现。
