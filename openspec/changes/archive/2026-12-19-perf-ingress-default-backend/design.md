# 统一 Ingress 后端简写设计

## 技术目标

| capability | artifact-type | target |
|---|---|---|
| `base.env` | Helm 正则常量 | `templates/base/_env.tpl` |
| `networking.ingressSpec`、`networking.ingressSpec.backend`、`networking.ingressSpec.rule` | Helm 命名模板 | `templates/api-resources/Networking/_IngressSpec.tpl` |
| `networking.ingress` | 配置示例 | `examples/Ingress.yaml` |
| `networking.ingress` | 示例说明 | `examples/README.md` |

## 设计决策

### Decision: 分离规则和后端的匹配范围

- requirements：`字符串匹配与失败边界`、`保留现有输入形态和路径行为`
- choice：在 `base.env` 中更新两个首尾锚定的正则。`K8S.INGRESS_RULE` 按顺序捕获可选的路径类型、以斜杠开头的路径、非空后端文本，保留枚举与箭头空白规则。`K8S.INGRESS_BACKEND` 仅捕获组名、类型、资源名、服务名、端口五个字符串，后端字段排除空白、斜杠与冒号。仅组名在资源分支可为空。
- rationale：路径和后端分别全量匹配，消除默认后端中先捕获再拒绝路径的逻辑。

### Decision: 统一构造后端

- requirements：`两个入口的后端简写`、`字符串匹配与失败边界`
- choice：两个入口都将已解码的后端文本交给 `networking.ingressSpec.backend`。按非空 kind 选择资源分支，保留 kind，省略空组名，仅组名及各 name 转小写。用 `TYPES.POSITIVE_INT` 区分数字端口与命名端口，最终整数渲染沿用下游能力。调用方用 `fromYaml` 恢复结果并检查解析错误。
- rationale：共享语法和构造逻辑，避免两个入口产生不同的字段或端口类型。

### Decision: 保留入口职责

- requirements：`保留现有输入形态和路径行为`、`字符串匹配与失败边界`
- choice：默认后端保留对象与字符串分派，字符串从原始 YAML 标量解码后去首尾空白，拒绝箭头。规则条目保留 host 和 path，继续用 `base.string.enum` 处理显式类型，省略时取 `Prefix`。仅替换后端构造，原生输入、路径聚合、下游委托及 TLS 逻辑保持不变。
- rationale：简写的大小写处理仅作用于简写输入。原生对象和数组沿用原有校验。

### Decision: 同步简写示例

- requirements：`两个入口的后端简写`、`字符串匹配与失败边界`
- choice：按文档规则同步两份稳定示例中默认后端的简写和归一化说明，保留原生对象的字段名及 TLS 自身的分隔符约定。
- rationale：当前示例使用移除的关键字，且将默认后端与 TLS 的分隔符写在一起。

## 依赖契约

### Dependency: `base.env`

- availability：existing
- source：`templates/base/_env.tpl`
- operation：update
- input：任意占位值，本处传空字符串
- output：可由 fromYaml 恢复的静态常量 map，含两个 Ingress 正则和 TYPES.POSITIVE_INT
- ownership：只更新两个 Ingress 正则与注释。消费方负责匹配和失败处理

### Dependency: `networking.ingressSpec.backend`

- availability：existing
- source：`templates/api-resources/Networking/_IngressSpec.tpl`
- operation：update
- input：已解码的后端字符串，不含路径规则前缀
- output：单个非空 YAML map，仅含 resource 或 service。空白或格式非法时中断
- ownership：统一解析和归一化。数字端口写入 number，字段合法性及最终类型由下游处理

### Dependency: `networking.ingressSpec.rule`

- availability：existing
- source：`templates/api-resources/Networking/_IngressSpec.tpl`
- operation：update
- input：含 host、entry 两个字符串的 dict
- output：含 host 与单元素 http.paths 的 YAML map，条目或后端无效时中断
- ownership：处理路径与类型，复用后端模板。父模板负责聚合

### Dependency: `base.get`

- availability：existing
- source：`templates/base/_get.tpl`
- operation：consume
- input：上下文和 defaultBackend 或 rules 组成的 list
- output：YAML 文本，未命中可选字段时为空，非法参数中断
- ownership：按既有优先级取值，入口判别形态

### Dependency: `base.string.normalize`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：base.get 返回的原始 YAML 标量文本
- output：解码后的字符串，空或 null 返回空串，非字符串或解码失败中断
- ownership：只解码默认后端字符串，调用方处理首尾空白

### Dependency: `base.string.enum`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：显式 pathType 与官方允许值列表组成的 list
- output：枚举原始拼写，非法输入或未命中时中断
- ownership：忽略大小写匹配，规则模板负责默认值

### Dependency: `base.isFromYamlError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：fromYaml 的结果
- output：布尔字符串，错误 map 返回 true，其余返回 false
- ownership：识别 map 解析错误，调用方负责分派或中断

### Dependency: `base.isFromYamlArrayError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：fromYamlArray 返回的 slice
- output：布尔字符串，数组解析错误返回 true，其余返回 false
- ownership：识别原生数组解析错误，调用方决定是否中断

### Dependency: `definitions.ingressBackend`

- availability：existing
- source：`templates/api-resources/Definitions/_IngressBackend.tpl`
- operation：consume
- input：原生或解析后的 IngressBackend map
- output：不带父键的 YAML 字段片段，两个分支均空、同时生效或字段非法时中断
- ownership：校验互斥关系并委托渲染后端字段

### Dependency: `definitions.ingressRule`

- availability：existing
- source：`templates/api-resources/Definitions/_IngressRule.tpl`
- operation：consume
- input：含 host、http 的 IngressRule map
- output：不带父键的 YAML 字段片段，主机或路径结构非法时中断
- ownership：校验主机并委托路径和后端渲染

### Dependency: `base.field`

- availability：existing
- source：`templates/base/_field.tpl`
- operation：consume
- input：由字段名、恢复的值、base.map 或 base.slice 组成的 list
- output：YAML 键值片段，渲染值为空时省略，非法参数中断
- ownership：渲染已生效的 defaultBackend 和 rules 字段

### Dependency: `base.map`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：默认后端 map
- output：YAML 对象，空 map 输出 {}，类型错误中断
- ownership：最终对象类型校验和序列化

### Dependency: `base.slice`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：规则列表 slice
- output：YAML 数组，空 slice 输出 []，类型错误中断
- ownership：最终列表类型校验和序列化

## 代码边界

### `templates/base/_env.tpl`

- access：write
- operations：`update K8S.INGRESS_BACKEND`、`update K8S.INGRESS_RULE`
- writable-scopes：仅这两个正则及其捕获说明，`TYPES.POSITIVE_INT` 只读

### `templates/api-resources/Networking/_IngressSpec.tpl`

- access：write
- operations：`update networking.ingressSpec.backend`、`update networking.ingressSpec.rule`、`update networking.ingressSpec`
- writable-scopes：两个辅助模板及其契约注释，主模板的默认后端简写说明、示例、原始取值与字符串分支。对象分支、规则聚合和其他字段只读

### `examples/Ingress.yaml`

- access：write
- operations：`update defaultBackend` 简写说明和示例
- writable-scopes：仅默认后端简写注释块

### `examples/README.md`

- access：write
- operations：`update networking.ingress` 的默认后端说明
- writable-scopes：仅涉及默认后端简写和分隔符的两条注意事项，分开说明 TLS 的既有格式

### `templates/base/_get.tpl`

- access：read
- operations：`consume base.get`

### `templates/base/_convert.tpl`

- access：read
- operations：`consume base.string.normalize`、`consume base.string.enum`、`consume base.isFromYamlError`、`consume base.isFromYamlArrayError`

### `templates/api-resources/Definitions/_IngressBackend.tpl`

- access：read
- operations：`consume definitions.ingressBackend`

### `templates/api-resources/Definitions/_IngressRule.tpl`

- access：read
- operations：`consume definitions.ingressRule`

### `templates/base/_field.tpl`

- access：read
- operations：`consume base.field`

### `templates/base/_types.tpl`

- access：read
- operations：`consume base.map`、`consume base.slice`

## 验证设计

在 `/tmp/sd-kube-chart/perf-ingress-default-backend/` 的最小 application Chart 中加载真实的 `_env.tpl`、`_IngressSpec.tpl` 和必要依赖。逐例执行 `/opt/homebrew/bin/helm template perf-ingress-default-backend /tmp/sd-kube-chart/perf-ingress-default-backend --kube-version 1.36.0 -f <场景文件>`，不替换任何被测依赖。记录退出码与关键输出。

- V1 最小输入只提供 `defaultBackend: "WEB:80"`。再将规格的四组简写逐组同时用于默认后端与路径规则，对照预期值和两个位置的完整对象，检查组名缺省、大小写、数字与命名端口的类型和互斥字段。
- V2 回归首尾空白、箭头两侧零个或多个空白、同一主机多路径、三种显式路径类型及省略类型。覆盖原生对象、原生数组及 TLS 简写，核对路径与原生字段保持原值。
- V3 逐例覆盖规格中的旧格式、路径前缀、缺段、多段、内部空白、非法类型和非法规则。对共同的后端错误分别验证两个入口，断言非零退出并核对报错来源。
