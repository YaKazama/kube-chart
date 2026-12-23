{{- /*
  渲染腾讯云 TKE DomainRule 字段片段。

  行为 (按 API 字段顺序):
    - url (string, 必填): 转发路径；缺失、空白或非字符串时中断。
    - forwardType (string, 可选): 后端协议，枚举 HTTP、HTTPS、GRPC，大小写不敏感归一化为官方拼写；缺失时省略。
    - session (Session, 可选): 原生对象，委托 tencent.tke.definitions.session 渲染；缺失或 null 时省略。
    - scheduler (string, 可选): 转发策略，枚举 WRR、LEAST_CONN、IP_HASH，大小写不敏感归一化为官方拼写；缺失时省略。
    - healthCheck (L7HealthCheck, 可选): 原生对象，委托 tencent.tke.definitions.l7HealthCheck 渲染；生效 forwardType 为 HTTPS 时 checkType 只允许 TCP 或 HTTPS，为 GRPC 时只允许 TCP 或 GRPC，否则中断。

  边界:
    - 只输出当前层字段，不包含 rules 父键、apiVersion 或 kind。
    - 仅接受原生格式的 DomainRule 对象 map 与原生对象子字段，拒绝字符串简写。
    - 除上述字段及其同级别名以外的入参字段静默忽略。

  入参: DomainRule 对象 map，可包含 url、forwardType、session、scheduler 与 healthCheck。

  返回值: 可嵌入 Domain.rules 元素的 YAML 字段片段；非法输入中断渲染。

  示例:
    {{- include "tencent.tke.definitions.domainRule" (dict "url" "/" "forwardType" "HTTPS" "scheduler" "WRR" "healthCheck" (dict "enable" true "checkType" "HTTPS")) }}
*/ -}}
{{- define "tencent.tke.definitions.domainRule" -}}
  {{- /* url（string，必填）: 转发路径；缺失、空白或非字符串时中断。 */ -}}
  {{- $url := include "base.string.normalize" (include "base.get" (list . "url" (dict "required" true "allowEmpty" false))) | trim }}
  {{- if not $url }}
    {{- fail "[tencent.tke.definitions.domainRule] url: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "url" $url "quote") }}

  {{- /* forwardType（string，可选）: 后端协议，枚举 HTTP、HTTPS、GRPC，大小写不敏感归一化。 */ -}}
  {{- $forwardTypeAllows := list "HTTP" "HTTPS" "GRPC" }}
  {{- $forwardType := include "base.string.normalize" (include "base.get" (list . "forwardType")) | trim }}
  {{- if $forwardType }}
    {{- $forwardType = include "base.string.enum" (list $forwardType $forwardTypeAllows) }}
    {{- include "base.field" (list "forwardType" $forwardType "quote" $forwardTypeAllows) }}
  {{- end }}

  {{- /* session（Session，可选）: 原生对象，委托 tencent.tke.definitions.session 渲染。 */ -}}
  {{- $_sessionPresent := or (and (hasKey . "session") (ne (kindOf (get . "session")) "invalid")) (and (hasKey . "sessionAlias") (ne (kindOf (get . "sessionAlias")) "invalid")) }}
  {{- if $_sessionPresent }}
    {{- $_sessionRaw := include "base.get" (list . "session") }}
    {{- $session := dict }}
    {{- if ne (trim $_sessionRaw) "" }}
      {{- $_sessionParsed := $_sessionRaw | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_sessionParsed) "true" }}
        {{- fail "[tencent.tke.definitions.domainRule] session: must be object type" }}
      {{- end }}
      {{- $session = $_sessionParsed }}
    {{- else }}
      {{- $_sessionIsMap := or (and (hasKey . "session") (kindIs "map" (get . "session"))) (and (hasKey . "sessionAlias") (kindIs "map" (get . "sessionAlias"))) }}
      {{- if not $_sessionIsMap }}
        {{- fail "[tencent.tke.definitions.domainRule] session: must be object type" }}
      {{- end }}
    {{- end }}
    {{- $_sessionRendered := include "tencent.tke.definitions.session" $session | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_sessionRendered) "true" }}
      {{- fail "[tencent.tke.definitions.domainRule] session: tencent.tke.definitions.session returned invalid YAML" }}
    {{- end }}
    {{- if not $_sessionRendered }}
      {{- fail "[tencent.tke.definitions.domainRule] session: tencent.tke.definitions.session returned empty output" }}
    {{- end }}
    {{- include "base.field" (list "session" $_sessionRendered "base.map") }}
  {{- end }}

  {{- /* scheduler（string，可选）: 转发策略，枚举 WRR、LEAST_CONN、IP_HASH，大小写不敏感归一化。 */ -}}
  {{- $schedulerAllows := list "WRR" "LEAST_CONN" "IP_HASH" }}
  {{- $scheduler := include "base.string.normalize" (include "base.get" (list . "scheduler")) | trim }}
  {{- if $scheduler }}
    {{- $scheduler = include "base.string.enum" (list $scheduler $schedulerAllows) }}
    {{- include "base.field" (list "scheduler" $scheduler "quote" $schedulerAllows) }}
  {{- end }}

  {{- /* healthCheck（L7HealthCheck，可选）: 原生对象，委托 tencent.tke.definitions.l7HealthCheck 渲染并校验 forwardType 与 checkType 的组合约束。 */ -}}
  {{- $_healthCheckPresent := or (and (hasKey . "healthCheck") (ne (kindOf (get . "healthCheck")) "invalid")) (and (hasKey . "healthCheckAlias") (ne (kindOf (get . "healthCheckAlias")) "invalid")) }}
  {{- if $_healthCheckPresent }}
    {{- $_healthCheckRaw := include "base.get" (list . "healthCheck") }}
    {{- $healthCheck := dict }}
    {{- if ne (trim $_healthCheckRaw) "" }}
      {{- $_healthCheckParsed := $_healthCheckRaw | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_healthCheckParsed) "true" }}
        {{- fail "[tencent.tke.definitions.domainRule] healthCheck: must be object type" }}
      {{- end }}
      {{- $healthCheck = $_healthCheckParsed }}
    {{- else }}
      {{- $_healthCheckIsMap := or (and (hasKey . "healthCheck") (kindIs "map" (get . "healthCheck"))) (and (hasKey . "healthCheckAlias") (kindIs "map" (get . "healthCheckAlias"))) }}
      {{- if not $_healthCheckIsMap }}
        {{- fail "[tencent.tke.definitions.domainRule] healthCheck: must be object type" }}
      {{- end }}
    {{- end }}
    {{- $_healthCheckRendered := include "tencent.tke.definitions.l7HealthCheck" $healthCheck | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_healthCheckRendered) "true" }}
      {{- fail "[tencent.tke.definitions.domainRule] healthCheck: tencent.tke.definitions.l7HealthCheck returned invalid YAML" }}
    {{- end }}
    {{- if not $_healthCheckRendered }}
      {{- fail "[tencent.tke.definitions.domainRule] healthCheck: tencent.tke.definitions.l7HealthCheck returned empty output" }}
    {{- end }}
    {{- if hasKey $_healthCheckRendered "checkType" }}
      {{- $checkType := toString (get $_healthCheckRendered "checkType") }}
      {{- if and (eq $forwardType "HTTPS") (not (has $checkType (list "TCP" "HTTPS"))) }}
        {{- fail (printf "[tencent.tke.definitions.domainRule] healthCheck.checkType: '%s' is not allowed when forwardType is HTTPS" $checkType) }}
      {{- end }}
      {{- if and (eq $forwardType "GRPC") (not (has $checkType (list "TCP" "GRPC"))) }}
        {{- fail (printf "[tencent.tke.definitions.domainRule] healthCheck.checkType: '%s' is not allowed when forwardType is GRPC" $checkType) }}
      {{- end }}
    {{- end }}
    {{- include "base.field" (list "healthCheck" $_healthCheckRendered "base.map") }}
  {{- end }}
{{- end }}
