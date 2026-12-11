---
change-id: networking-ingress
updated_at: "2026-12-10T17:07:59Z"
---

# networking.ingress 顶层模板

## 目标

- 新增顶层 `networking.ingress` 模板，把原生 Ingress 结构与抽象声明式格式归一化后渲染为 Ingress 资源。
- 模板遵循官方文档字段顺序渲染，且不渲染 `status`。

## 需求

- 本 change 是顶层模板，`metadata` 与 `spec` 向下透传上下文 `.`。
- `metadata` 复用 `definitions.objectMeta`；`metadata.name` 不能为空。
- `spec` 复用 `networking.ingressSpec`；`spec` 为空时中断报错。
- `defaultBackend` 与 `rules` 至少要有一个，不能同时为空；提供 `rules` 时至少要有 1 条规则：原生数组至少 1 个元素，对象形态至少 1 个 host 键。
- 渲染顺序：`defaultBackend`、`ingressClassName`、`rules`、`tls`。
- `defaultBackend` 复用 `definitions.ingressBackend`；`resource` 与 `service` 互斥必填；两者同时出现时中断报错，不按官方字段顺序静默取其一；均为空时中断报错。
- `resource` 复用 `definitions.typedLocalObjectReference`；`kind`、`name` 必填，为空或非法时中断报错；`apiGroup` 可选。
- `service` 复用 `definitions.ingressServiceBackend`；`name`、`port` 必填，为空或非法时中断报错。`name` 复用 RFC1035 标签规则；`port` 必须为非空对象。
- `port` 复用 `definitions.serviceBackendPort`；`name` 与 `number` 互斥必填。`name` 复用 IANA_SVC_NAME 规则（≤15 字符、小写字母数字与连字符、至少一个字母）；`number` 取值为 1-65535 的端口号。
- `rules` 复用 `definitions.ingressRule`；`host`、`http` 必填，为空或非法时中断报错。
- `http` 复用 `definitions.httpIngressRuleValue`；模板只有 `paths` 一个字段，必填且列表至少 1 个元素，为空或非法时中断报错。
- `paths` 复用 `definitions.httpIngressPath`；`pathType`、`backend` 必填，`backend` 为空或非法时中断报错。
- `tls` 复用 `definitions.ingressTLS`；`tls` 允许为空，为空时不渲染；`hosts`、`secretName` 必填，`hosts` 至少 1 个元素且只能是域名，不能是 IP 地址；为空或非法时中断报错。
- host 与 `tls.hosts` 值在原生与抽象两种格式中都输出为带引号的 YAML 字符串标量；含 `*` 时不得出现以 `*` 起始的裸 plain scalar。
- 所有被引用模板不存在时一并创建。
- 解析原则：父模板负责归一化为 map 后向下传递。
- array 类型字段在实际渲染前完成去重、去空，使用 Helm 函数处理，不额外规定去重判据。
- 正则校验与枚举值以官方文档说明为准；不能复用时允许新增正则。
- 类型非法时中断报错。

### 格式判别

- `defaultBackend`：string 走抽象解析，map 走原生渲染，其他类型中断报错；多数据源出现异构类型时沿用 `base.get` 的数据源优先级取首个命中值，静默忽略其余类型，不新增类型冲突检测。
- `rules`：list 走原生渲染，map 走抽象解析，其他类型中断报错。
- 原生 `rules` 数组至少 1 个元素，且每个元素必须为非空对象。
- 对象形态 `rules` 至少 1 个 host 键；每个 host 值必须为数组且元素全部为 string，空数组由 `paths` 必填非空规则中断；输出顺序按 host 键字典序。
- `tls`：逐元素判别，string 走抽象解析，map 走原生渲染，其他类型中断报错；元素按输入顺序渲染。
- `defaultBackend` 与 `rules` 同时存在时两者并列渲染。

### 抽象解析

- 分隔符为逗号或空白，两者等价；连续分隔符折叠，空段丢弃。
- `resource`、`service` 为固定判别关键字，不参与取值；关键字与 `pathType` 枚举均大小写不敏感。
- 简写出现超出格式的额外段时中断报错。
- `defaultBackend` 抽象串固定为 `resource <name> <kind> [apiGroup]` 或 `service <name> <name|number>`；出现前导 `<path>` / `[pathType]` 时中断报错（正则与 `rules` 条目共用，但这两段对 `defaultBackend` 必须为空）。
- `rules` 抽象条目 `[pathType]` 使用 `(Exact|Prefix|ImplementationSpecific)` 忽略大小写匹配，渲染时归一化为官方枚举大小写；省略时取 `Prefix`。
- 原生 `rules[].http.paths[].pathType` 同样忽略大小写匹配，渲染时归一化为官方枚举大小写；非官方拼写中断报错。
- `<path>` 在抽象格式中必填；两种格式提供时都必须以 `/` 开头，否则中断报错。原生 `path` 可省略。
- `tls` 抽象元素第 1 段为 `secretName`，其余为 `hosts`。

### 字段校验

- `ingressClassName` 未提供或为 `null` 时不渲染；显式空字符串或仅空白时中断报错；非字符串类型中断报错。
- `defaultBackend` 同时提供 `resource` 与 `service` 时中断报错。
- host（`rules` 的键与 `tls.hosts` 元素）只允许 `*` 作为最左标签的 wildcard DNS-1123 子域名；IP 地址中断报错。
- `secretName` 按 DNS-1123 子域名校验，不合法中断报错。
- `rules` 的 host 顺序接受字典序。

## 期望输入格式

原生 map：

```yaml
defaultBackend:
  resource:
    apiGroup: string
    kind: string
    name: string
  service:
    name: string
    port:
      name: string
      number: integer
ingressClassName: string
rules:
  - host: string
    http:
      paths:
        - backend:
            resource:
              apiGroup: string
              kind: string
              name: string
            service:
              name: string
              port:
                name: string
                number: integer
          path: string
          pathType: string
tls:
  - hosts:
      - string
    secretName: string
```

抽象格式：

```text
defaultBackend: string
ingressClassName: string
rules:
  <host>:
    - <path> [pathType] resource <name> <kind> [apiGroup]
    - <path> [pathType] service <name> <name|number>
tls:
  - <secretName> [host, ...]
```

- `defaultBackend` 为 `resource <name> <kind> [apiGroup]` 或 `service <name> <name|number>`。
- `<name|number>` 指 `ServiceBackendPort` 的 `name` 与 `number`，二者互斥，用是否为纯数字区分。
- `tls` 为 string array，元素第 1 段为 `secretName`，其余为 `hosts`；`hosts` 至少有 1 个有效值。
- `rules` 的键 `<host>` 对应 `IngressRule.host`；键含 `*` 时显式加引号。

## 非目标

- 不渲染 `status`。
- 不新增 `Ingress` 之外的 Kubernetes 资源模板。
- 不修改 `base.get` 的数据源优先级与类型冲突语义。
- `base.env` 只新增 `K8S.INGRESS_BACKEND`，不修改既有常量键与值。
- `[AI 推断]` 不涉及 values、Schema 与用户文档。

## 验收

- 原生 map 与抽象格式输入均能渲染出合法 Ingress，字段顺序与官方文档一致。
- 必填缺失、互斥冲突、非法类型和非法取值均中断渲染并报错。
- 空 `tls` 不渲染；host 与 `tls.hosts` 值带引号输出。
- array 字段在渲染前完成去重、去空。
- 抽象串的逗号与空白分隔符等价，`pathType` 大小写不敏感且归一化为官方枚举。
- `defaultBackend` 抽象串出现前导 `<path>` / `[pathType]` 时中断报错。
- `defaultBackend` 同时提供 `resource` 与 `service` 时中断报错。
- 非法 host、IP 形式 host、非法 `secretName`、不以 `/` 开头的 `path` 均中断报错。
- 简写关键字大小写不敏感；简写出现额外段时中断报错。

## 开放问题

- 无。
