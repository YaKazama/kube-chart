{{- /*
  渲染 Kubernetes Endpoint 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - addresses (string array, 必填): 清洗后保留 1–100 项；每项必须为 IPv4/IPv6。
    - conditions (EndpointConditions, 可选): 非空 map 委托 definitions.endpointConditions 渲染。
    - deprecatedTopology (object, 可选): 非空 map 原样渲染，不做键值校验。
    - hints (EndpointHints, 可选): 非空 map 委托 definitions.endpointHints 渲染。
    - hostname (string, 可选): 小写 RFC 1123 DNS Label。
    - nodeName (string, 可选): 非空 string，不做格式校验。
    - targetRef (ObjectReference 或 string, 可选): map 直接使用；string 按 `[apiVersion][:kind][:namespace][/name][<comma|space>uid][<comma|space>resourceVersion][<comma|space>fieldPath]` 解析；非空时委托 definitions.objectReference 渲染。
    - zone (string, 可选): 非空 string，不做格式校验。

  边界:
    - 只输出上述字段，不包含 Endpoint 父键。
    - addresses 缺失、清洗后数量不在 1–100 或 IP 非法时中断。
    - conditions、hints、deprecatedTopology 非 map 时中断。
    - hostname 非法时中断。
    - targetRef 非 map/非 string、string 格式非法或子模板输出非法 YAML 时中断。
    - 可选字段缺失、null 或为空 map/空数组时不输出。

  入参: 上下文 map，可包含上述字段。

  返回值: 可嵌入 EndpointSlice endpoints 元素的 Endpoint YAML 字段片段。

  示例:
    {{- include "definitions.endpoint" (dict "addresses" (list "10.0.0.1") "hostname" "node-a") }}
*/ -}}
{{- define "definitions.endpoint" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* addresses（string array, 必填）: 解析为 array，清洗后校验 1–100 项与 IPv4/IPv6。 */ -}}
  {{- $_addresses := include "base.get" (list . "addresses" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_addresses) "true" }}
    {{- fail "[definitions.endpoint] addresses: must be array type" }}
  {{- end }}
  {{- $_addresses = include "base.slice.cleanup" (list $_addresses $const.SPLIT.SPACE_COMMA) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_addresses) "true" }}
    {{- fail "[definitions.endpoint] addresses: invalid YAML array output from base.slice.cleanup" }}
  {{- end }}
  {{- if or (lt (len $_addresses) 1) (gt (len $_addresses) 100) }}
    {{- fail (printf "[definitions.endpoint] addresses: must contain 1-100 entries, got '%d'" (len $_addresses)) }}
  {{- end }}
  {{- $addresses := list }}
  {{- range $_address := $_addresses }}
    {{- if not (kindIs "string" $_address) }}
      {{- fail (printf "[definitions.endpoint] addresses: each entry must be string type, got '%s'" (kindOf $_address)) }}
    {{- end }}
    {{- if not (or (mustRegexMatch $const.NET.IPV4 $_address) (mustRegexMatch $const.NET.IPV6 $_address)) }}
      {{- fail (printf "[definitions.endpoint] addresses: '%s' is not a valid IPv4 or IPv6 address" $_address) }}
    {{- end }}
    {{- $addresses = mustAppend $addresses $_address }}
  {{- end }}
  {{- include "base.field" (list "addresses" $addresses "base.slice") }}

  {{- /* conditions（EndpointConditions, 可选）: 非空 map 委托 definitions.endpointConditions 渲染。 */ -}}
  {{- $_conditions := include "base.get" (list . "conditions") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_conditions) "true" }}
    {{- fail "[definitions.endpoint] conditions: must be map type" }}
  {{- end }}
  {{- if $_conditions }}
    {{- $_conditionsRendered := include "definitions.endpointConditions" $_conditions | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_conditionsRendered) "true" }}
      {{- fail "[definitions.endpoint] conditions: invalid YAML output from definitions.endpointConditions" }}
    {{- end }}
    {{- if $_conditionsRendered }}
      {{- include "base.field" (list "conditions" $_conditionsRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* deprecatedTopology（object, 可选）: 非空 map 原样渲染，不做键值校验。 */ -}}
  {{- $_topology := include "base.get" (list . "deprecatedTopology") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_topology) "true" }}
    {{- fail "[definitions.endpoint] deprecatedTopology: must be map type" }}
  {{- end }}
  {{- if $_topology }}
    {{- include "base.field" (list "deprecatedTopology" $_topology "base.map") }}
  {{- end }}

  {{- /* hints（EndpointHints, 可选）: 非空 map 委托 definitions.endpointHints 渲染。 */ -}}
  {{- $_hints := include "base.get" (list . "hints") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_hints) "true" }}
    {{- fail "[definitions.endpoint] hints: must be map type" }}
  {{- end }}
  {{- if $_hints }}
    {{- $_hintsRendered := include "definitions.endpointHints" $_hints | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_hintsRendered) "true" }}
      {{- fail "[definitions.endpoint] hints: invalid YAML output from definitions.endpointHints" }}
    {{- end }}
    {{- if $_hintsRendered }}
      {{- include "base.field" (list "hints" $_hintsRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* hostname（string, 可选）: 小写 RFC 1123 DNS Label，非法时中断。 */ -}}
  {{- $hostname := include "base.string.normalize" (include "base.get" (list . "hostname")) | trim }}
  {{- if $hostname }}
    {{- $hostname = include "base.rfc" (list $hostname "1123") }}
    {{- include "base.field" (list "hostname" $hostname "quote") }}
  {{- end }}

  {{- /* nodeName（string, 可选）: 非空 string，不做格式校验。 */ -}}
  {{- $nodeName := include "base.string.normalize" (include "base.get" (list . "nodeName")) | trim }}
  {{- if $nodeName }}
    {{- include "base.field" (list "nodeName" $nodeName "quote") }}
  {{- end }}

  {{- /* targetRef（ObjectReference 或 string, 可选）: map 直接使用；string 按 `[apiVersion][:kind][:namespace][/name][<comma|space>uid][<comma|space>resourceVersion][<comma|space>fieldPath]` 解析后委托 definitions.objectReference 渲染。 */ -}}
  {{- $_targetRefRaw := include "base.get" (list . "targetRef") | trim }}
  {{- $targetRef := dict }}
  {{- if $_targetRefRaw }}
    {{- $_targetRefParsed := $_targetRefRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_targetRefParsed) "true" }}
      {{- $_targetRefArray := $_targetRefRaw | fromYamlArray }}
      {{- if ne (include "base.isFromYamlArrayError" $_targetRefArray) "true" }}
        {{- fail "[definitions.endpoint] targetRef: must be object or string type, got 'slice'" }}
      {{- end }}
      {{- $_targetRefScalar := include "base.scalar" $_targetRefRaw | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_targetRefScalar) "true" }}
        {{- fail "[definitions.endpoint] targetRef: invalid YAML output from base.scalar" }}
      {{- end }}
      {{- if ne $_targetRefScalar.kind "string" }}
        {{- fail (printf "[definitions.endpoint] targetRef: must be object or string type, got '%s'" $_targetRefScalar.kind) }}
      {{- end }}
      {{- $_targetRefText := trim $_targetRefScalar.value }}
      {{- $_targetRefSource := printf "x target(%s)" $_targetRefText }}
      {{- if not (mustRegexMatch $const.K8S.ENDPOINT_ADDRESS $_targetRefSource) }}
        {{- fail (printf "[definitions.endpoint] targetRef: '%s' does not match '[apiVersion][:kind][:namespace][/name][<comma|space>uid][<comma|space>resourceVersion][<comma|space>fieldPath]'" $_targetRefText) }}
      {{- end }}
      {{- range $_index, $_key := list "apiVersion" "kind" "namespace" "name" "uid" "resourceVersion" "fieldPath" }}
        {{- $_value := mustRegexReplaceAll $const.K8S.ENDPOINT_ADDRESS $_targetRefSource (printf "${%d}" (add $_index 4)) | trim }}
        {{- if $_value }}
          {{- $_ := set $targetRef $_key $_value }}
        {{- end }}
      {{- end }}
    {{- else }}
      {{- $targetRef = $_targetRefParsed }}
    {{- end }}
  {{- end }}
  {{- if $targetRef }}
    {{- $_targetRefRendered := include "definitions.objectReference" $targetRef | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_targetRefRendered) "true" }}
      {{- fail "[definitions.endpoint] targetRef: invalid YAML output from definitions.objectReference" }}
    {{- end }}
    {{- if $_targetRefRendered }}
      {{- include "base.field" (list "targetRef" $_targetRefRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* zone（string, 可选）: 非空 string，不做格式校验。 */ -}}
  {{- $zone := include "base.string.normalize" (include "base.get" (list . "zone")) | trim }}
  {{- if $zone }}
    {{- include "base.field" (list "zone" $zone "quote") }}
  {{- end }}
{{- end }}
