{{- /*
  渲染 GCP GKE SessionAffinity 字段片段。

  行为 (按字段顺序):
    - affinityCookieTtlSec (integer, 可选): Cookie 保持活动的时间（秒），缺失或空白省略。
    - affinityType (string, 必填): 亲和类型枚举 CLIENT_IP、GENERATED_COOKIE，大小写不敏感归一化为官方拼写。

  边界: 只输出当前层字段；affinityType 缺失或枚举非法、affinityCookieTtlSec 类型非法时中断；未定义键忽略。

  入参: SessionAffinity 原生对象 map，包含 affinityType 与可选 affinityCookieTtlSec。

  返回值: SessionAffinity 的 YAML 字段片段。

  示例:
    {{- include "gcp.gke.definitions.sessionAffinity" (dict "affinityType" "GENERATED_COOKIE" "affinityCookieTtlSec" 50) }}
*/ -}}
{{- define "gcp.gke.definitions.sessionAffinity" -}}
  {{- /* affinityCookieTtlSec (integer, 可选): Cookie 保持活动的时间（秒）。 */ -}}
  {{- $_affinityCookieTtlSecRaw := include "base.get" (list . "affinityCookieTtlSec") }}
  {{- $_affinityCookieTtlSecScalar := include "base.scalar" $_affinityCookieTtlSecRaw | fromYaml }}
  {{- $affinityCookieTtlSec := "" }}
  {{- if not (or (eq $_affinityCookieTtlSecScalar.kind "invalid") (and (eq $_affinityCookieTtlSecScalar.kind "string") (eq (trim $_affinityCookieTtlSecScalar.value) ""))) }}
    {{- $affinityCookieTtlSec = include "base.scalar.int" $_affinityCookieTtlSecRaw | trim }}
  {{- end }}
  {{- if $affinityCookieTtlSec }}
    {{- include "base.field" (list "affinityCookieTtlSec" (int $affinityCookieTtlSec) "base.int") }}
  {{- end }}

  {{- /* affinityType (string, 必填): 会话亲和性类型枚举。 */ -}}
  {{- $affinityType := include "base.string.normalize" (include "base.get" (list . "affinityType" (dict "required" true))) | trim }}
  {{- if not $affinityType }}
    {{- fail "[gcp.gke.definitions.sessionAffinity] affinityType: required enum field must not be empty" }}
  {{- end }}
  {{- $affinityTypes := list "CLIENT_IP" "GENERATED_COOKIE" }}
  {{- $affinityType = include "base.string.enum" (list $affinityType $affinityTypes) }}
  {{- include "base.field" (list "affinityType" $affinityType "base.string" $affinityTypes) }}
{{- end }}
