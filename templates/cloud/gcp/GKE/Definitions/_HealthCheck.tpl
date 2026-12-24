{{- /*
  渲染 GCP GKE HealthCheck 字段片段。

  行为 (按字段顺序):
    - checkIntervalSec (integer, 可选): 两次探测之间的间隔秒数。
    - healthyThreshold (integer, 可选): 判定为健康的连续成功探测次数。
    - port (integer, 可选): 负载均衡器健康检查端口号 1～65535。
    - requestPath (string, 可选): 探测请求路径。
    - timeoutSec (integer, 可选): 探测超时秒数，不得大于生效的 checkIntervalSec（checkIntervalSec 缺失时为 5）。
    - type (string, 必填): 探测协议枚举 HTTP、HTTP2、HTTPS。
    - unhealthyThreshold (integer, 可选): 判定为不健康的连续失败探测次数。

  边界: 只输出当前层字段；type 缺失或枚举非法、端口越界、timeoutSec 超限、字段类型非法时中断；可选字段缺失、null、空字符串或空白省略；未定义键忽略。

  入参: HealthCheck 原生对象 map。

  返回值: HealthCheck 的 YAML 字段片段。

  示例:
    {{- include "gcp.gke.definitions.healthCheck" (dict "type" "HTTP" "port" 80) }}
*/ -}}
{{- define "gcp.gke.definitions.healthCheck" -}}
  {{- /* checkIntervalSec (integer, 可选): 两次探测之间的间隔秒数。 */ -}}
  {{- $_checkIntervalSecRaw := include "base.get" (list . "checkIntervalSec") }}
  {{- $_checkIntervalSecScalar := include "base.scalar" $_checkIntervalSecRaw | fromYaml }}
  {{- $checkIntervalSec := "" }}
  {{- if not (or (eq $_checkIntervalSecScalar.kind "invalid") (and (eq $_checkIntervalSecScalar.kind "string") (eq (trim $_checkIntervalSecScalar.value) ""))) }}
    {{- $checkIntervalSec = include "base.scalar.int" $_checkIntervalSecRaw | trim }}
  {{- end }}
  {{- $effectiveCheckIntervalSec := 5 }}
  {{- if $checkIntervalSec }}
    {{- $effectiveCheckIntervalSec = int $checkIntervalSec }}
    {{- include "base.field" (list "checkIntervalSec" $effectiveCheckIntervalSec "base.int") }}
  {{- end }}

  {{- /* healthyThreshold (integer, 可选): 判定为健康的连续成功探测次数。 */ -}}
  {{- $_healthyThresholdRaw := include "base.get" (list . "healthyThreshold") }}
  {{- $_healthyThresholdScalar := include "base.scalar" $_healthyThresholdRaw | fromYaml }}
  {{- $healthyThreshold := "" }}
  {{- if not (or (eq $_healthyThresholdScalar.kind "invalid") (and (eq $_healthyThresholdScalar.kind "string") (eq (trim $_healthyThresholdScalar.value) ""))) }}
    {{- $healthyThreshold = include "base.scalar.int" $_healthyThresholdRaw | trim }}
  {{- end }}
  {{- if $healthyThreshold }}
    {{- include "base.field" (list "healthyThreshold" (int $healthyThreshold) "base.int") }}
  {{- end }}

  {{- /* port (integer, 可选): 负载均衡器健康检查端口号。 */ -}}
  {{- $_portRaw := include "base.get" (list . "port") }}
  {{- $_portScalar := include "base.scalar" $_portRaw | fromYaml }}
  {{- $port := "" }}
  {{- if not (or (eq $_portScalar.kind "invalid") (and (eq $_portScalar.kind "string") (eq (trim $_portScalar.value) ""))) }}
    {{- $port = include "base.scalar.int" $_portRaw | trim }}
  {{- end }}
  {{- if $port }}
    {{- $port = include "base.port" (int $port) }}
    {{- include "base.field" (list "port" $port "base.int") }}
  {{- end }}

  {{- /* requestPath (string, 可选): 探测请求路径。 */ -}}
  {{- $requestPath := include "base.string.normalize" (include "base.get" (list . "requestPath")) | trim }}
  {{- if $requestPath }}
    {{- include "base.field" (list "requestPath" $requestPath "base.rawString") }}
  {{- end }}

  {{- /* timeoutSec (integer, 可选): 探测超时秒数。 */ -}}
  {{- $_timeoutSecRaw := include "base.get" (list . "timeoutSec") }}
  {{- $_timeoutSecScalar := include "base.scalar" $_timeoutSecRaw | fromYaml }}
  {{- $timeoutSec := "" }}
  {{- if not (or (eq $_timeoutSecScalar.kind "invalid") (and (eq $_timeoutSecScalar.kind "string") (eq (trim $_timeoutSecScalar.value) ""))) }}
    {{- $timeoutSec = include "base.scalar.int" $_timeoutSecRaw | trim }}
  {{- end }}
  {{- if $timeoutSec }}
    {{- $_timeoutSecValue := int $timeoutSec }}
    {{- if gt $_timeoutSecValue $effectiveCheckIntervalSec }}
      {{- fail "[gcp.gke.definitions.healthCheck] timeoutSec: must be less than or equal to checkIntervalSec" }}
    {{- end }}
    {{- include "base.field" (list "timeoutSec" $_timeoutSecValue "base.int") }}
  {{- end }}

  {{- /* type (string, 必填): 探测协议枚举。 */ -}}
  {{- $type := include "base.string.normalize" (include "base.get" (list . "type" (dict "required" true))) | trim }}
  {{- if not $type }}
    {{- fail "[gcp.gke.definitions.healthCheck] type: required enum field must not be empty" }}
  {{- end }}
  {{- $types := list "HTTP" "HTTP2" "HTTPS" }}
  {{- $type = include "base.string.enum" (list $type $types) }}
  {{- include "base.field" (list "type" $type "base.string" $types) }}

  {{- /* unhealthyThreshold (integer, 可选): 判定为不健康的连续失败探测次数。 */ -}}
  {{- $_unhealthyThresholdRaw := include "base.get" (list . "unhealthyThreshold") }}
  {{- $_unhealthyThresholdScalar := include "base.scalar" $_unhealthyThresholdRaw | fromYaml }}
  {{- $unhealthyThreshold := "" }}
  {{- if not (or (eq $_unhealthyThresholdScalar.kind "invalid") (and (eq $_unhealthyThresholdScalar.kind "string") (eq (trim $_unhealthyThresholdScalar.value) ""))) }}
    {{- $unhealthyThreshold = include "base.scalar.int" $_unhealthyThresholdRaw | trim }}
  {{- end }}
  {{- if $unhealthyThreshold }}
    {{- include "base.field" (list "unhealthyThreshold" (int $unhealthyThreshold) "base.int") }}
  {{- end }}
{{- end }}
