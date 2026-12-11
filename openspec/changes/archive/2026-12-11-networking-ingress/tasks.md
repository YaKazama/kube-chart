# networking.ingress 任务

## 实施

- [x] T1 `templates/base/_env.tpl`：在 `K8S` 下新增 `INGRESS_BACKEND` 正则键，覆盖 `[path] [pathType]` 可选前缀、互斥的 `resource`/`service` 分支、大小写不敏感关键字与尾部锚定；对应 `Decision: 字符串简写解析`。
- [x] T2 `templates/api-resources/Definitions/_IngressBackend.tpl`：实现 `definitions.ingressBackend` 的 `resource`/`service` 互斥必填、子模板空输出中断与顺序渲染；对应 `Decision: 互斥与必填的失败口径`。
- [x] T3 `templates/api-resources/Definitions/_ServiceBackendPort.tpl`：实现 `definitions.serviceBackendPort` 的 `name`/`number` 互斥必填、端口名 IANA_SVC_NAME 规则与 `base.port` 范围校验；对应 `Decision: 互斥与必填的失败口径`。
- [x] T4 `templates/api-resources/Definitions/_IngressServiceBackend.tpl`：实现 `definitions.ingressServiceBackend` 的 `name` RFC1035 校验与 `port` 非空对象委托；对应 `Decision: IngressServiceBackend 名称与 resource 委托`。
- [x] T5 `templates/api-resources/Definitions/_HTTPIngressPath.tpl`：实现 `definitions.httpIngressPath` 的 `pathType` 枚举归一化、`path` 斜杠校验与 `backend` 委托；对应 `Decision: HTTPIngressPath 的 path 与 backend`、`Decision: pathType 归一化`。
- [x] T6 `templates/api-resources/Definitions/_HTTPIngressRuleValue.tpl`：实现 `definitions.httpIngressRuleValue` 的 `paths` 必填非空、逐项委托、去重去空与渲染；对应 `Decision: 数组去重与去空`。
- [x] T7 `templates/api-resources/Definitions/_IngressRule.tpl`：实现 `definitions.ingressRule` 的 `host` 域名与通配符校验、`http` 非空对象委托；对应 `Decision: host 与 secretName 校验`。
- [x] T8 `templates/api-resources/Definitions/_IngressTLS.tpl`：实现 `definitions.ingressTLS` 的 `hosts` 元素校验、去重去空与 `secretName` DNS-1123 子域名校验；对应 `Decision: host 与 secretName 校验`。
- [x] T9 `templates/api-resources/Networking/_IngressSpec.tpl`：实现 `networking.ingressSpec` 的形态判别（含 `rules` 原始文本预判空、对象形态至少 1 条、原生数组元素必须为非空 map）、`defaultBackend`/`rules`/`tls` 简写解析辅助模板、`ingressClassName` 生效条件与字段渲染，含 host 与 `hosts` 的引号输出；对应 `Decision: 输入形态判别`、`Decision: 简写归一化的产物形状`、`Decision: 不可复用 base.slice.quote`、`Decision: IngressSpec 字段顺序与生效条件`。
- [x] T10 `templates/api-resources/Networking/_Ingress.tpl`：实现 `networking.ingress` 的固定头部、身份控制键、`metadata` 与 `spec` 委托；对应 `Decision: 顶层资源头部与上下文身份`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/`：`networking.ingress` 最小有效输入（`defaultBackend` 为 service 对象）渲染成功，头部与 metadata 符合预期。
- [x] V2 `/tmp/sd-kube-chart/`：较完整输入（`ingressClassName`、原生 `rules` 含 `resource` 与 `service` 两种 backend、原生 `tls`）字段顺序与嵌套结构正确。
- [x] V3 `/tmp/sd-kube-chart/`：简写输入（`defaultBackend` 空格与逗号分隔、对象形态 `rules` 含 `*.foo.com` 键、`tls` 简写与原生对象混排）归一化结果正确且通配符带引号。
- [x] V4 `/tmp/sd-kube-chart/`：关键失败场景按预期中断，含 `spec` 为空、`rules: []`、`paths: []`、`pathType: Regex`、`path` 不以 `/` 开头、`resource`/`service` 并存、`name`/`number` 并存、`number: 0`、`secretName` 非法、`hosts: []`、`hosts` 含 IP、`defaultBackend` 前导 path、简写多余段。
- [x] V5 `/tmp/sd-kube-chart/`：`definitions.ingressBackend`、`ingressServiceBackend`、`serviceBackendPort`、`ingressRule`、`httpIngressRuleValue`、`httpIngressPath`、`ingressTLS` 直接调用的最小有效、可选字段省略与关键失败场景。
- [x] V6 `/tmp/sd-kube-chart/`：`base.env` 的 `K8S.INGRESS_BACKEND` 真实实现加载校验，覆盖大小写不敏感关键字、连续分隔符、`defaultBackend` 前导 path 与不匹配输入。
