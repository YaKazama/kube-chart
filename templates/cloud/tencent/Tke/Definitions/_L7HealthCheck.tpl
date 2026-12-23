{{- /*
  渲染腾讯云 TKE L7HealthCheck 字段片段。

  行为 (按 API 字段顺序):
    - enable (boolean, 必填): 显式 true/false 输出；缺失、null 或空白时中断。
    - intervalTime (integer, 可选): 健康检查间隔（秒）；同时提供 timeout 时须大于 timeout，否则中断。
    - timeout (integer, 可选): 健康检查超时（秒）；同时提供 intervalTime 时须小于 intervalTime，否则中断。
    - healthNum (integer, 可选): 健康阈值。
    - unHealthNum (integer, 可选): 不健康阈值。
    - httpCheckPath (string, 可选): 非空时输出；缺失、null 或空白时省略。
    - httpCheckDomain (string, 可选): 非空时输出；缺失、null 或空白时省略。
    - httpCheckMethod (string, 可选): 枚举 HEAD 或 GET，大小写不敏感归一化为官方拼写。
    - httpCode (integer, 可选): 健康返回码位掩码，取值 1～31，越界中断。
    - sourceIpType (integer, 可选): 健康检查源 IP 类型，取值 0 或 1，越界中断。
    - checkType (string, 可选): 枚举 HTTP、HTTPS、TCP、GRPC，大小写不敏感归一化为官方拼写。
    - checkPort (integer, 可选): 自定义健康检查端口。

  边界:
    - 只输出当前层字段，不包含 healthCheck 父键、apiVersion 或 kind。
    - 仅接受原生格式的 L7HealthCheck 对象 map；整数字段拒绝小数与非法类型；枚举非法时中断。
    - 除上述字段及其同级别名以外的入参字段静默忽略。

  入参: L7HealthCheck 对象 map，可包含上述字段。

  返回值: 可嵌入 DomainRule.healthCheck 的 YAML 字段片段；非法输入中断渲染。

  示例:
    {{- include "tencent.tke.definitions.l7HealthCheck" (dict "enable" true "intervalTime" 10 "timeout" 5 "httpCheckMethod" "HEAD" "httpCode" 31 "sourceIpType" 0 "checkType" "HTTPS") }}
*/ -}}
{{- define "tencent.tke.definitions.l7HealthCheck" -}}
  {{- /* enable（boolean，必填）: 是否开启健康检查；缺失、null 或空白时中断。 */ -}}
  {{- $enable := include "base.scalar.bool" (include "base.get" (list . "enable" (dict "required" true)) | trim) }}
  {{- if not $enable }}
    {{- fail "[tencent.tke.definitions.l7HealthCheck] enable: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "enable" $enable "base.bool") }}

  {{- /* intervalTime（integer，可选）: 健康检查间隔（秒）。 */ -}}
  {{- $intervalTime := include "base.scalar.int" (include "base.get" (list . "intervalTime" (dict "allowEmpty" false))) }}
  {{- if ne $intervalTime "" }}
    {{- include "base.field" (list "intervalTime" $intervalTime "base.int") }}
  {{- end }}

  {{- /* timeout（integer，可选）: 健康检查超时（秒），同时提供时须小于 intervalTime。 */ -}}
  {{- $timeout := include "base.scalar.int" (include "base.get" (list . "timeout" (dict "allowEmpty" false))) }}
  {{- if ne $timeout "" }}
    {{- include "base.field" (list "timeout" $timeout "base.int") }}
  {{- end }}
  {{- if and (ne $intervalTime "") (ne $timeout "") (le (int $intervalTime) (int $timeout)) }}
    {{- fail "[tencent.tke.definitions.l7HealthCheck] intervalTime: must be greater than timeout" }}
  {{- end }}

  {{- /* healthNum（integer，可选）: 健康阈值（次）。 */ -}}
  {{- $healthNum := include "base.scalar.int" (include "base.get" (list . "healthNum" (dict "allowEmpty" false))) }}
  {{- if ne $healthNum "" }}
    {{- include "base.field" (list "healthNum" $healthNum "base.int") }}
  {{- end }}

  {{- /* unHealthNum（integer，可选）: 不健康阈值（次）。 */ -}}
  {{- $unHealthNum := include "base.scalar.int" (include "base.get" (list . "unHealthNum" (dict "allowEmpty" false))) }}
  {{- if ne $unHealthNum "" }}
    {{- include "base.field" (list "unHealthNum" $unHealthNum "base.int") }}
  {{- end }}

  {{- /* httpCheckPath（string，可选）: 健康检查路径，非空时输出。 */ -}}
  {{- $httpCheckPath := include "base.string.normalize" (include "base.get" (list . "httpCheckPath")) | trim }}
  {{- if $httpCheckPath }}
    {{- include "base.field" (list "httpCheckPath" $httpCheckPath "quote") }}
  {{- end }}

  {{- /* httpCheckDomain（string，可选）: 健康检查域名，非空时输出。 */ -}}
  {{- $httpCheckDomain := include "base.string.normalize" (include "base.get" (list . "httpCheckDomain")) | trim }}
  {{- if $httpCheckDomain }}
    {{- include "base.field" (list "httpCheckDomain" $httpCheckDomain "quote") }}
  {{- end }}

  {{- /* httpCheckMethod（string，可选）: 健康检查方法，枚举 HEAD 或 GET。 */ -}}
  {{- $httpCheckMethodAllows := list "HEAD" "GET" }}
  {{- $httpCheckMethod := include "base.string.normalize" (include "base.get" (list . "httpCheckMethod")) | trim }}
  {{- if $httpCheckMethod }}
    {{- $httpCheckMethod = include "base.string.enum" (list $httpCheckMethod $httpCheckMethodAllows) }}
    {{- include "base.field" (list "httpCheckMethod" $httpCheckMethod "quote" $httpCheckMethodAllows) }}
  {{- end }}

  {{- /* httpCode（integer，可选）: 健康返回码位掩码，1～31。 */ -}}
  {{- $httpCode := include "base.scalar.int" (include "base.get" (list . "httpCode" (dict "allowEmpty" false))) }}
  {{- if ne $httpCode "" }}
    {{- include "base.field" (list "httpCode" (int (include "base.int.range" (list (int $httpCode) 1 31))) "base.int") }}
  {{- end }}

  {{- /* sourceIpType（integer，可选）: 健康检查源 IP 类型，取值 0 或 1。 */ -}}
  {{- $sourceIpType := include "base.scalar.int" (include "base.get" (list . "sourceIpType" (dict "allowEmpty" false))) }}
  {{- if ne $sourceIpType "" }}
    {{- include "base.field" (list "sourceIpType" (int (include "base.int.range" (list (int $sourceIpType) 0 1))) "base.int") }}
  {{- end }}

  {{- /* checkType（string，可选）: 健康检查协议，枚举 HTTP、HTTPS、TCP、GRPC。 */ -}}
  {{- $checkTypeAllows := list "HTTP" "HTTPS" "TCP" "GRPC" }}
  {{- $checkType := include "base.string.normalize" (include "base.get" (list . "checkType")) | trim }}
  {{- if $checkType }}
    {{- $checkType = include "base.string.enum" (list $checkType $checkTypeAllows) }}
    {{- include "base.field" (list "checkType" $checkType "quote" $checkTypeAllows) }}
  {{- end }}

  {{- /* checkPort（integer，可选）: 自定义健康检查端口。 */ -}}
  {{- $checkPort := include "base.scalar.int" (include "base.get" (list . "checkPort" (dict "allowEmpty" false))) }}
  {{- if ne $checkPort "" }}
    {{- include "base.field" (list "checkPort" $checkPort "base.int") }}
  {{- end }}
{{- end }}
