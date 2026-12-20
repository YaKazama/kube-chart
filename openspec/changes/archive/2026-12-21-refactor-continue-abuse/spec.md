---
updated_at: "2026-12-20T15:58:06Z"
---

# Gateway API 模板严格数组元素与空段校验规格

## ADDED Requirements

### Requirement: 数组元素非法空值统一中断

系统 MUST 在 Gateway API 模板的所有数组字段中拒绝空白字符串、空对象 `{}` 与 `null` 元素，并在遇到这些元素时中断渲染，不得静默跳过。该规则 MUST 适用于仅对象数组、对象或字符串简写混写数组与字符串数组，覆盖 `parentRefs`、`hostnames`、`rules`、`matches`、`headers`、`filters`、`backendRefs`、`targetRefs`、`from`、`to`、`caCertificateRefs`、`subjectAltNames`、`set`、`add` 与 `remove` 等字段。数组字段本身的必填与可选取值语义 MUST 保持不变：可选字段缺失、字段级 `null`、显式空数组或归一化后未产生有效项 MUST 按未设置省略；必填字段缺失、字段级 `null`、显式空数组或归一化后为空 MUST 按既有规则中断；数组元素级非法空值 MUST 不区分字段必填或可选，一律中断渲染。

#### Scenario: 仅对象数组包含非法空值元素

- **WHEN** `matches`、`rules`、`caCertificateRefs`、`subjectAltNames` 或 `HTTPHeaderFilter` 的 `set`/`add` 等仅接受对象的数组包含空白字符串、空对象 `{}` 或 `null` 元素
- **THEN** 渲染中断并报告对应字段路径

#### Scenario: 混合数组包含非法空值元素

- **WHEN** `parentRefs`、`targetRefs`、`from`、`to`、`headers`、`filters` 或 `backendRefs` 等对象或字符串简写混写数组包含空白字符串、空对象 `{}` 或 `null` 元素
- **THEN** 渲染中断并报告对应字段路径

#### Scenario: 字符串数组包含非法空值元素

- **WHEN** `hostnames` 或 `HTTPHeaderFilter` 的 `remove` 数组包含空白字符串、空对象 `{}` 或 `null` 元素
- **THEN** 渲染中断并报告对应字段路径

#### Scenario: 字段级必填与可选空值语义保持

- **WHEN** 可选数组字段缺失、字段级 `null` 或为空数组，或必填数组字段缺失、字段级 `null` 或为空数组
- **THEN** 可选字段按未设置省略且不触发元素级中断；必填字段按既有规则中断

### Requirement: 抽象字符串列表空段直接中断

抽象字符串列表中的空段（拆分后去除首尾空白为空）MUST 视为非法输入并中断渲染，不得跳过空段或忽略空括号。该规则 MUST 覆盖 `BackendTLSPolicyValidation` 简写中 `caCertificateRefs` 的 `@(...)` 逗号列表与 `subjectAltNames` 的 `subject (...)` 逗号列表（含 `@()`、`subject ()` 与仅空白括号），`GRPCBackendRef` 简写中 `filters (...)` 的逗号分组列表（含空内容括号），以及 TCPRoute、TLSRoute、UDPRoute 规则简写中 `->` 后逗号分隔的 `backendRefs` 列表。合法非空列表项 MUST 保持既有归一化、去重、数量上限与渲染行为。

#### Scenario: Validation 简写列表空段或空括号

- **WHEN** `validation` 简写包含 `@(/ConfigMap/ca,)`、`@(,/ConfigMap/ca)`、`@(/ConfigMap/ca, , /ConfigMap/cb)`、`@()`、`subject ()`、`subject ( )` 或 `subject (Hostname:api.example.com,)` 等空段或空括号
- **THEN** 渲染中断并报告对应字段路径，不再忽略或省略空段

#### Scenario: 内嵌 filters 列表空段或空括号

- **WHEN** `backendRefs` 简写中的 `filters (...)` 包含 `filters ()`、`filters ( )`、`filters (ExtensionRef -> /ConfigMap/foo,)`、`filters (,ExtensionRef -> /ConfigMap/foo)` 或 `filters (ExtensionRef -> /ConfigMap/foo, , ExtensionRef -> /ConfigMap/bar)`
- **THEN** 渲染中断并报告对应 `filters` 字段路径

#### Scenario: TCP/TLS/UDP 规则后端列表空段

- **WHEN** TCPRoute、TLSRoute 或 UDPRoute 的规则简写在 `->` 后包含 `svc:443, , api:443`、尾随逗号或前导逗号等空段
- **THEN** 渲染中断并报告对应 `backendRefs` 字段路径

#### Scenario: 合法抽象列表保持等价

- **WHEN** 上述列表使用合法非空项
- **THEN** 渲染结果与等价原生对象输入一致，既有去重与数量上限行为保持不变

### Requirement: parentRefs 重复选择器去重与既有边界保持

系统 MUST 保留 `parentRefs` 重复父资源选择器的去重行为：补全默认 `group`、`kind` 与 Route 命名空间后身份相同且 `sectionName`/`port` 选择值相同的重复项 MUST 去重并保留首次出现项，不得因重复而中断；同一父资源的 `sectionName`/`port` 字段使用组合不一致时 MUST 保持中断；去重后的数量上限与原字段必填/可选省略规则 MUST 保持不变。

#### Scenario: 重复父资源选择器去重保留首次

- **WHEN** `parentRefs` 包含归一化后属于同一父资源且选择值相同的重复项，包括字符串简写与对象等价、省略默认值与显式默认值等价
- **THEN** 仅保留首次出现项并正常渲染，不触发中断

#### Scenario: 同一父资源选择字段使用不一致仍中断

- **WHEN** 同一父资源的各项中一项设置 `sectionName` 或 `port` 而另一项未设置，或选择字段使用组合不一致
- **THEN** 渲染中断

## 非目标

- 不重构与数组元素空值、抽象列表空段及上下文别名无关的字段校验、归一化、渲染与数量上限逻辑。
- 不修改公共基础模板及其他目录模板，不改变字段级必填与可选字段的既有取值契约。
- 不改变合法输入的渲染输出、字段顺序与 `parentRefs` 去重语义，不改变 `sessionPersistence` 等可选槽位简写的既有语义。
