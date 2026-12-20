{{- /*
  渲染 gateway.networking.k8s.io/v1 的 BackendTLSPolicyValidation 字段片段。

  行为 (按 API 字段顺序):
    - caCertificateRefs (LocalObjectReference array，条件必填): 接受 LocalObjectReference 对象数组，拒绝空白字符串、空对象与 null，去重后最多 8 项；与 wellKnownCACertificates 恰有一个生效。
    - wellKnownCACertificates (WellKnownCACertificatesType，条件必填): 只接受 System，输入不区分大小写并归一化为官方值；与 caCertificateRefs 恰有一个生效。
    - hostname (PreciseHostname，必填): 1～253 字符的精确主机名。
    - subjectAltNames (SubjectAltName array，可选): 接受 SubjectAltName 对象数组，拒绝空白字符串、空对象与 null，去重后最多 5 项；空结果省略。

  边界: 只接收已归一化的 BackendTLSPolicyValidation 对象 map，字符串或对象输入形态分派由 gateway-api.policySecurity.backendTLSPolicySpec 负责；字符串简写由 gateway-api.definitions.backendTLSPolicyValidation.normalize 归一化；caCertificateRefs 与 wellKnownCACertificates 同缺或同存、字段非法、数组元素为空白字符串/空对象/null、子模板输出无效或数组超限时中断。
  入参: BackendTLSPolicyValidation 对象 map，可包含 caCertificateRefs、wellKnownCACertificates、hostname 与 subjectAltNames。
  返回值: 不含父级键的 BackendTLSPolicyValidation YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.backendTLSPolicyValidation" (dict "hostname" "api.example.com" "wellKnownCACertificates" "System") }}
*/ -}}
{{- define "gateway-api.definitions.backendTLSPolicyValidation" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $patterns := $const.GATEWAY }}

  {{- /* caCertificateRefs（LocalObjectReference array，可选）: 对象数组拒绝空白字符串、空对象与 null，去重后最多 8 项；空结果省略。 */ -}}
  {{- $_caCertificateRefsParsed := include "base.get" (list . "caCertificateRefs") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_caCertificateRefsParsed) "true" }}
    {{- fail (printf "[gateway-api.definitions.backendTLSPolicyValidation] caCertificateRefs: %s" (mustFirst $_caCertificateRefsParsed)) }}
  {{- end }}
  {{- $caCertificateRefs := list }}
  {{- range $_i, $_item := $_caCertificateRefsParsed }}
    {{- if kindIs "string" $_item }}
      {{- fail (printf "[gateway-api.definitions.backendTLSPolicyValidation] caCertificateRefs[%d]: expected object type, got 'string'" $_i) }}

    {{- else if kindIs "map" $_item }}
      {{- if not $_item }}
        {{- fail (printf "[gateway-api.definitions.backendTLSPolicyValidation] caCertificateRefs[%d]: object must not be empty" $_i) }}
      {{- end }}

    {{- else if kindIs "invalid" $_item }}
      {{- fail (printf "[gateway-api.definitions.backendTLSPolicyValidation] caCertificateRefs[%d]: expected object type, got 'null'" $_i) }}

    {{- else }}
      {{- fail (printf "[gateway-api.definitions.backendTLSPolicyValidation] caCertificateRefs[%d]: expected object type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}

    {{- $_ref := include "gateway-api.definitions.localObjectReference" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_ref) "true" }}
      {{- fail (printf "[gateway-api.definitions.backendTLSPolicyValidation] caCertificateRefs[%d]: gateway-api.definitions.localObjectReference returned invalid YAML" $_i) }}
    {{- end }}
    {{- $caCertificateRefs = mustAppend $caCertificateRefs $_ref }}
  {{- end }}
  {{- $caCertificateRefs = mustUniq $caCertificateRefs }}
  {{- if gt (len $caCertificateRefs) 8 }}
    {{- fail "[gateway-api.definitions.backendTLSPolicyValidation] caCertificateRefs: expected at most 8 entries" }}
  {{- end }}

  {{- /* wellKnownCACertificates（WellKnownCACertificatesType，可选）: 只接受 System，输入不区分大小写并归一化；空值按未设置处理。 */ -}}
  {{- $_wellKnownRaw := include "base.get" (list . "wellKnownCACertificates") }}
  {{- $wellKnown := "" }}
  {{- if $_wellKnownRaw }}
    {{- $_wellKnownValue := include "base.string.normalize" $_wellKnownRaw | trim }}
    {{- if $_wellKnownValue }}
      {{- $wellKnown = include "base.string.enum" (list $_wellKnownValue (list "System")) }}
    {{- end }}
  {{- end }}

  {{- if or (and (not $caCertificateRefs) (not $wellKnown)) (and $caCertificateRefs $wellKnown) }}
    {{- fail "[gateway-api.definitions.backendTLSPolicyValidation] caCertificateRefs: exactly one of caCertificateRefs or wellKnownCACertificates must be provided" }}
  {{- end }}
  {{- if $caCertificateRefs }}
    {{- include "base.field" (list "caCertificateRefs" $caCertificateRefs "base.slice") }}
  {{- end }}
  {{- if $wellKnown }}
    {{- include "base.field" (list "wellKnownCACertificates" $wellKnown "base.string" (list "System")) }}
  {{- end }}

  {{- /* hostname（PreciseHostname，必填）: 1～253 字符的精确主机名，禁止 IP 地址与通配符。 */ -}}
  {{- $hostname := include "base.string.normalize" (include "base.get" (list . "hostname" (dict "required" true))) | trim }}
  {{- if or (not $hostname) (gt (len $hostname) 253) (not (mustRegexMatch $patterns.BACKEND_TLS_POLICY.PRECISE_HOSTNAME $hostname)) (mustRegexMatch $const.NET.IPV4 $hostname) }}
    {{- fail "[gateway-api.definitions.backendTLSPolicyValidation] hostname: expected a PreciseHostname up to 253 characters without IP addresses, e.g. api.example.com" }}
  {{- end }}
  {{- include "base.field" (list "hostname" (quote $hostname) "base.rawString") }}

  {{- /* subjectAltNames（SubjectAltName array，可选）: 对象数组拒绝空白字符串、空对象与 null，去重后最多 5 项；空结果省略。 */ -}}
  {{- $_subjectAltNamesParsed := include "base.get" (list . "subjectAltNames") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_subjectAltNamesParsed) "true" }}
    {{- fail (printf "[gateway-api.definitions.backendTLSPolicyValidation] subjectAltNames: %s" (mustFirst $_subjectAltNamesParsed)) }}
  {{- end }}
  {{- $subjectAltNames := list }}
  {{- range $_i, $_item := $_subjectAltNamesParsed }}
    {{- if kindIs "string" $_item }}
      {{- fail (printf "[gateway-api.definitions.backendTLSPolicyValidation] subjectAltNames[%d]: expected object type, got 'string'" $_i) }}

    {{- else if kindIs "map" $_item }}
      {{- if not $_item }}
        {{- fail (printf "[gateway-api.definitions.backendTLSPolicyValidation] subjectAltNames[%d]: object must not be empty" $_i) }}
      {{- end }}

    {{- else if kindIs "invalid" $_item }}
      {{- fail (printf "[gateway-api.definitions.backendTLSPolicyValidation] subjectAltNames[%d]: expected object type, got 'null'" $_i) }}

    {{- else }}
      {{- fail (printf "[gateway-api.definitions.backendTLSPolicyValidation] subjectAltNames[%d]: expected object type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}

    {{- $_alt := include "gateway-api.definitions.subjectAltName" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_alt) "true" }}
      {{- fail (printf "[gateway-api.definitions.backendTLSPolicyValidation] subjectAltNames[%d]: gateway-api.definitions.subjectAltName returned invalid YAML" $_i) }}
    {{- end }}
    {{- $subjectAltNames = mustAppend $subjectAltNames $_alt }}
  {{- end }}
  {{- $subjectAltNames = mustUniq $subjectAltNames }}
  {{- if gt (len $subjectAltNames) 5 }}
    {{- fail "[gateway-api.definitions.backendTLSPolicyValidation] subjectAltNames: expected at most 5 entries" }}
  {{- end }}
  {{- if $subjectAltNames }}
    {{- include "base.field" (list "subjectAltNames" $subjectAltNames "base.slice") }}
  {{- end }}
{{- end }}


{{- /*
  把 BackendTLSPolicyValidation 字符串简写归一化为对象 map。

  行为:
    - 使用 GATEWAY.BACKEND_TLS_POLICY.VALIDATION 全量匹配 <hostname>[@wellKnownCACertificates|@(<group>/<kind>/<name>, ...)][ subject (<type>:<hostname|uri>, ...)]。
    - @wellKnownCACertificates 映射到 wellKnownCACertificates；@(...) 列表项委托 gateway-api.definitions.localObjectReference.normalize 后映射到 caCertificateRefs，空括号或空段时中断。
    - subject 列表项委托 gateway-api.definitions.subjectAltName.normalize 后映射到 subjectAltNames，空括号或空段时中断。
    - 不校验字段格式、枚举与互斥必填，由 gateway-api.definitions.backendTLSPolicyValidation 负责。

  边界: 只解析已解码的字符串简写；格式不匹配、列表含空段或空括号、或子模板输出无效时中断。

  入参: dict，包含字段路径 key 与字符串简写 value。

  返回值: BackendTLSPolicyValidation 对象 map 的 YAML 字符串。

  示例:
    {{- include "gateway-api.definitions.backendTLSPolicyValidation.normalize" (dict "key" "validation" "value" "api.example.com@System") }}
*/ -}}
{{- define "gateway-api.definitions.backendTLSPolicyValidation.normalize" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $key := .key }}
  {{- $value := trim .value }}
  {{- $pattern := $const.GATEWAY.BACKEND_TLS_POLICY.VALIDATION }}
  {{- if not (mustRegexMatch $pattern $value) }}
    {{- fail (printf "[gateway-api.definitions.backendTLSPolicyValidation] %s: invalid BackendTLSPolicyValidation %q. Expected <hostname>[@wellKnownCACertificates|@(<group>/<kind>/<name>, ...)][ subject (<type>:<hostname|uri>, ...)]" $key $value) }}
  {{- end }}
  {{- $_hostname := mustRegexReplaceAll $pattern $value "$1" | trim }}
  {{- $validation := dict "hostname" $_hostname }}
  {{- $_caRefsRaw := mustRegexReplaceAll $pattern $value "$2" }}
  {{- $_wellKnown := mustRegexReplaceAll $pattern $value "$3" | trim }}
  {{- $_subjectRaw := mustRegexReplaceAll $pattern $value "$4" }}
  {{- $_afterHost := trimPrefix $_hostname $value }}
  {{- $_hasCaRefs := hasPrefix "@(" $_afterHost }}
  {{- $_rest := $_afterHost }}
  {{- if $_hasCaRefs }}
    {{- $_rest = trimPrefix (printf "@(%s)" $_caRefsRaw) $_afterHost }}
  {{- else if hasPrefix "@" $_afterHost }}
    {{- $_rest = trimPrefix (printf "@%s" $_wellKnown) $_afterHost }}
  {{- end }}
  {{- if $_hasCaRefs }}
    {{- $caCertificateRefs := list }}
    {{- range $_i, $_item := mustRegexSplit $const.SPLIT.COMMA (trim $_caRefsRaw) -1 }}
      {{- $_entry := trim $_item }}
      {{- if not $_entry }}
        {{- fail (printf "[gateway-api.definitions.backendTLSPolicyValidation] %s: caCertificateRefs[%d]: must not be empty" $key $_i) }}
      {{- end }}
      {{- $_ref := include "gateway-api.definitions.localObjectReference.normalize" (dict "key" (printf "caCertificateRefs[%d]" $_i) "value" $_entry) | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_ref) "true" }}
        {{- fail (printf "[gateway-api.definitions.backendTLSPolicyValidation] %s: caCertificateRefs[%d]: gateway-api.definitions.localObjectReference.normalize returned invalid YAML" $key $_i) }}
      {{- end }}
      {{- $caCertificateRefs = mustAppend $caCertificateRefs $_ref }}
    {{- end }}
    {{- $_ := set $validation "caCertificateRefs" $caCertificateRefs }}
  {{- else if $_wellKnown }}
    {{- $_ := set $validation "wellKnownCACertificates" $_wellKnown }}
  {{- end }}
  {{- if ne (trim $_rest) "" }}
    {{- $subjectAltNames := list }}
    {{- range $_i, $_item := mustRegexSplit $const.SPLIT.COMMA (trim $_subjectRaw) -1 }}
      {{- $_entry := trim $_item }}
      {{- if not $_entry }}
        {{- fail (printf "[gateway-api.definitions.backendTLSPolicyValidation] %s: subjectAltNames[%d]: must not be empty" $key $_i) }}
      {{- end }}
      {{- $_alt := include "gateway-api.definitions.subjectAltName.normalize" (dict "key" (printf "subjectAltNames[%d]" $_i) "value" $_entry) | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_alt) "true" }}
        {{- fail (printf "[gateway-api.definitions.backendTLSPolicyValidation] %s: subjectAltNames[%d]: gateway-api.definitions.subjectAltName.normalize returned invalid YAML" $key $_i) }}
      {{- end }}
      {{- $subjectAltNames = mustAppend $subjectAltNames $_alt }}
    {{- end }}
    {{- $_ := set $validation "subjectAltNames" $subjectAltNames }}
  {{- end }}
  {{- toYaml $validation }}
{{- end }}
