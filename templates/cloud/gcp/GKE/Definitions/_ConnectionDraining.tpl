{{- /*
  渲染 GCP GKE ConnectionDraining 字段片段。

  行为:
    - drainingTimeoutSec (integer, 可选): 等待连接排空的时间（秒），取值 0～3600，缺失或空白省略。

  边界: 只输出当前层字段；drainingTimeoutSec 越界、小数或其他非法类型时中断；未定义键忽略。

  入参: ConnectionDraining 原生对象 map，可包含 drainingTimeoutSec。

  返回值: ConnectionDraining 的 YAML 字段片段。

  示例:
    {{- include "gcp.gke.definitions.connectionDraining" (dict "drainingTimeoutSec" 60) }}
*/ -}}
{{- define "gcp.gke.definitions.connectionDraining" -}}
  {{- /* drainingTimeoutSec (integer, 可选): 等待连接排空的时间（秒）。 */ -}}
  {{- $_drainingTimeoutSecRaw := include "base.get" (list . "drainingTimeoutSec") }}
  {{- $_drainingTimeoutSecScalar := include "base.scalar" $_drainingTimeoutSecRaw | fromYaml }}
  {{- $drainingTimeoutSec := "" }}
  {{- if not (or (eq $_drainingTimeoutSecScalar.kind "invalid") (and (eq $_drainingTimeoutSecScalar.kind "string") (eq (trim $_drainingTimeoutSecScalar.value) ""))) }}
    {{- $drainingTimeoutSec = include "base.scalar.int" $_drainingTimeoutSecRaw | trim }}
  {{- end }}
  {{- if $drainingTimeoutSec }}
    {{- $_drainingTimeoutSecValue := int $drainingTimeoutSec }}
    {{- $_ := include "base.int.range" (list $_drainingTimeoutSecValue 0 3600) }}
    {{- include "base.field" (list "drainingTimeoutSec" $_drainingTimeoutSecValue "base.int") }}
  {{- end }}
{{- end }}
