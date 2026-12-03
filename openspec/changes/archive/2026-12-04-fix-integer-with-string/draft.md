---
change-id: fix-integer-with-string
updated_at: "2026-12-04T00:15:30Z"
---

# integer 字段接受纯数字字符串

## 目标

- 检查 `templates/` 目录及全部子目录中的所有 tpl 模板，对照官方文档的字段定义，使所有 integer 类型字段除原生数字外，也接受纯数字字符串。
- 一并纳入官方文档未标注为 integer、但以整数形态使用的字段；Quantity 字段按 CPU、内存、存储与扩展资源四类收束输入。

## 需求

- 覆盖 `templates/` 目录及其全部子目录中的所有 tpl 模板。
- 字段是否属于 integer 以对应官方文档的字段定义为准。
- 纯数字字符串统一规则：先去除首尾空白；剩余内容必须全部为十进制数字，不接受 `+` / `-` 号；前导零在渲染前剔除；去除空白后为空时中断报错。
- 传入纯数字字符串时渲染结果与传入等价非负原生数字一致；传入原生数字时行为不变。
- 纯数字字符串超出 int64 范围或字段自身范围时中断报错，错误信息给出适用范围。
- integer 字段的负值仅通过原生数字表达；带符号字符串按非纯数字字符串中断。负值是否接受由字段语义决定：`tolerationSeconds` 接受原生负整数并按 0 输出；`fsGroup`、`runAsGroup`、`runAsUser` 仅接受非负值，负值中断。Quantity 字段不接受负值。
- 显式空字符串与仅空白字符串的报错在字段层通过存在性判断实现，只对 integer 字段生效；不改变 `base.get` 对其他字段的空值语义。
- `NodeSelectorRequirement` / `NodeSelectorTerm` 在 operator 为 `Gt` / `Lt` 时的 `values` 属于特殊情况：API 类型为字符串但语义为整数且允许负数；该字段不适用通用无符号规则。
- Quantity 字段一并纳入，并按以下四类收束：
  - CPU：只接受非负原生整数、纯数字字符串，或 `<integer>m`（整数毫核）；不接受小数、指数、符号与其他单位。
  - 内存：只接受 `<integer><单位>`；单位限 binarySI（Ki、Mi、Gi、Ti、Pi、Ei）与 decimalSI（k、M、G、T、P、E）；必须带单位，不接受裸整数、小数、指数与 `m`。
  - 存储：只接受 `<integer><单位>`；单位与内存相同；必须带单位，不接受裸整数、小数、指数、符号、`m` 与其他单位；存储使用独立类别，不得隐式复用内存字段语义。
  - 扩展资源：只接受非负原生整数或纯数字字符串；不接受单位、小数与指数。
- Quantity 字段分类：`resources` 的 `cpu` 使用 CPU 规则；`memory`、`emptyDir.sizeLimit`、`hugepages-<size>` 及其值使用内存规则；`ephemeral-storage` 使用存储规则；形如 `<prefix>/<name>` 的扩展资源使用扩展资源规则；`resourceFieldRef.divisor` 按对应资源使用 CPU、内存或存储规则；`volumeResourceRequirements` 的 `limits` / `requests` 使用存储规则。
- Quantity 的整数部分沿用纯数字字符串规则：去除首尾空白、不接受符号、剔除前导零；CPU 的 `m` 后缀与内存单位按上述集合精确匹配并保留。
- Quantity 的现有专用校验（CPU 毫核、hugepages、divisor 等）按本收束规则调整，不再接受官方格式中的小数、指数、符号与内存 `m` 等超出范围形式。
- 不属于字段合法格式的字符串在模板内中断报错：由持有字段的模板或复用的公共模板能力负责，不得把非法值交给 API 拒绝。
- `allowQuoted` 开关保留，用于特殊情况；每个 integer 字段是否接受带引号整数字符串按字段语义分析决定。

## 期望输入格式

- integer 字段接受原生数字，或去除首尾空白后仅由十进制数字组成、允许前导零的字符串。
- CPU 字段接受非负原生整数、纯数字字符串，或 `<integer>m` 字符串。
- 内存字段接受 `<integer><单位>` 字符串；单位限于 Ki、Mi、Gi、Ti、Pi、Ei、k、M、G、T、P、E。
- 扩展资源字段接受非负原生整数或纯数字字符串。

## 约束

- 原生数字按 Helm 解析结果判定；无小数 float64 与整数等价。
- 仅使用 Helm 内置函数、Go Template、Sprig 与 Helm 特有函数，不得臆造函数。
- 保持 library Chart 与 `kubeVersion: ">=1.36.0"` 基线。
- 代码精练简洁，不重复实现转换逻辑。

## 非目标

- 不新增字段，不改变字段语义与默认值；输入接受与失败行为按本变更规则调整。
- 不放宽本次未纳入字段的类型约束。
- `values.schema.json` 的类型约束暂不处理，作为开发完成后的独立任务。
- 不改变文件模式字段已有的八进制字符串语义；`defaultMode` / `mode` 为统一前导零规则的例外，按现有实现处理。
- 不修改 `base.get` 的全局空值语义；显式空字符串判断只在 integer 字段层增加。
- Quantity 公共能力按 `base.quantity` 分派器 + `base.quantity.cpu` / `base.quantity.memory` / `base.quantity.storage` / `base.quantity.extended` 子能力组织；子能力不作为字段直接入口，仅由分派器或比较器调用；`base.quantity.ge` 只做存储类比较。
- 不实现 Quantity 的通用 canonical form；仅归一化首尾空白与整数部分前导零，数值与单位形态按收束规则保留。
- 不改变 0 值在各字段的现有生效与省略语义。

## 验收

- 逐个 integer 字段验证：纯数字字符串与等价非负原生数字渲染结果一致，原生数字结果不变。
- `tolerationSeconds` 原生负整数按 0 输出；`fsGroup`、`runAsGroup`、`runAsUser` 原生负值中断；带 `+` / `-` 号的字符串中断。
- 显式空字符串与仅空白字符串中断；未设置与 null 仍按未配置处理（字段级判断，不改变 `base.get`）。
- 超出 int64 或字段范围的字符串中断，错误信息包含适用范围。
- 文件模式 `defaultMode` / `mode` 的 `"0644"` 仍渲染为 420。
- `NodeSelectorRequirement` / `NodeSelectorTerm` 在 `Gt` / `Lt` 下的带符号整数字符串仍可用。
- CPU 字段验证：`1`、`"1"`、`"500m"` 可渲染；`0.5`、`"0.5"`、`"1Gi"`、`"1e3"` 中断；`"0500m"` 渲染为 `500m`。
- 内存字段验证：`"1Gi"`、`"512Mi"`、`"1G"` 可渲染；`1`、`"1"`、`"1.5Gi"`、`"1e3"`、`"1m"` 中断；`"01Gi"` 渲染为 `1Gi`。
- 扩展资源字段验证：`1`、`"01"` 可渲染，`"01"` 渲染为 `1`；`"1Gi"`、`"1m"` 中断。
- 存储字段验证：`"1Gi"`、`"512Mi"`、`"1G"` 可渲染；`1`、`"1"`、`"1.5Gi"`、`"1e3"`、`"1m"` 中断；`"01Gi"` 渲染为 `1Gi`。
- `resourceFieldRef.divisor`、`emptyDir.sizeLimit` 与 `volumeResourceRequirements` 按对应资源类型执行 CPU、内存或存储规则。
- 所有被修改的模板可通过 `helm template` 渲染。
