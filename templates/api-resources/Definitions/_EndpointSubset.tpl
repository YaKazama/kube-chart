{{- /*
  渲染 Kubernetes EndpointSubset 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - addresses (EndpointAddress array, 可选): 每个元素可以是原生 map 或地址字符串；string 先归一化为 map，再委托 definitions.endpointAddress。
    - notReadyAddresses (EndpointAddress array, 可选): 同上。
    - ports (EndpointPort array, 可选): 每个元素可以是原生 map 或端口字符串；string 先归一化为 map，再委托 old.endpointPort。

  边界:
    - 只输出 addresses、notReadyAddresses、ports，不包含 subsets 父键。
    - 字段缺失、null 或空数组时不输出。
    - 非数组字段、非对象/字符串元素、未知分隔符或子模板失败时中断。
    - 不负责 subsets 的回收、去重和去空；由 core.endpoints 负责。
    - 只清洗下游需要的字段，多余字段继续向下传递。

  入参: 上下文 map，可包含 addresses、notReadyAddresses、ports；每个值可为对象数组或字符串数组，元素可混排。

  返回值: EndpointSubset YAML 字段片段；无有效内容时为空字符串。

  示例:
    {{- include "definitions.endpointSubset" (dict "addresses" (list "10.0.0.1" (dict "ip" "10.0.0.2")) "ports" (list "80/TCP#http")) }}
*/ -}}
{{- define "definitions.endpointSubset" -}}
  {{- /* addresses（EndpointAddress array, 可选）: 恢复辅助模板返回的数组数据，非空时在 addresses 位置渲染。 */ -}}
  {{- $_addressesRaw := include "definitions.endpointSubset.array" (dict "key" "addresses" "define" "definitions.endpointAddress" "kind" "address" "raw" (include "base.get" (list . "addresses"))) | trim }}
  {{- if $_addressesRaw }}
    {{- $_addresses := $_addressesRaw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_addresses) "true" }}
      {{- fail "[definitions.endpointSubset] addresses: definitions.endpointSubset.array returned invalid YAML" }}
    {{- end }}
    {{- if $_addresses }}
      {{- include "base.field" (list "addresses" $_addresses "base.slice") }}
    {{- end }}
  {{- end }}

  {{- /* notReadyAddresses（EndpointAddress array, 可选）: 恢复辅助模板返回的数组数据，非空时在 notReadyAddresses 位置渲染。 */ -}}
  {{- $_notReadyRaw := include "definitions.endpointSubset.array" (dict "key" "notReadyAddresses" "define" "definitions.endpointAddress" "kind" "address" "raw" (include "base.get" (list . "notReadyAddresses"))) | trim }}
  {{- if $_notReadyRaw }}
    {{- $_notReady := $_notReadyRaw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_notReady) "true" }}
      {{- fail "[definitions.endpointSubset] notReadyAddresses: definitions.endpointSubset.array returned invalid YAML" }}
    {{- end }}
    {{- if $_notReady }}
      {{- include "base.field" (list "notReadyAddresses" $_notReady "base.slice") }}
    {{- end }}
  {{- end }}

  {{- /* ports（EndpointPort array, 可选）: 恢复辅助模板返回的数组数据，非空时在 ports 位置渲染。 */ -}}
  {{- $_portsRaw := include "definitions.endpointSubset.array" (dict "key" "ports" "define" "old.endpointPort" "kind" "port" "raw" (include "base.get" (list . "ports"))) | trim }}
  {{- if $_portsRaw }}
    {{- $_ports := $_portsRaw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_ports) "true" }}
      {{- fail "[definitions.endpointSubset] ports: definitions.endpointSubset.array returned invalid YAML" }}
    {{- end }}
    {{- if $_ports }}
      {{- include "base.field" (list "ports" $_ports "base.slice") }}
    {{- end }}
  {{- end }}
{{- end }}

{{- /*
  解析 EndpointSubset 的单个字段数据。

  行为:
    - 使用 fromYamlArray 恢复 raw；缺失或空时返回空内容。
    - 逐元素处理：string 交给 definitions.endpointSubset.normalize 归一化为 map，map 原样使用；其他类型中断。
    - 每个 map 交给 define 子模板，解析其 YAML map 输出；空结果跳过。
    - 有结果时返回数组元素的 YAML 文本。

  边界:
    - 只处理单个字段数据，不调用 base.field，不输出字段，不决定 subset 是否输出。
    - 非数组、非对象/字符串元素、归一化或子模板输出非法 YAML 时中断。

  入参: map，恒含以下字段:
    - key    (string, 必填) 字段名
    - define (string, 必填) 子模板名
    - kind   (string, 必填) address 或 port
    - raw    (string, 可选) 字段原始 YAML 字符串

  返回值: 数组元素的 YAML 文本；无有效内容时为空字符串。

  示例:
    {{- include "definitions.endpointSubset.array" (dict "key" "addresses" "define" "definitions.endpointAddress" "kind" "address" "raw" (include "base.get" (list . "addresses"))) }}
*/ -}}
{{- define "definitions.endpointSubset.array" -}}
  {{- $key := .key }}
  {{- $define := .define }}
  {{- $kind := .kind }}
  {{- $_raw := .raw | trim }}

  {{- if $_raw }}
    {{- $_parsed := $_raw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_parsed) "true" }}
      {{- fail (printf "[definitions.endpointSubset] %s: must be array type" $key) }}
    {{- end }}

    {{- $items := list }}
    {{- range $_item := $_parsed }}
      {{- if kindIs "string" $_item }}
        {{- $_normalizedRaw := include "definitions.endpointSubset.normalize" (dict "key" $key "kind" $kind "value" $_item) | trim }}
        {{- $_normalized := $_normalizedRaw | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $_normalized) "true" }}
          {{- fail (printf "[definitions.endpointSubset] %s: invalid YAML output from definitions.endpointSubset.normalize" $key) }}
        {{- end }}
        {{- $_item = $_normalized }}
      {{- end }}
      {{- if not (kindIs "map" $_item) }}
        {{- fail (printf "[definitions.endpointSubset] %s: each item must be object or string type" $key) }}
      {{- end }}
      {{- $_rendered := include $define $_item | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail (printf "[definitions.endpointSubset] %s: invalid YAML output from %s" $key $define) }}
      {{- end }}
      {{- if $_rendered }}
        {{- $items = mustAppend $items $_rendered }}
      {{- end }}
    {{- end }}

    {{- if $items }}
      {{- toYamlPretty $items }}
    {{- end }}
  {{- end }}
{{- end }}

{{- /*
  把 EndpointSubset 的字符串简写归一化为字段 map。

  行为:
    - kind=address 时使用 K8S.ENDPOINT_ADDRESS 全量匹配，捕获 ip、hostname、nodeName 与 target 内 apiVersion、kind、namespace、name、uid、resourceVersion、fieldPath；非空 target 字段组成 targetRef。
    - kind=port 时使用 K8S.ENDPOINT_PORT 全量匹配，捕获 port、protocol、name、appProtocol。
    - 仅保留非空字段；返回 YAML map。

  边界:
    - 只解析字符串简写，不校验 IP、端口、协议、name 或 appProtocol；这些由 definitions.endpointAddress / old.endpointPort 负责。
    - 未知分隔符、格式不匹配或未知 kind 时中断。

  入参: map，恒含以下字段:
    - key   (string, 必填) 字段名，用于失败消息
    - kind  (string, 必填) address 或 port
    - value (string, 必填) 字符串简写

  返回值: 字段 map 的 YAML 字符串。

  示例:
    {{- include "definitions.endpointSubset.normalize" (dict "key" "addresses" "kind" "address" "value" "10.0.0.1 target(v1:Service:default/web)") }}
*/ -}}
{{- define "definitions.endpointSubset.normalize" -}}
  {{- $key := .key }}
  {{- $kind := .kind }}
  {{- $text := trim .value }}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- if eq $kind "address" }}
    {{- if not (mustRegexMatch $const.K8S.ENDPOINT_ADDRESS $text) }}
      {{- fail (printf "[definitions.endpointSubset] %s: '%s' does not match '<ip>[,hostname][@nodeName] [target ([apiVersion][:kind][:namespace][/name][<comma|space>uid][<comma|space>resourceVersion][<comma|space>fieldPath])]'" $key $text) }}
    {{- end }}
    {{- $ip := mustRegexReplaceAll $const.K8S.ENDPOINT_ADDRESS $text "$1" | trim }}
    {{- $hostname := mustRegexReplaceAll $const.K8S.ENDPOINT_ADDRESS $text "$2" | trim }}
    {{- $nodeName := mustRegexReplaceAll $const.K8S.ENDPOINT_ADDRESS $text "$3" | trim }}
    {{- $targetApiVersion := mustRegexReplaceAll $const.K8S.ENDPOINT_ADDRESS $text "$4" | trim }}
    {{- $targetKind := mustRegexReplaceAll $const.K8S.ENDPOINT_ADDRESS $text "$5" | trim }}
    {{- $targetNamespace := mustRegexReplaceAll $const.K8S.ENDPOINT_ADDRESS $text "$6" | trim }}
    {{- $targetName := mustRegexReplaceAll $const.K8S.ENDPOINT_ADDRESS $text "$7" | trim }}
    {{- $targetUid := mustRegexReplaceAll $const.K8S.ENDPOINT_ADDRESS $text "$8" | trim }}
    {{- $targetResourceVersion := mustRegexReplaceAll $const.K8S.ENDPOINT_ADDRESS $text "$9" | trim }}
    {{- $targetFieldPath := mustRegexReplaceAll $const.K8S.ENDPOINT_ADDRESS $text "${10}" | trim }}

    {{- $address := dict "ip" $ip }}
    {{- if $hostname }}
      {{- $_ := set $address "hostname" $hostname }}
    {{- end }}
    {{- if $nodeName }}
      {{- $_ := set $address "nodeName" $nodeName }}
    {{- end }}
    {{- $targetRef := dict }}
    {{- if $targetName }}
      {{- $_ := set $targetRef "name" $targetName }}
    {{- end }}
    {{- if $targetNamespace }}
      {{- $_ := set $targetRef "namespace" $targetNamespace }}
    {{- end }}
    {{- if $targetKind }}
      {{- $_ := set $targetRef "kind" $targetKind }}
    {{- end }}
    {{- if $targetApiVersion }}
      {{- $_ := set $targetRef "apiVersion" $targetApiVersion }}
    {{- end }}
    {{- if $targetUid }}
      {{- $_ := set $targetRef "uid" $targetUid }}
    {{- end }}
    {{- if $targetResourceVersion }}
      {{- $_ := set $targetRef "resourceVersion" $targetResourceVersion }}
    {{- end }}
    {{- if $targetFieldPath }}
      {{- $_ := set $targetRef "fieldPath" $targetFieldPath }}
    {{- end }}
    {{- if $targetRef }}
      {{- $_ := set $address "targetRef" $targetRef }}
    {{- end }}
    {{- toYaml $address }}

  {{- else if eq $kind "port" }}
    {{- if not (mustRegexMatch $const.K8S.ENDPOINT_PORT $text) }}
      {{- fail (printf "[definitions.endpointSubset] %s: '%s' does not match '<port>[/protocol][#name][@appProtocol]'" $key $text) }}
    {{- end }}
    {{- $port := mustRegexReplaceAll $const.K8S.ENDPOINT_PORT $text "$1" | trim }}
    {{- $protocol := mustRegexReplaceAll $const.K8S.ENDPOINT_PORT $text "$2" | trim }}
    {{- $name := mustRegexReplaceAll $const.K8S.ENDPOINT_PORT $text "$3" | trim }}
    {{- $appProtocol := mustRegexReplaceAll $const.K8S.ENDPOINT_PORT $text "$4" | trim }}

    {{- $portEntry := dict "port" $port }}
    {{- if $protocol }}
      {{- $_ := set $portEntry "protocol" $protocol }}
    {{- end }}
    {{- if $name }}
      {{- $_ := set $portEntry "name" $name }}
    {{- end }}
    {{- if $appProtocol }}
      {{- $_ := set $portEntry "appProtocol" $appProtocol }}
    {{- end }}
    {{- toYaml $portEntry }}

  {{- else }}
    {{- fail (printf "[definitions.endpointSubset] %s: unknown normalize kind '%s'" $key $kind) }}
  {{- end }}
{{- end }}
