---
updated_at: "2026-12-19T08:43:17Z"
---

# Gateway API v1.7 UDPRoute 规格

## Purpose

让父 Chart 用原生数组或字符串简写描述同一条 UDP 转发规则，生成符合 [Gateway API v1.7 UDPRoute](https://gateway-api.sigs.k8s.io/reference/api-spec/1.7/spec/#udproute) 的单个资源。

## ADDED Requirements

### Requirement: 资源入口与字段顺序

`gateway-api.routing.udpRoute` MUST 接收父 Chart 构造的可写局部上下文，将当前 `.` 向下透传。资源固定为 `gateway.networking.k8s.io/v1` 的 `UDPRoute`。元数据遵循项目 ObjectMeta 契约，`spec` 必须存在。只输出生效字段，保持数组顺序。字段顺序如下。

| 层级 | 输出顺序 |
| --- | --- |
| 资源 | `apiVersion`、`kind`、`metadata`、`spec` |
| spec | `parentRefs`、`useDefaultGateways`、`rules` |
| ParentReference | `group`、`kind`、`namespace`、`name`、`sectionName`、`port` |
| UDPRouteRule | `name`、`backendRefs` |
| BackendRef | `group`、`kind`、`name`、`namespace`、`port`、`weight` |

#### Scenario: 最小资源

- **WHEN** 父 Chart 用含合法名称 `dns` 和 `spec.rules: "dns:53"` 的局部上下文调用 `gateway-api.routing.udpRoute`
- **THEN** 输出一个带元数据的 UDPRoute，唯一规则没有名称，唯一后端为 `name: dns` 和整数 `port: 53`，不补父引用、默认网关、组、类型、命名空间或权重。

#### Scenario: 身份与隔离

- **WHEN** 输入包含冲突的资源头、私有身份键、未知字段或 `status`
- **THEN** 固定资源头及元数据身份仍为 UDPRoute，忽略未定义字段，不输出私有键或状态，不改变共享输入或其他资源。

#### Scenario: 资源缺失必需数据

- **WHEN** 缺少有效的元数据命名来源，或 `spec` 缺失、为空或类型错误
- **THEN** 按对应的元数据或必填对象错误中断渲染。

### Requirement: 规则及后端集合

`spec.rules` MUST 是恰含一个规则对象的数组，或完整匹配下文 `rules` 语法的字符串。原生规则的 `name` 可选，`backendRefs` 必须是 1～16 个后端对象的数组。字符串的第一项捕获是可选规则名，第二项是完整后端串，分隔箭头与逗号两侧允许空白。无规则名时连同箭头省略。每个后端独立匹配，输出始终为一个规则对象及其有序后端数组。

#### Scenario: 多后端等价

- **WHEN** 输入 `resolve -> dns@apps:053#9, canary:53#0` 或等价原生数组
- **THEN** 两者输出相同的字段、类型与顺序。规则名为 `resolve`，首个后端的命名空间为 `apps`，两个端口均为整数 53，权重依次为整数 9 和 0。

#### Scenario: 集合与语法错误

- **WHEN** 规则缺失、为 0 或超过 1 项，原生规则或后端不是对象，后端缺失、为空或超过 16 项，或字符串含空名称加箭头、多重箭头、空后端、键值参数或残余字符
- **THEN** 对应字段渲染失败，不截断、不丢弃错误项、不切换另一种输入格式重试。

### Requirement: 父引用与默认网关

系统 MUST 接受可选的 `spec.parentRefs` 数组，最多 32 项。每项可为 [ParentReference](https://gateway-api.sigs.k8s.io/reference/api-spec/1.7/spec/#parentreference) 对象或单个引用字符串。缺失、null 或空集合时省略。引用同一对象时，按生效的组、类型、命名空间和名称判定身份，所有引用须使用相同的选择字段集合，且选择值组合互异。`spec.useDefaultGateways` 为可选实验性字符串，完整匹配 `All` 或 `None`，忽略大小写并输出官方拼写。省略时不输出，显式 `None` 保留。

#### Scenario: 复用同一父资源

- **WHEN** 输入 `edge@infra:53#dns` 和同一父资源的原生引用，后者选择 `sectionName: ntp` 及 `port: 123`，同时指定 `aLl`
- **THEN** 输出两个有序父引用，首项的名称、命名空间、分区和端口分别为 `edge`、`infra`、`dns`、53，随后输出 `useDefaultGateways: All`。

#### Scenario: 父引用与枚举失败

- **WHEN** 父引用类型错误、超过 32 项、同一父资源选择字段集合不一致或选择组合重复，或默认网关为非字符串或非法枚举
- **THEN** 对应字段渲染失败，非法枚举提示 `All` 和 `None`。

### Requirement: 引用字段与后缀

两类引用 MUST 在渲染前归一化。字符串按以下顺序不区分大小写地全量匹配，捕获值先为字符串。前四项依次为名称、命名空间、端口和分区名或权重，随后区分类型、组分隔符是否出现及组值。可选捕获缺失时省略对应字段，显式空组例外。原生对象应用相同的字段语义。

```text
rules         [<ruleName> -> ]<backend>[, <backend> ...]
backend       <name>[@namespace][:port][#weight][/kind][/group]
parentRefs[]  <name>[@namespace][:port][#sectionName][/kind][/group]
```

| 后缀 | 输出 kind | 输出 group |
| --- | --- | --- |
| 无 | 省略 | 省略 |
| `/Kind` | `Kind` | 省略 |
| `//group` | 省略 | `group` |
| `/Kind/group` | `Kind` | `group` |
| `/Kind/` | `Kind` | `""` |
| `//` | 省略 | `""` |

引用 `name` 为必填 ObjectName 字符串，长度 1～253。简写中的名称不可包含语法分隔符或空白。可选 `kind` 为 1～63 个字母、数字或连字符，首字符为字母，末尾不得为连字符，保留类型拼写。`namespace` 为 1～63 个字符的 DNS 标签。非空 `group`、规则名及 `sectionName` 为 1～253 个字符的点分标签。标签由小写字母、数字和内部连字符组成，按不区分大小写的输入匹配后输出小写。组可显式为空字符串。其余显式提供的名称不得为空白。

#### Scenario: 空组与缺省组

- **WHEN** 两类引用分别使用表中六种后缀及对应原生字段
- **THEN** 字段存在性和值逐行相同。`//example.com` 不输出 `kind`，`/Service/` 与 `/Service` 的区别是前者输出 `group: ""`。

#### Scenario: 非法引用

- **WHEN** 引用名称缺失、字段类型或格式非法、标识符超长、分隔符顺序错误、后缀多段、单独尾随一个斜杠，或 `@`、`:`、`#` 缺少值
- **THEN** 中断并指出错误字段或引用，不以空捕获代替匹配失败。

### Requirement: 端口和权重

系统 MUST 独立判断组与类型的默认语义。父引用默认指向 Gateway API 组的 Gateway，端口可选。[BackendRef](https://gateway-api.sigs.k8s.io/reference/api-spec/1.7/spec/#backendref) 默认指向核心组 Service，核心组 Service 必须提供服务端口，其他类型允许省略。省略命名空间时引用路由所在命名空间。端口范围 1～65535，后端相对权重范围 0～1000000，省略时由 API 赋予权重 1。数值接受整数或去除首尾空白的无符号十进制数字字符串，可含前导零，统一输出十进制整数。

#### Scenario: 边界与条件必填

- **WHEN** 父引用不写端口，后端为 `dns:00001#0`、`backup:65535#1000000` 和 `pool/BackendPool/example.com`
- **THEN** 父引用及扩展后端省略端口，前两个后端分别输出上下界整数，保留零权重，扩展后端不补权重。

#### Scenario: 数字失败

- **WHEN** 默认或显式核心组 Service 后端缺少端口，端口为 0 或 65536，权重为负或超过 1000000，或任一数值为空字符串、带符号字符串、小数、布尔值或集合
- **THEN** 对应字段渲染失败，禁止截断或以默认值兜底。

## 非目标

- 不创建或查询 Gateway、Service、ReferenceGrant 等关联资源，不判定控制器能否挂载、授权或转发。扩展后端的实际可用性由控制器决定。
