{{- /*
  渲染 Kubernetes EndpointHints 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - forNodes (ForNode array, 可选): 接受 string 或 map 元素；string 元素归一化为 name map；逐元素委托 definitions.forNode；回收非空结果后按完整对象去重并保留首次顺序；最多 8 项。
    - forZones (ForZone array, 可选): 接受 string 或 map 元素；string 元素归一化为 name map；逐元素委托 definitions.forZone；回收非空结果后按完整对象去重并保留首次顺序；最多 8 项。

  边界:
    - 只输出 forNodes、forZones，不包含 hints 父键。
    - 非 array、非 string/非 map 元素、超过 8 项或子模板输出非法 YAML 时中断。
    - 空数组不输出。
    - 入参必须为原生 map。

  入参: 上下文 map，可包含 forNodes、forZones。

  返回值: EndpointHints YAML 字段片段；无有效内容时为空字符串。

  示例:
    {{- include "definitions.endpointHints" (dict "forNodes" (list "node-a") "forZones" (list (dict "name" "zone-a"))) }}
*/ -}}
{{- define "definitions.endpointHints" -}}
  {{- /* forNodes（ForNode array, 可选）: 逐元素归一化为 map 后委托 definitions.forNode，回收非空结果后去重、最多 8 项。 */ -}}
  {{- $_forNodesParsed := include "base.get" (list . "forNodes") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_forNodesParsed) "true" }}
    {{- fail "[definitions.endpointHints] forNodes: must be array type" }}
  {{- end }}
  {{- $forNodes := list }}
  {{- range $_item := $_forNodesParsed }}
    {{- if kindIs "string" $_item }}
      {{- $_item = dict "name" (trim $_item) }}

    {{- else if not (kindIs "map" $_item) }}
      {{- fail (printf "[definitions.endpointHints] forNodes: each item must be object or string type, got '%s'" (kindOf $_item)) }}
    {{- end }}
    {{- $_rendered := include "definitions.forNode" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[definitions.endpointHints] forNodes: invalid YAML output from definitions.forNode" }}
    {{- end }}
    {{- if $_rendered }}
      {{- $forNodes = mustAppend $forNodes $_rendered }}
    {{- end }}
  {{- end }}
  {{- $forNodes = mustUniq $forNodes }}
  {{- if gt (len $forNodes) 8 }}
    {{- fail (printf "[definitions.endpointHints] forNodes: must contain at most 8 entries, got '%d'" (len $forNodes)) }}
  {{- end }}
  {{- if $forNodes }}
    {{- include "base.field" (list "forNodes" $forNodes "base.slice") }}
  {{- end }}

  {{- /* forZones（ForZone array, 可选）: 逐元素归一化为 map 后委托 definitions.forZone，回收非空结果后去重、最多 8 项。 */ -}}
  {{- $_forZonesParsed := include "base.get" (list . "forZones") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_forZonesParsed) "true" }}
    {{- fail "[definitions.endpointHints] forZones: must be array type" }}
  {{- end }}
  {{- $forZones := list }}
  {{- range $_item := $_forZonesParsed }}
    {{- if kindIs "string" $_item }}
      {{- $_item = dict "name" (trim $_item) }}

    {{- else if not (kindIs "map" $_item) }}
      {{- fail (printf "[definitions.endpointHints] forZones: each item must be object or string type, got '%s'" (kindOf $_item)) }}
    {{- end }}
    {{- $_rendered := include "definitions.forZone" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[definitions.endpointHints] forZones: invalid YAML output from definitions.forZone" }}
    {{- end }}
    {{- if $_rendered }}
      {{- $forZones = mustAppend $forZones $_rendered }}
    {{- end }}
  {{- end }}
  {{- $forZones = mustUniq $forZones }}
  {{- if gt (len $forZones) 8 }}
    {{- fail (printf "[definitions.endpointHints] forZones: must contain at most 8 entries, got '%d'" (len $forZones)) }}
  {{- end }}
  {{- if $forZones }}
    {{- include "base.field" (list "forZones" $forZones "base.slice") }}
  {{- end }}
{{- end }}
