{{- /*
  渲染 Tap 字段片段。

  行为 (按 CRD schema 字段顺序):
    - request (Request, 可选): 请求记录的发送位置与方式；省略时不记录请求。
    - response (Response, 可选): 响应记录的发送位置与方式；省略时不记录响应。

  边界:
    - 只输出 Tap 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.tap] 前缀；委托 base.* 时保留其自身前缀。

  入参: Tap map。

  返回值: Tap 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.tap" (dict "request" (dict "maxRecordBodySize" 0)) }}
*/ -}}
{{- define "traefik.definitions.tap" -}}
  {{- /* request（Request, 可选）: 请求记录的发送位置与方式；省略时不记录请求。 */ -}}
  {{- $_requestRaw := include "base.get" (list . "request") | trim }}
  {{- if $_requestRaw }}
    {{- $_requestParsed := $_requestRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_requestParsed) "true" }}
      {{- fail "[traefik.definitions.tap] request: must be object type" }}
    {{- end }}
    {{- $_requestRendered := include "traefik.definitions.request" $_requestParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_requestRendered) "true" }}
      {{- fail "[traefik.definitions.tap] request: traefik.definitions.request returned invalid YAML" }}
    {{- end }}
    {{- if $_requestRendered }}
      {{- include "base.field" (list "request" $_requestRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* response（Response, 可选）: 响应记录的发送位置与方式；省略时不记录响应。 */ -}}
  {{- $_responseRaw := include "base.get" (list . "response") | trim }}
  {{- if $_responseRaw }}
    {{- $_responseParsed := $_responseRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_responseParsed) "true" }}
      {{- fail "[traefik.definitions.tap] response: must be object type" }}
    {{- end }}
    {{- $_responseRendered := include "traefik.definitions.response" $_responseParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_responseRendered) "true" }}
      {{- fail "[traefik.definitions.tap] response: traefik.definitions.response returned invalid YAML" }}
    {{- end }}
    {{- if $_responseRendered }}
      {{- include "base.field" (list "response" $_responseRendered "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
