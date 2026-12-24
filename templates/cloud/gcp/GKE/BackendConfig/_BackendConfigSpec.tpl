{{- /*
  渲染 GCP GKE BackendConfigSpec 字段片段。

  行为 (按字段顺序):
    - cdn (CDN, 可选): 委托 cdn 渲染。
    - connectionDraining (ConnectionDraining, 可选): 委托 connectionDraining 渲染。
    - customRequestHeaders (CustomRequestHeaders, 可选): 委托 customRequestHeaders 渲染。
    - customResponseHeaders (CustomResponseHeaders, 可选): 委托 customResponseHeaders 渲染。
    - healthCheck (HealthCheck, 可选): 委托 healthCheck 渲染。
    - iap (IAP, 可选): 委托 iap 渲染。
    - logging (Logging, 可选): 委托 logging 渲染。
    - securityPolicy (SecurityPolicy, 可选): 委托 securityPolicy 渲染。
    - sessionAffinity (SessionAffinity, 可选): 委托 sessionAffinity 渲染。
    - timeoutSec (integer, 可选): 后端服务超时时间（秒）。

  边界: 只输出当前层字段；cdn.enabled 与 iap.enabled 同时为 true、类型非法或子模板输出非法时中断；可选字段缺失、null、空字符串、空白或空 map 时省略；未定义键忽略。

  入参: 与 ObjectMeta 字段同层的 BackendConfigSpec 原生 map。

  返回值: BackendConfigSpec 的 YAML 字段片段。

  示例:
    {{- include "gcp.gke.backendConfig.backendConfigSpec" (dict "timeoutSec" 40) }}
*/ -}}
{{- define "gcp.gke.backendConfig.backendConfigSpec" -}}
  {{- /* cdn (CDN, 可选): Cloud CDN 配置。 */ -}}
  {{- $cdnEnabled := false }}
  {{- $_cdnRaw := include "base.get" (list . "cdn") }}
  {{- $_cdnParsed := $_cdnRaw | fromYaml }}
  {{- if or (eq (include "base.isFromYamlError" $_cdnParsed) "true") (not (kindIs "map" $_cdnParsed)) }}
    {{- $_cdnScalar := include "base.scalar" $_cdnRaw | fromYaml }}
    {{- if not (and (eq $_cdnScalar.kind "string") (eq (trim $_cdnScalar.value) "")) }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] cdn: must be object type" }}
    {{- end }}
  {{- else if $_cdnParsed }}
    {{- $_cdnChild := include "gcp.gke.definitions.cdn" $_cdnParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_cdnChild) "true" }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] cdn: invalid YAML output from gcp.gke.definitions.cdn" }}
    {{- end }}
    {{- if not (kindIs "map" $_cdnChild) }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] cdn: must be object type" }}
    {{- end }}
    {{- if $_cdnChild }}
      {{- $cdnEnabled = eq (get $_cdnChild "enabled") true }}
      {{- include "base.field" (list "cdn" $_cdnChild "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* connectionDraining (ConnectionDraining, 可选): 连接排空配置。 */ -}}
  {{- $_connectionDrainingRaw := include "base.get" (list . "connectionDraining") }}
  {{- $_connectionDrainingParsed := $_connectionDrainingRaw | fromYaml }}
  {{- if or (eq (include "base.isFromYamlError" $_connectionDrainingParsed) "true") (not (kindIs "map" $_connectionDrainingParsed)) }}
    {{- $_connectionDrainingScalar := include "base.scalar" $_connectionDrainingRaw | fromYaml }}
    {{- if not (and (eq $_connectionDrainingScalar.kind "string") (eq (trim $_connectionDrainingScalar.value) "")) }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] connectionDraining: must be object type" }}
    {{- end }}
  {{- else if $_connectionDrainingParsed }}
    {{- $_connectionDrainingChild := include "gcp.gke.definitions.connectionDraining" $_connectionDrainingParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_connectionDrainingChild) "true" }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] connectionDraining: invalid YAML output from gcp.gke.definitions.connectionDraining" }}
    {{- end }}
    {{- if not (kindIs "map" $_connectionDrainingChild) }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] connectionDraining: must be object type" }}
    {{- end }}
    {{- if $_connectionDrainingChild }}
      {{- include "base.field" (list "connectionDraining" $_connectionDrainingChild "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* customRequestHeaders (CustomRequestHeaders, 可选): 自定义请求标头配置。 */ -}}
  {{- $_customRequestHeadersRaw := include "base.get" (list . "customRequestHeaders") }}
  {{- $_customRequestHeadersParsed := $_customRequestHeadersRaw | fromYaml }}
  {{- if or (eq (include "base.isFromYamlError" $_customRequestHeadersParsed) "true") (not (kindIs "map" $_customRequestHeadersParsed)) }}
    {{- $_customRequestHeadersScalar := include "base.scalar" $_customRequestHeadersRaw | fromYaml }}
    {{- if not (and (eq $_customRequestHeadersScalar.kind "string") (eq (trim $_customRequestHeadersScalar.value) "")) }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] customRequestHeaders: must be object type" }}
    {{- end }}
  {{- else if $_customRequestHeadersParsed }}
    {{- $_customRequestHeadersChild := include "gcp.gke.definitions.customRequestHeaders" $_customRequestHeadersParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_customRequestHeadersChild) "true" }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] customRequestHeaders: invalid YAML output from gcp.gke.definitions.customRequestHeaders" }}
    {{- end }}
    {{- if not (kindIs "map" $_customRequestHeadersChild) }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] customRequestHeaders: must be object type" }}
    {{- end }}
    {{- if $_customRequestHeadersChild }}
      {{- include "base.field" (list "customRequestHeaders" $_customRequestHeadersChild "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* customResponseHeaders (CustomResponseHeaders, 可选): 自定义响应标头配置。 */ -}}
  {{- $_customResponseHeadersRaw := include "base.get" (list . "customResponseHeaders") }}
  {{- $_customResponseHeadersParsed := $_customResponseHeadersRaw | fromYaml }}
  {{- if or (eq (include "base.isFromYamlError" $_customResponseHeadersParsed) "true") (not (kindIs "map" $_customResponseHeadersParsed)) }}
    {{- $_customResponseHeadersScalar := include "base.scalar" $_customResponseHeadersRaw | fromYaml }}
    {{- if not (and (eq $_customResponseHeadersScalar.kind "string") (eq (trim $_customResponseHeadersScalar.value) "")) }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] customResponseHeaders: must be object type" }}
    {{- end }}
  {{- else if $_customResponseHeadersParsed }}
    {{- $_customResponseHeadersChild := include "gcp.gke.definitions.customResponseHeaders" $_customResponseHeadersParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_customResponseHeadersChild) "true" }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] customResponseHeaders: invalid YAML output from gcp.gke.definitions.customResponseHeaders" }}
    {{- end }}
    {{- if not (kindIs "map" $_customResponseHeadersChild) }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] customResponseHeaders: must be object type" }}
    {{- end }}
    {{- if $_customResponseHeadersChild }}
      {{- include "base.field" (list "customResponseHeaders" $_customResponseHeadersChild "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* healthCheck (HealthCheck, 可选): 自定义健康检查配置。 */ -}}
  {{- $_healthCheckRaw := include "base.get" (list . "healthCheck") }}
  {{- $_healthCheckParsed := $_healthCheckRaw | fromYaml }}
  {{- if or (eq (include "base.isFromYamlError" $_healthCheckParsed) "true") (not (kindIs "map" $_healthCheckParsed)) }}
    {{- $_healthCheckScalar := include "base.scalar" $_healthCheckRaw | fromYaml }}
    {{- if not (and (eq $_healthCheckScalar.kind "string") (eq (trim $_healthCheckScalar.value) "")) }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] healthCheck: must be object type" }}
    {{- end }}
  {{- else if $_healthCheckParsed }}
    {{- $_healthCheckChild := include "gcp.gke.definitions.healthCheck" $_healthCheckParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_healthCheckChild) "true" }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] healthCheck: invalid YAML output from gcp.gke.definitions.healthCheck" }}
    {{- end }}
    {{- if not (kindIs "map" $_healthCheckChild) }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] healthCheck: must be object type" }}
    {{- end }}
    {{- if $_healthCheckChild }}
      {{- include "base.field" (list "healthCheck" $_healthCheckChild "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* iap (IAP, 可选): Identity-Aware Proxy 配置。 */ -}}
  {{- $_iapRaw := include "base.get" (list . "iap") }}
  {{- $_iapParsed := $_iapRaw | fromYaml }}
  {{- if or (eq (include "base.isFromYamlError" $_iapParsed) "true") (not (kindIs "map" $_iapParsed)) }}
    {{- $_iapScalar := include "base.scalar" $_iapRaw | fromYaml }}
    {{- if not (and (eq $_iapScalar.kind "string") (eq (trim $_iapScalar.value) "")) }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] iap: must be object type" }}
    {{- end }}
  {{- else if $_iapParsed }}
    {{- $_iapChild := include "gcp.gke.definitions.iap" $_iapParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_iapChild) "true" }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] iap: invalid YAML output from gcp.gke.definitions.iap" }}
    {{- end }}
    {{- if not (kindIs "map" $_iapChild) }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] iap: must be object type" }}
    {{- end }}
    {{- if $_iapChild }}
      {{- if and $cdnEnabled (eq (get $_iapChild "enabled") true) }}
        {{- fail "[gcp.gke.backendConfig.backendConfigSpec] iap: enabled must not be true together with cdn.enabled" }}
      {{- end }}
      {{- include "base.field" (list "iap" $_iapChild "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* logging (Logging, 可选): 访问日志记录配置。 */ -}}
  {{- $_loggingRaw := include "base.get" (list . "logging") }}
  {{- $_loggingParsed := $_loggingRaw | fromYaml }}
  {{- if or (eq (include "base.isFromYamlError" $_loggingParsed) "true") (not (kindIs "map" $_loggingParsed)) }}
    {{- $_loggingScalar := include "base.scalar" $_loggingRaw | fromYaml }}
    {{- if not (and (eq $_loggingScalar.kind "string") (eq (trim $_loggingScalar.value) "")) }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] logging: must be object type" }}
    {{- end }}
  {{- else if $_loggingParsed }}
    {{- $_loggingChild := include "gcp.gke.definitions.logging" $_loggingParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_loggingChild) "true" }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] logging: invalid YAML output from gcp.gke.definitions.logging" }}
    {{- end }}
    {{- if not (kindIs "map" $_loggingChild) }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] logging: must be object type" }}
    {{- end }}
    {{- if $_loggingChild }}
      {{- include "base.field" (list "logging" $_loggingChild "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* securityPolicy (SecurityPolicy, 可选): Cloud Armor 安全政策配置。 */ -}}
  {{- $_securityPolicyRaw := include "base.get" (list . "securityPolicy") }}
  {{- $_securityPolicyParsed := $_securityPolicyRaw | fromYaml }}
  {{- if or (eq (include "base.isFromYamlError" $_securityPolicyParsed) "true") (not (kindIs "map" $_securityPolicyParsed)) }}
    {{- $_securityPolicyScalar := include "base.scalar" $_securityPolicyRaw | fromYaml }}
    {{- if not (and (eq $_securityPolicyScalar.kind "string") (eq (trim $_securityPolicyScalar.value) "")) }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] securityPolicy: must be object type" }}
    {{- end }}
  {{- else if $_securityPolicyParsed }}
    {{- $_securityPolicyChild := include "gcp.gke.definitions.securityPolicy" $_securityPolicyParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_securityPolicyChild) "true" }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] securityPolicy: invalid YAML output from gcp.gke.definitions.securityPolicy" }}
    {{- end }}
    {{- if not (kindIs "map" $_securityPolicyChild) }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] securityPolicy: must be object type" }}
    {{- end }}
    {{- if $_securityPolicyChild }}
      {{- include "base.field" (list "securityPolicy" $_securityPolicyChild "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* sessionAffinity (SessionAffinity, 可选): 会话亲和性配置。 */ -}}
  {{- $_sessionAffinityRaw := include "base.get" (list . "sessionAffinity") }}
  {{- $_sessionAffinityParsed := $_sessionAffinityRaw | fromYaml }}
  {{- if or (eq (include "base.isFromYamlError" $_sessionAffinityParsed) "true") (not (kindIs "map" $_sessionAffinityParsed)) }}
    {{- $_sessionAffinityScalar := include "base.scalar" $_sessionAffinityRaw | fromYaml }}
    {{- if not (and (eq $_sessionAffinityScalar.kind "string") (eq (trim $_sessionAffinityScalar.value) "")) }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] sessionAffinity: must be object type" }}
    {{- end }}
  {{- else if $_sessionAffinityParsed }}
    {{- $_sessionAffinityChild := include "gcp.gke.definitions.sessionAffinity" $_sessionAffinityParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_sessionAffinityChild) "true" }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] sessionAffinity: invalid YAML output from gcp.gke.definitions.sessionAffinity" }}
    {{- end }}
    {{- if not (kindIs "map" $_sessionAffinityChild) }}
      {{- fail "[gcp.gke.backendConfig.backendConfigSpec] sessionAffinity: must be object type" }}
    {{- end }}
    {{- if $_sessionAffinityChild }}
      {{- include "base.field" (list "sessionAffinity" $_sessionAffinityChild "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* timeoutSec (integer, 可选): 后端服务超时时间（秒）。 */ -}}
  {{- $_timeoutSecRaw := include "base.get" (list . "timeoutSec") }}
  {{- $_timeoutSecScalar := include "base.scalar" $_timeoutSecRaw | fromYaml }}
  {{- $timeoutSec := "" }}
  {{- if not (or (eq $_timeoutSecScalar.kind "invalid") (and (eq $_timeoutSecScalar.kind "string") (eq (trim $_timeoutSecScalar.value) ""))) }}
    {{- $timeoutSec = include "base.scalar.int" $_timeoutSecRaw | trim }}
  {{- end }}
  {{- if $timeoutSec }}
    {{- include "base.field" (list "timeoutSec" (int $timeoutSec) "base.int") }}
  {{- end }}
{{- end }}
