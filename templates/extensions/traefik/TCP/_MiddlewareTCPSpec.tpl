{{- /*
  渲染 MiddlewareTCPSpec 字段片段。

  行为 (按 CRD schema 字段顺序):
    - inFlightConn (InFlightConn, 可选): inFlightConn 中间件配置。
    - ipAllowList (IPAllowList, 可选): ipAllowList 中间件配置；按客户端 IP 限制允许的请求。
    - ipWhiteList (IPWhiteList, 可选): 已弃用：请改用 ipAllowList。

  边界:
    - 只输出 MiddlewareTCP 的 Spec 字段片段，不输出 apiVersion、kind、metadata 与 status；未知字段忽略。
    - 互斥分支必须恰好设置一个：inFlightConn、ipAllowList、ipWhiteList。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.tcp.middlewareTCPSpec] 前缀；委托 base.* 或 traefik.definitions.* 时保留其自身前缀。

  入参: MiddlewareTCPSpec 的字段上下文 map（不包含 spec 外层键）。

  返回值: MiddlewareTCPSpec 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.tcp.middlewareTCPSpec" (dict "inFlightConn" (dict "amount" 0)) }}
*/ -}}
{{- define "traefik.tcp.middlewareTCPSpec" -}}
  {{- $present := 0 }}
  {{- $_inFlightConnRaw := include "base.get" (list . "inFlightConn") | trim }}
  {{- if $_inFlightConnRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_ipAllowListRaw := include "base.get" (list . "ipAllowList") | trim }}
  {{- if $_ipAllowListRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_ipWhiteListRaw := include "base.get" (list . "ipWhiteList") | trim }}
  {{- if $_ipWhiteListRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- if ne (int $present) 1 }}
    {{- fail (printf "[traefik.tcp.middlewareTCPSpec] spec: exactly one of the branches must be set, got '%d'" $present) }}
  {{- end }}

  {{- /* inFlightConn（InFlightConn, 可选）: inFlightConn 中间件配置。 */ -}}
  {{- if $_inFlightConnRaw }}
    {{- $_inFlightConnParsed := $_inFlightConnRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_inFlightConnParsed) "true" }}
      {{- fail "[traefik.tcp.middlewareTCPSpec] inFlightConn: must be object type" }}
    {{- end }}
    {{- $_inFlightConnRendered := include "traefik.definitions.inFlightConn" $_inFlightConnParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_inFlightConnRendered) "true" }}
      {{- fail "[traefik.tcp.middlewareTCPSpec] inFlightConn: traefik.definitions.inFlightConn returned invalid YAML" }}
    {{- end }}
    {{- if $_inFlightConnRendered }}
      {{- include "base.field" (list "inFlightConn" $_inFlightConnRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* ipAllowList（IPAllowList, 可选）: IPAllowList 中间件配置；按客户端 IP 接受或拒绝连接。 */ -}}
  {{- if $_ipAllowListRaw }}
    {{- $_ipAllowListParsed := $_ipAllowListRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_ipAllowListParsed) "true" }}
      {{- fail "[traefik.tcp.middlewareTCPSpec] ipAllowList: must be object type" }}
    {{- end }}
    {{- $_ipAllowListRendered := include "traefik.definitions.middlewareTCPIPAllowList" $_ipAllowListParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_ipAllowListRendered) "true" }}
      {{- fail "[traefik.tcp.middlewareTCPSpec] ipAllowList: traefik.definitions.middlewareTCPIPAllowList returned invalid YAML" }}
    {{- end }}
    {{- if $_ipAllowListRendered }}
      {{- include "base.field" (list "ipAllowList" $_ipAllowListRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* ipWhiteList（IPWhiteList, 可选）: IPWhiteList 中间件配置；按客户端 IP 接受或拒绝连接。已弃用：请改用 ipAllowList。 */ -}}
  {{- if $_ipWhiteListRaw }}
    {{- $_ipWhiteListParsed := $_ipWhiteListRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_ipWhiteListParsed) "true" }}
      {{- fail "[traefik.tcp.middlewareTCPSpec] ipWhiteList: must be object type" }}
    {{- end }}
    {{- $_ipWhiteListRendered := include "traefik.definitions.middlewareTCPIPWhiteList" $_ipWhiteListParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_ipWhiteListRendered) "true" }}
      {{- fail "[traefik.tcp.middlewareTCPSpec] ipWhiteList: traefik.definitions.middlewareTCPIPWhiteList returned invalid YAML" }}
    {{- end }}
    {{- if $_ipWhiteListRendered }}
      {{- include "base.field" (list "ipWhiteList" $_ipWhiteListRendered "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
