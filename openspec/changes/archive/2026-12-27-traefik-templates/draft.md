---
change-id: traefik-templates
updated_at: "2026-12-27T11:41:26Z"
---

# Traefik CRD 资源模板

## 目标

- 根据 `tmp-draft.md` 中的分组、模板名与共享结构，为 Traefik v3.8 的 10 个 CRD 创建 Helm 命名模板。
- 按各 CRD 的原生结构输出资源清单（`apiVersion: traefik.io/v1alpha1`、`kind`、`metadata`、`spec`），输入结构同样遵循原生字段结构。

## 需求

- 覆盖 10 个 CRD：IngressRoute、IngressRouteTCP、IngressRouteUDP、Middleware、MiddlewareTCP、ServersTransport、ServersTransportTCP、TLSOption、TLSStore、TraefikService。
- 分组目录采用 Traefik 官方文档分组：`HTTP`、`TCP`、`TLS`、`UDP`，放在 `templates/extensions/traefik/` 下，跨资源复用结构放 `Definitions/`。
- 模板名含分组段 `traefik.<分组>.<lowerCamel>`；每个资源同时提供资源模板与 `<资源模板名>Spec` 模板，文件分别为 `_<Kind>.tpl` 与 `_<Kind>Spec.tpl`。
- 职责划分：资源模板只输出 `apiVersion`、`kind`、`metadata`、`spec`；Spec 模板负责取值、回收字段结果、最终渲染与互斥处理；字段的实际处理与渲染由独立模板完成。
- 互斥分支：Middleware 27 个分支、MiddlewareTCP 3 个分支、TraefikService 4 个分支及族内嵌套的独占结构，合计 40 个互斥分支各用独立模板，统一放 `Definitions/`，模板名 `traefik.definitions.<能力>`。
- 互斥分支语义：Middleware、MiddlewareTCP、TraefikService 的 spec 级互斥组必须且只能设置 1 个分支；0 个或同时出现多个时中断渲染。
- 共享结构按 CRD 描述首句给出的类型名判定：同名合并、异名不合并。合并为共享模板的有 MiddlewareRef（12 处）、Cookie（11 处）、Sticky（11 处）、Healthcheck（10 处）、PassiveHealthCheck（10 处）、ResponseForwarding（10 处）、Service（7 处）、IPStrategy（4 处）、Domain（3 处）、Options（2 处）、Store（2 处）、ProxyProtocol（2 处）、SourceCriterion（2 处）、SAN（2 处）、RootCA（2 处）、Spiffe（2 处），共 16 个，放 `Definitions/`。
- 异名结构即使字段完全一致也不合并：BasicAuth 与 DigestAuth、Certificate 与 DefaultCertificate、IngressRouteRef 与 MiddlewareRef 与 ObjectReference 与 Options 与 Store、Fallback 与 Service。
- 渲染前校验：必填、枚举值、int 范围，以及带 `pattern` / `minimum` / `maximum` 的字段（`pattern` 23 处、`minimum`/`maximum` 32 处）在渲染前完成归一化处理。
- 渲染前处理 4 条 CEL 校验（5 条规则，位于 IngressRoute.routes[].respondingTimeouts、Middleware.addPrefix.prefix、ServersTransport.rootCAs[]、ServersTransportTCP.tls.rootCAs[]）与 `maxItems`（IngressRoute.routes 限 100000）。
- `base.*` 数值处理保持除 `float64` 外的 int64 精度；`priority` 在完整资源渲染链路中按原值输出。
- `base.int.range` 三值形式支持以 `nil` 省略最小值或最大值，只校验另一侧边界，供仅有单侧范围的字段复用。
- 属于某个模板内部的公共能力放在对应模板所在文件，不单建文件。
- 不提供抽象字符串简写，所有字段输入与 CRD 原生结构一致（原生标量、数组、map）。
- 非 Middleware 族的独占嵌套结构（Route、Observability、RespondingTimeouts、TLS、RouteTCP、ObjectReference、ServiceTCP、TLS、RouteUDP、ServiceUDP、ForwardingTimeouts、TLS、ClientAuth、Certificate、DefaultCertificate、DefaultGeneratedCert、IngressRouteRef 共 17 个）与 4 个无类型名对象（encodedCharacters、ipWhiteList、redis、info）同样在 `Definitions/` 下建独立模板，与 `api-resources/Definitions` 的模式对齐；无类型名对象按字段名 lowerCamel 命名。
- 模板名冲突消歧：同名但形态不同的结构按归属路径前缀命名，避免 `TLS`、`IPAllowList`、`ipWhiteList` 的模板名冲突；具体为 ingressRouteTLS、ingressRouteTCPTLS、forwardAuthTLS、redisTLS、serversTransportTCPTLS、middlewareIPAllowList、middlewareTCPIPAllowList、middlewareIPWhiteList、middlewareTCPIPWhiteList。

## 期望输入格式

- 输入为 values map，字段名与 CRD 字段一致；`metadata` 字段与 `spec` 字段如何组织由后续设计确定。
- 渲染前完成归一化：缺失必填、非法枚举、int 越界、重点字段格式非法均在渲染前中断，不得先输出再校验。

## 约束

- 模板归属 `templates/extensions/traefik/`，模板名与文件路径以 `tmp-draft.md` 为准，共享与分支模板按上述描述名规则划分。
- 不输出 `status` 字段。
- 允许修改 `base.*` 模板以补齐本次所需核心能力。

## 非目标

- 不改动 `templates/api-resources/`、`templates/cloud/`、`templates/extensions/` 下其他项目模板。
- 不创建用户文档与稳定样例。
- 不提供跨资源组合的父 Chart 入口或 Helm Hooks。

## 验收

- 10 个资源模板与对应 Spec 模板、共享结构模板、40 个互斥分支模板存在，命名与上述规则一致。
- 必填缺失、枚举非法、int 越界、重点字段格式非法均在渲染前失败，并给出 `[模板名] 字段路径: 原因` 形式的消息。
- 合法输入渲染出的 YAML 与 CRD schema 字段结构一致，不含 `status`。
- `priority` 在 int64 范围内保持完整精度输出，`9223372036854775000` 不被改写为失真值。

## 开放问题

无。
