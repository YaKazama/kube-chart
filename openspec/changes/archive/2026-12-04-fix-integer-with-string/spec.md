---
updated_at: "2026-12-04T00:15:30Z"
---

# integer 字段接受纯数字字符串规格

## Purpose

为 `templates/` 及全部子目录中的 integer 字段提供统一的纯数字字符串输入，并把 Quantity 字段收束为 CPU、内存、存储与扩展资源四类可预测格式，同时保持原生数字、零值与既有字段语义不变。

## ADDED Requirements

### Requirement: integer 字段字符串输入

系统 MUST 对所有 integer 字段接受原生整数、无小数整数浮点，以及去除首尾空白后仅由十进制数字组成的字符串。字符串在渲染前 MUST 剔除前导零；带 `+` / `-` 号的字符串、小数点、空字符串与仅空白字符串 MUST 在模板渲染阶段中断。负值 MUST 仅通过原生数字表达，是否接受 MUST 按字段语义确定；字段是否接受带引号整数字符串 MUST 按字段语义确定。

#### Scenario: 纯数字字符串

- **WHEN** integer 字段取值为 `"3"`、`"0012"` 或 `" 42 "`
- **THEN** 分别渲染为 `3`、`12` 与 `42`

#### Scenario: 原生数字保持不变

- **WHEN** integer 字段取值为原生 `0`、`3` 或 `3.0`
- **THEN** 分别渲染为 `0`、`3` 与 `3`

#### Scenario: 带符号或非纯数字字符串中断

- **WHEN** integer 字段取值为 `"-1"`、`"+3"`、`"1.5"` 或 `"abc"`
- **THEN** 中断渲染

#### Scenario: 显式空字符串中断

- **WHEN** integer 字段取值为 `""` 或 `"   "`
- **THEN** 中断渲染；字段缺失或为 `null` 时仍按未配置处理，不输出该字段

### Requirement: 负值字段语义

系统 MUST 按字段语义处理原生负整数：

- `tolerationSeconds` MUST 接受原生负整数并渲染为 `0`；带符号字符串 MUST 中断。
- `fsGroup`、`runAsGroup`、`runAsUser` MUST 只接受非负整数；原生负值 MUST 中断。
- 任何 integer 字段的 `+` / `-` 号字符串 MUST 中断。

#### Scenario: tolerationSeconds 负值

- **WHEN** `tolerationSeconds` 取值为原生 `-1`、`-2` 或 `0`
- **THEN** 分别渲染为 `0`、`0` 与 `0`

#### Scenario: 安全上下文字段负值

- **WHEN** `fsGroup`、`runAsGroup` 或 `runAsUser` 取值为原生 `-1`
- **THEN** 中断渲染

#### Scenario: 负值字符串

- **WHEN** `tolerationSeconds` 取值为 `"-1"` 或其他 integer 字段取值为带 `+` / `-` 号的字符串
- **THEN** 中断渲染

### Requirement: integer 字段范围与错误信息

系统 MUST 在字符串超出 int64 范围或字段自身范围时中断渲染，并在错误信息中给出适用范围。原生数字的既有范围校验与输出 MUST 保持不变。

#### Scenario: 超出 int64 上界

- **WHEN** integer 字段取值为 `"9223372036854775808"`
- **THEN** 中断渲染，错误信息包含 `[0, 9223372036854775807]`

#### Scenario: 超出字段范围

- **WHEN** `replicas` 取值为 `"2147483648"`
- **THEN** 中断渲染，错误信息包含 `[0, 2147483647]`

### Requirement: integer 字段覆盖与特殊字段

系统 MUST 覆盖 `templates/` 及全部子目录中按 Kubernetes API v1.36 文档定义为 integer 的字段。`NodeSelectorRequirement` / `NodeSelectorTerm` 在 operator 为 `Gt` / `Lt` 时的 `values` MUST 保持带符号整数字符串；文件模式字段 `defaultMode` / `mode` MUST 保持既有八进制字符串语义。

#### Scenario: Gt/Lt 带符号值

- **WHEN** `NodeSelectorRequirement.values` 为 `["-1"]` 且 operator 为 `Gt`
- **THEN** 渲染为 `"-1"`，不按无符号规则中断

#### Scenario: 文件模式八进制字符串

- **WHEN** `defaultMode` 或 `mode` 取值为 `"0644"`
- **THEN** 渲染为十进制 `420`

### Requirement: CPU Quantity 输入

系统 MUST 对 CPU 类 Quantity 只接受非负原生整数（含无小数 float64）、纯数字字符串或 `<integer>m` 字符串。小数、指数、符号、其他单位与超出 int64 范围的整数 MUST 在模板渲染阶段中断，失败信息 MUST 给出该类别接受的格式。整数部分 MUST 去除首尾空白并剔除前导零；`m` 后缀 MUST 保留。

#### Scenario: CPU 合法输入

- **WHEN** `resources.cpu` 或 CPU 类 `resourceFieldRef.divisor` 取值为 `1`、`"1"`、`"500m"` 或 `"0500m"`
- **THEN** 分别渲染为 `1`、`1`、`500m` 与 `500m`

#### Scenario: CPU 非法格式

- **WHEN** CPU 类 Quantity 取值为 `0.5`、`"0.5"`、`"1Gi"`、`"1e3"`、`"-1"` 或 `"1M"`
- **THEN** 中断渲染，失败信息包含 `<integer>` 与 `<integer>m`

#### Scenario: CPU 整数范围

- **WHEN** CPU 类 Quantity 取值为 `"9223372036854775808"`
- **THEN** 中断渲染，失败信息包含 `[0, 9223372036854775807]`

### Requirement: 内存 Quantity 输入

系统 MUST 对内存类 Quantity 只接受 `<integer><单位>` 字符串；单位 MUST 为 binarySI 的 Ki、Mi、Gi、Ti、Pi、Ei 或 decimalSI 的 k、M、G、T、P、E。裸整数、小数、指数、符号、`m`、其他单位与超出 int64 范围的整数 MUST 在模板渲染阶段中断，失败信息 MUST 给出该类别接受的格式。整数部分 MUST 去除首尾空白并剔除前导零；单位 MUST 按输入精确匹配并保留。裸 `0` MUST 作为零值例外保留，继续按对应字段既有零值语义处理。

#### Scenario: 内存合法输入

- **WHEN** 内存类 Quantity 取值为 `"1Gi"`、`"512Mi"`、`"1G"` 或 `"01Gi"`
- **THEN** 分别渲染为 `1Gi`、`512Mi`、`1G` 与 `1Gi`

#### Scenario: 内存非法格式

- **WHEN** 内存类 Quantity 取值为 `1`、`"1"`、`"1.5Gi"`、`"1e3"`、`"1m"`、`"1gi"` 或 `"1GiB"`
- **THEN** 中断渲染，失败信息包含允许的 binarySI 与 decimalSI 单位集合

#### Scenario: 内存零值

- **WHEN** 内存类 Quantity 取值为原生 `0`、`"0"`、`"00"` 或 `"0Gi"`
- **THEN** 原生 `0` 与字符串 `"0"` / `"00"` 继续按对应字段既有零值语义处理，`"0Gi"` 按 `<integer><单位>` 正常渲染

### Requirement: 存储 Quantity 输入

系统 MUST 对存储类 Quantity 只接受 `<integer><单位>` 字符串；单位 MUST 为 binarySI 的 Ki、Mi、Gi、Ti、Pi、Ei 或 decimalSI 的 k、M、G、T、P、E。裸整数、小数、指数、符号、`m`、其他单位与超出 int64 范围的整数 MUST 在模板渲染阶段中断，失败信息 MUST 给出该类别接受的格式。整数部分 MUST 去除首尾空白并剔除前导零；单位 MUST 按输入精确匹配并保留。存储类 MUST 使用独立类别，不得隐式复用内存类字段语义；裸 `0` MUST 作为零值例外保留，继续按对应字段既有零值语义处理。

#### Scenario: 存储合法输入

- **WHEN** 存储类 Quantity 取值为 `"1Gi"`、`"512Mi"`、`"1G"` 或 `"01Gi"`
- **THEN** 分别渲染为 `1Gi`、`512Mi`、`1G` 与 `1Gi`

#### Scenario: 存储非法格式

- **WHEN** 存储类 Quantity 取值为 `1`、`"1"`、`"1.5Gi"`、`"1e3"`、`"1m"`、`"1gi"` 或 `"1GiB"`
- **THEN** 中断渲染，失败信息包含允许的 binarySI 与 decimalSI 单位集合

#### Scenario: 存储零值

- **WHEN** 存储类 Quantity 取值为原生 `0`、`"0"`、`"00"` 或 `"0Gi"`
- **THEN** 原生 `0` 与字符串 `"0"` / `"00"` 继续按对应字段既有零值语义处理，`"0Gi"` 按 `<integer><单位>` 正常渲染

### Requirement: 扩展资源 Quantity 输入

系统 MUST 对形如 `<prefix>/<name>` 的扩展资源只接受非负原生整数（含无小数 float64）或纯数字字符串。单位、小数、指数、符号与超出 int64 范围的整数 MUST 在模板渲染阶段中断，失败信息 MUST 给出该类别接受的格式。字符串 MUST 去除首尾空白并剔除前导零。

#### Scenario: 扩展资源合法输入

- **WHEN** 扩展资源取值为 `1` 或 `"01"`
- **THEN** 分别渲染为 `1` 与 `1`

#### Scenario: 扩展资源非法格式

- **WHEN** 扩展资源取值为 `"1Gi"`、`"1m"`、`0.5`、`"1e3"` 或 `"-1"`
- **THEN** 中断渲染，失败信息包含纯整数格式

### Requirement: Quantity 字段分类与归一化

系统 MUST 按字段身份应用收束规则：`resources.cpu` 与 CPU 类 `resourceFieldRef.divisor` 使用 CPU 规则；`resources.memory`、`emptyDir.sizeLimit`、`resources` 中的 `hugepages-<size>` 及其值、内存类 `resourceFieldRef.divisor` 使用内存规则；`resources.ephemeral-storage`、存储类 `resourceFieldRef.divisor` 与 `volumeResourceRequirements` 的 `limits` / `requests` 使用存储规则；`resources` 中的扩展资源键使用扩展资源规则。所有 Quantity 值 MUST 在模板渲染阶段完成校验与归一化，MUST NOT 把非法值交给 Kubernetes API 拒绝；除首尾空白与整数部分前导零外，MUST NOT 改写数值或单位。`volumeResourceRequirements` 的共同资源键上，`requests` 超过 `limits` 时 MUST 中断；该比较 MUST 使用存储类 Quantity。

#### Scenario: Quantity 字段分类

- **WHEN** 同名字段分别出现在 `resources.cpu`、`resources.memory`、`resources.ephemeral-storage`、`hugepages-2Mi`、扩展资源键、`resourceFieldRef.divisor`、`emptyDir.sizeLimit` 与 `volumeResourceRequirements`
- **THEN** 各字段按 cpu、memory、storage、extended 类别接受对应格式，不符合该类别格式时中断

#### Scenario: Quantity 归一化

- **WHEN** CPU 为 `"001"` 或内存为 `"0001Gi"`
- **THEN** 分别渲染为 `1` 与 `1Gi`，不改为其他等价单位

#### Scenario: Volume requests 超过 limits

- **WHEN** `volumeResourceRequirements` 的同一资源键上 `requests` 大于 `limits`
- **THEN** 中断渲染

### Requirement: 显式空值判断范围

系统 MUST 仅对 integer 字段启用显式空字符串与仅空白字符串中断；其他字段的空值语义 MUST 保持不变。

#### Scenario: 非 integer 字段空字符串

- **WHEN** 非 integer 字段取值为 `""` 或仅空白字符串
- **THEN** 按该字段原有语义处理，不因 integer 字段空值规则中断

## 非目标

- 不新增字段，不改变字段语义与默认值；输入接受与失败行为按本变更规则调整。
- 不放宽本变更未纳入字段的类型约束。
- `values.schema.json` 的类型约束不处理。
- 不改变文件模式字段已有的八进制字符串语义。
- 不改变其他字段的全局空值语义；显式空字符串判断只对 integer 字段生效。
- 不实现 Quantity 的通用 canonical form；仅归一化首尾空白与整数部分前导零，数值与单位形态按收束规则保留。
- 不改变 0 值在各字段的现有生效与省略语义；内存裸 `0` 作为零值例外保留。
