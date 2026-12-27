{{- /*
  渲染 Sticky 字段片段。

  行为 (按 CRD schema 字段顺序):
    - cookie (Cookie, 可选): 粘性会话 Cookie 配置。

  边界:
    - 只输出 Sticky 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.sticky] 前缀；委托 base.* 时保留其自身前缀。

  入参: Sticky map。

  返回值: Sticky 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.sticky" (dict "cookie" (dict "domain" "example")) }}
*/ -}}
{{- define "traefik.definitions.sticky" -}}
  {{- /* cookie（Cookie, 可选）: 粘性会话 Cookie 配置。 */ -}}
  {{- $_cookieRaw := include "base.get" (list . "cookie") | trim }}
  {{- if $_cookieRaw }}
    {{- $_cookieParsed := $_cookieRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_cookieParsed) "true" }}
      {{- fail "[traefik.definitions.sticky] cookie: must be object type" }}
    {{- end }}
    {{- $_cookieRendered := include "traefik.definitions.cookie" $_cookieParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_cookieRendered) "true" }}
      {{- fail "[traefik.definitions.sticky] cookie: traefik.definitions.cookie returned invalid YAML" }}
    {{- end }}
    {{- if $_cookieRendered }}
      {{- include "base.field" (list "cookie" $_cookieRendered "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
