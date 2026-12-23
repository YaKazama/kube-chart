{{- /*
  渲染腾讯云 TKE L4HealthCheck 字段片段。

  行为 (按 API 字段顺序):
    - enable (boolean, 必填): 显式 true/false 输出；缺失、null 或空白时中断。
    - checkType (string, 可选): 枚举 TCP、HTTP、CUSTOM，大小写不敏感归一化为官方拼写。
    - checkPort (integer, 可选): 自定义健康检查端口。
    - intervalTime (integer, 可选): 健康检查间隔（秒），取值 5～300，越界中断。
    - healthNum (integer, 可选): 健康阈值（次），取值 2～10，越界中断。
    - unHealthNum (integer, 可选): 不健康阈值（次），取值 2～10，越界中断。
    - timeout (integer, 可选): 健康检查超时（秒），取值 2～60；同时提供 intervalTime 时须小于 intervalTime，否则中断。
    - httpCode (integer, 可选): 健康返回码位掩码，取值 1～31，越界中断。
    - httpCheckPath (string, 可选): 非空时输出；缺失、null 或空白时省略。
    - httpCheckDomain (string, 可选): 提供时必须非空，空字符串或空白中断；缺失或 null 时省略。
    - httpCheckMethod (string, 可选): 枚举 HEAD 或 GET，大小写不敏感归一化为官方拼写。
    - httpVersion (string, 条件必填): 枚举 HTTP/1.0 或 HTTP/1.1；checkType 为 HTTP 时缺失中断。
    - sourceIpType (integer, 可选): 健康检查源 IP 类型，取值 0 或 1，越界中断。

  边界:
    - 只输出当前层字段，不包含 healthCheck 父键、apiVersion 或 kind。
    - 仅接受原生格式的 L4HealthCheck 对象 map；整数字段拒绝小数与非法类型；枚举非法时中断。
    - 除上述字段及其同级别名以外的入参字段静默忽略。

  入参: L4HealthCheck 对象 map，可包含上述字段。

  返回值: 可嵌入 L4Listener.healthCheck 的 YAML 字段片段；非法输入中断渲染。

  示例:
    {{- include "tencent.tke.definitions.l4HealthCheck" (dict "enable" true "checkType" "HTTP" "intervalTime" 10 "timeout" 5 "httpVersion" "HTTP/1.1") }}
*/ -}}
{{- define "tencent.tke.definitions.l4HealthCheck" -}}
  {{- /* enable（boolean，必填）: 是否开启健康检查；缺失、null 或空白时中断。 */ -}}
  {{- $enable := include "base.scalar.bool" (include "base.get" (list . "enable" (dict "required" true)) | trim) }}
  {{- if not $enable }}
    {{- fail "[tencent.tke.definitions.l4HealthCheck] enable: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "enable" $enable "base.bool") }}

  {{- /* checkType（string，可选）: 健康检查协议，枚举 TCP、HTTP、CUSTOM。 */ -}}
  {{- $checkTypeAllows := list "TCP" "HTTP" "CUSTOM" }}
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

  {{- /* intervalTime（integer，可选）: 健康检查间隔（秒），5～300 的整数。 */ -}}
  {{- $intervalTime := include "base.scalar.int" (include "base.get" (list . "intervalTime" (dict "allowEmpty" false))) }}
  {{- if ne $intervalTime "" }}
    {{- include "base.field" (list "intervalTime" (int (include "base.int.range" (list (int $intervalTime) 5 300))) "base.int") }}
  {{- end }}

  {{- /* healthNum（integer，可选）: 健康阈值（次），2～10 的整数。 */ -}}
  {{- $healthNum := include "base.scalar.int" (include "base.get" (list . "healthNum" (dict "allowEmpty" false))) }}
  {{- if ne $healthNum "" }}
    {{- include "base.field" (list "healthNum" (int (include "base.int.range" (list (int $healthNum) 2 10))) "base.int") }}
  {{- end }}

  {{- /* unHealthNum（integer，可选）: 不健康阈值（次），2～10 的整数。 */ -}}
  {{- $unHealthNum := include "base.scalar.int" (include "base.get" (list . "unHealthNum" (dict "allowEmpty" false))) }}
  {{- if ne $unHealthNum "" }}
    {{- include "base.field" (list "unHealthNum" (int (include "base.int.range" (list (int $unHealthNum) 2 10))) "base.int") }}
  {{- end }}

  {{- /* timeout（integer，可选）: 健康检查超时（秒），2～60 的整数且小于 intervalTime。 */ -}}
  {{- $timeout := include "base.scalar.int" (include "base.get" (list . "timeout" (dict "allowEmpty" false))) }}
  {{- if ne $timeout "" }}
    {{- include "base.field" (list "timeout" (int (include "base.int.range" (list (int $timeout) 2 60))) "base.int") }}
  {{- end }}
  {{- if and (ne $intervalTime "") (ne $timeout "") (ge (int $timeout) (int $intervalTime)) }}
    {{- fail "[tencent.tke.definitions.l4HealthCheck] timeout: must be less than intervalTime" }}
  {{- end }}

  {{- /* httpCode（integer，可选）: 健康返回码位掩码，1～31。 */ -}}
  {{- $httpCode := include "base.scalar.int" (include "base.get" (list . "httpCode" (dict "allowEmpty" false))) }}
  {{- if ne $httpCode "" }}
    {{- include "base.field" (list "httpCode" (int (include "base.int.range" (list (int $httpCode) 1 31))) "base.int") }}
  {{- end }}

  {{- /* httpCheckPath（string，可选）: 健康检查路径，非空时输出。 */ -}}
  {{- $httpCheckPath := include "base.string.normalize" (include "base.get" (list . "httpCheckPath")) | trim }}
  {{- if $httpCheckPath }}
    {{- include "base.field" (list "httpCheckPath" $httpCheckPath "quote") }}
  {{- end }}

  {{- /* httpCheckDomain（string，可选）: 健康检查域名，提供时必须非空。 */ -}}
  {{- $_httpCheckDomainPresent := or (and (hasKey . "httpCheckDomain") (ne (kindOf (get . "httpCheckDomain")) "invalid")) (and (hasKey . "httpCheckDomainAlias") (ne (kindOf (get . "httpCheckDomainAlias")) "invalid")) }}
  {{- if $_httpCheckDomainPresent }}
    {{- $httpCheckDomain := include "base.string.normalize" (include "base.get" (list . "httpCheckDomain")) | trim }}
    {{- if not $httpCheckDomain }}
      {{- fail "[tencent.tke.definitions.l4HealthCheck] httpCheckDomain: must not be empty" }}
    {{- end }}
    {{- include "base.field" (list "httpCheckDomain" $httpCheckDomain "quote") }}
  {{- end }}

  {{- /* httpCheckMethod（string，可选）: 健康检查方法，枚举 HEAD 或 GET。 */ -}}
  {{- $httpCheckMethodAllows := list "HEAD" "GET" }}
  {{- $httpCheckMethod := include "base.string.normalize" (include "base.get" (list . "httpCheckMethod")) | trim }}
  {{- if $httpCheckMethod }}
    {{- $httpCheckMethod = include "base.string.enum" (list $httpCheckMethod $httpCheckMethodAllows) }}
    {{- include "base.field" (list "httpCheckMethod" $httpCheckMethod "quote" $httpCheckMethodAllows) }}
  {{- end }}

  {{- /* httpVersion（string，条件必填）: 健康检查 HTTP 版本，枚举 HTTP/1.0 或 HTTP/1.1；checkType 为 HTTP 时必填。 */ -}}
  {{- $httpVersionAllows := list "HTTP/1.0" "HTTP/1.1" }}
  {{- $httpVersion := include "base.string.normalize" (include "base.get" (list . "httpVersion")) | trim }}
  {{- if $httpVersion }}
    {{- $httpVersion = include "base.string.enum" (list $httpVersion $httpVersionAllows) }}
    {{- include "base.field" (list "httpVersion" $httpVersion "quote" $httpVersionAllows) }}
  {{- else if eq $checkType "HTTP" }}
    {{- fail "[tencent.tke.definitions.l4HealthCheck] httpVersion: required when checkType is HTTP" }}
  {{- end }}

  {{- /* sourceIpType（integer，可选）: 健康检查源 IP 类型，取值 0 或 1。 */ -}}
  {{- $sourceIpType := include "base.scalar.int" (include "base.get" (list . "sourceIpType" (dict "allowEmpty" false))) }}
  {{- if ne $sourceIpType "" }}
    {{- include "base.field" (list "sourceIpType" (int (include "base.int.range" (list (int $sourceIpType) 0 1))) "base.int") }}
  {{- end }}
{{- end }}
