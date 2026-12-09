{{- /*
  渲染 Kubernetes discovery.k8s.io/v1 EndpointSlice。

  行为 (apiVersion/kind 固定前置，其余按 K8s API 规范字段顺序):
    - apiVersion (string): 固定渲染为 discovery.k8s.io/v1。
    - kind (string): 固定渲染为 EndpointSlice。
    - addressType (string, 必填): 从上下文取值，按 IPv4、IPv6、FQDN 大小写不敏感归一化为官方拼写；缺失、为空或非法时中断。
    - endpoints (Endpoint array, 必填): 元素为 map，委托 definitions.endpoint；回收结果去空、按完整对象去重并保持首次出现顺序；缺失或为空时输出 []；数量超过 1000 时中断。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta 渲染；name 视为始终存在，名称、标签、注解与 namespace 规则由 definitions.objectMeta 负责。
    - ports (EndpointPort array, 可选): 元素为 map 或端口字符串；字符串委托 definitions.endpointSubset.normalize 解析，map 直接委托 old.endpointPort；回收结果去空、按完整对象去重并保持首次出现顺序；为空时不输出；数量超过 100 时中断。

  边界:
    - 只输出当前 EndpointSlice，不输出 status、文档分隔符或其他资源。
    - endpoints 不是列表或元素不是对象时中断；definitions.endpoint 返回非法 YAML 时中断。
    - ports 不是列表、字符串格式非法或元素不是对象/字符串时中断。
    - definitions.endpoint 未实现，由验证 fixture 提供；本模板只调用其最小契约。
    - metadata 的 name、labels、annotations 与 namespace 规则由 definitions.objectMeta 负责；该能力返回非法 YAML 或空输出时中断。

  入参: 可写 map 上下文，包含 addressType、endpoints、ports、name/fullname/namespace、labels/annotations 等 metadata 字段；metadata 数据源优先级由 base.get 决定。

  返回值: 单个 discovery.k8s.io/v1 EndpointSlice YAML 字符串。

  示例:
    {{- include "discovery.endpointSlice" (dict "name" "demo" "addressType" "IPv4" "endpoints" (list) "ports" (list "80/TCP#http")) }}
*/ -}}
{{- define "discovery.endpointSlice" -}}
  {{- /* _rkind / _kind（string）: 固定资源身份；_pkind 为用户数据中的兼容键，委托 metadata 前移除。 */ -}}
  {{- $_ := set . "_rkind" "EndpointSlice" -}}
  {{- $_ := set . "_kind" "EndpointSlice" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）: 固定使用 discovery.k8s.io/v1。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "discovery.k8s.io/v1"

  {{- /* kind（string）: 固定资源类型为 EndpointSlice。 */ -}}
  {{- nindent 0 "" -}}kind: "EndpointSlice"

  {{- /* addressType（string, 必填）: 从上下文取值，按 IPv4、IPv6、FQDN 大小写不敏感归一化后渲染。 */ -}}
  {{- $addressTypeAllows := list "IPv4" "IPv6" "FQDN" }}
  {{- $_addressTypeRaw := include "base.get" (list . "addressType" (dict "required" true)) }}
  {{- $addressType := include "base.string.normalize" $_addressTypeRaw | trim }}
  {{- $addressType = include "base.string.enum" (list $addressType $addressTypeAllows) }}
  {{- include "base.field" (list "addressType" $addressType "base.string" $addressTypeAllows) }}

  {{- /* endpoints（Endpoint array, 必填）: 逐元素委托 definitions.endpoint；回收结果去空、按完整对象去重，缺失或为空时输出 []。 */ -}}
  {{- $endpoints := list }}
  {{- $_endpointsRaw := include "base.get" (list . "endpoints") }}
  {{- if $_endpointsRaw }}
    {{- $_endpointsParsed := $_endpointsRaw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_endpointsParsed) "true" }}
      {{- fail "[discovery.endpointSlice] endpoints: must be array type" }}
    {{- end }}
    {{- range $_endpoint := $_endpointsParsed }}
      {{- if not (kindIs "map" $_endpoint) }}
        {{- fail "[discovery.endpointSlice] endpoints: each item must be object type" }}
      {{- end }}
      {{- $_endpointRendered := include "definitions.endpoint" $_endpoint | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_endpointRendered) "true" }}
        {{- fail "[discovery.endpointSlice] endpoints: invalid YAML output from definitions.endpoint" }}
      {{- end }}
      {{- if $_endpointRendered }}
        {{- $endpoints = mustAppend $endpoints $_endpointRendered }}
      {{- end }}
    {{- end }}
    {{- $endpoints = $endpoints | mustCompact | mustUniq }}
  {{- end }}
  {{- if gt (len $endpoints) 1000 }}
    {{- fail (printf "[discovery.endpointSlice] endpoints: count %d exceeds maximum 1000" (len $endpoints)) }}
  {{- end }}
  {{- if $endpoints }}
    {{- include "base.field" (list "endpoints" $endpoints "base.slice") }}
  {{- else }}
    {{- nindent 0 "" -}}endpoints: []
  {{- end }}

  {{- /* metadata（ObjectMeta, 必填）: 委托 definitions.objectMeta；name 视为始终存在，仅作说明。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[discovery.endpointSlice] metadata: invalid YAML output from definitions.objectMeta" }}
  {{- end }}
  {{- if not $metadata }}
    {{- fail "[discovery.endpointSlice] metadata: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* ports（EndpointPort array, 可选）: 字符串先归一化，再逐元素委托 old.endpointPort；回收结果去空、按完整对象去重，为空时不输出。 */ -}}
  {{- $ports := list }}
  {{- $_portsRaw := include "base.get" (list . "ports") }}
  {{- if $_portsRaw }}
    {{- $_portsParsed := $_portsRaw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_portsParsed) "true" }}
      {{- fail "[discovery.endpointSlice] ports: must be array type" }}
    {{- end }}
    {{- range $_port := $_portsParsed }}
      {{- if kindIs "string" $_port }}
        {{- $_portNormalizedRaw := include "definitions.endpointSubset.normalize" (dict "key" "ports" "kind" "port" "value" $_port) | trim }}
        {{- $_portParsed := $_portNormalizedRaw | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $_portParsed) "true" }}
          {{- fail "[discovery.endpointSlice] ports: invalid YAML output from definitions.endpointSubset.normalize" }}
        {{- end }}
        {{- $_port = $_portParsed }}
      {{- end }}
      {{- if not (kindIs "map" $_port) }}
        {{- fail "[discovery.endpointSlice] ports: each item must be object or string type" }}
      {{- end }}
      {{- $_portRendered := include "old.endpointPort" $_port | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_portRendered) "true" }}
        {{- fail "[discovery.endpointSlice] ports: invalid YAML output from old.endpointPort" }}
      {{- end }}
      {{- if $_portRendered }}
        {{- $ports = mustAppend $ports $_portRendered }}
      {{- end }}
    {{- end }}
    {{- $ports = $ports | mustCompact | mustUniq }}
  {{- end }}
  {{- if gt (len $ports) 100 }}
    {{- fail (printf "[discovery.endpointSlice] ports: count %d exceeds maximum 100" (len $ports)) }}
  {{- end }}
  {{- if $ports }}
    {{- include "base.field" (list "ports" $ports "base.slice") }}
  {{- end }}
{{- end }}
