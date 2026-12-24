{{- /*
  渲染 GCP GKE NegativeCachingPolicy 字段片段。

  行为 (按字段顺序):
    - code (integer, 可选): 负缓存 HTTP 状态码，缺失或空白省略。
    - ttl (integer, 可选): 负缓存 TTL，缺失或空白省略。

  边界: 只输出当前层字段；整数字段为小数、布尔值、集合或其他非法类型时中断；未定义键忽略。

  入参: NegativeCachingPolicy 原生对象 map，可包含 code 与 ttl。

  返回值: NegativeCachingPolicy 的 YAML 字段片段。

  示例:
    {{- include "gcp.gke.definitions.cdnNegativeCachingPolicy" (dict "code" 404 "ttl" 120) }}
*/ -}}
{{- define "gcp.gke.definitions.cdnNegativeCachingPolicy" -}}
  {{- /* code (integer, 可选): 负缓存 HTTP 状态码。 */ -}}
  {{- $_codeRaw := include "base.get" (list . "code") }}
  {{- $_codeScalar := include "base.scalar" $_codeRaw | fromYaml }}
  {{- $code := "" }}
  {{- if not (or (eq $_codeScalar.kind "invalid") (and (eq $_codeScalar.kind "string") (eq (trim $_codeScalar.value) ""))) }}
    {{- $code = include "base.scalar.int" $_codeRaw | trim }}
  {{- end }}
  {{- if $code }}
    {{- include "base.field" (list "code" (int $code) "base.int") }}
  {{- end }}

  {{- /* ttl (integer, 可选): 负缓存 TTL。 */ -}}
  {{- $_ttlRaw := include "base.get" (list . "ttl") }}
  {{- $_ttlScalar := include "base.scalar" $_ttlRaw | fromYaml }}
  {{- $ttl := "" }}
  {{- if not (or (eq $_ttlScalar.kind "invalid") (and (eq $_ttlScalar.kind "string") (eq (trim $_ttlScalar.value) ""))) }}
    {{- $ttl = include "base.scalar.int" $_ttlRaw | trim }}
  {{- end }}
  {{- if $ttl }}
    {{- include "base.field" (list "ttl" (int $ttl) "base.int") }}
  {{- end }}
{{- end }}
