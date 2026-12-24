{{- /*
  渲染 CiliumBGPClusterConfig spec 字段片段。

  行为 (按 CRD schema 字段顺序):
    - bgpInstances (CiliumBGPInstance array, 必填): 1–16 项，元素可为原生对象或抽象 string，逐元素委托 cilium.definitions.bgpInstance。
    - nodeSelector (LabelSelector, 可选): 委托 definitions.labelSelector。

  边界:
    - 只输出 spec 字段片段，不输出 spec 外层键。
    - bgpInstances 缺失、为空、超过 16 项、元素类型非法或下游解析失败时中断渲染。
    - 本模板失败消息使用 [cilium.bgpClusterConfigSpec] 前缀；委托 base.* 与 definitions.* 时保留其自身前缀。

  入参: CiliumBGPClusterConfig 上下文 map。

  返回值: CiliumBGPClusterConfigSpec 的 YAML 字段片段。

  示例:
    {{- include "cilium.bgpClusterConfigSpec" (dict "bgpInstances" (list (dict "name" "instance-0"))) }}
*/ -}}
{{- define "cilium.bgpClusterConfigSpec" -}}
  {{- /* bgpInstances（CiliumBGPInstance array, 必填）: BGP 实例数组，1–16 项。 */ -}}
  {{- $_bgpInstancesParsed := include "base.get" (list . "bgpInstances" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_bgpInstancesParsed) "true" }}
    {{- fail "[cilium.bgpClusterConfigSpec] bgpInstances: must be array type" }}
  {{- end }}
  {{- $bgpInstances := list }}
  {{- range $index, $_instance := $_bgpInstancesParsed }}
    {{- if not (or (kindIs "map" $_instance) (kindIs "string" $_instance)) }}
      {{- fail (printf "[cilium.bgpClusterConfigSpec] bgpInstances[%d]: must be object or string type, got '%s'" $index (kindOf $_instance)) }}
    {{- end }}
    {{- $_instanceParsed := include "cilium.definitions.bgpInstance" $_instance | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_instanceParsed) "true" }}
      {{- fail (printf "[cilium.bgpClusterConfigSpec] bgpInstances[%d]: cilium.definitions.bgpInstance returned invalid YAML" $index) }}
    {{- end }}
    {{- if empty $_instanceParsed }}
      {{- fail (printf "[cilium.bgpClusterConfigSpec] bgpInstances[%d]: cilium.definitions.bgpInstance returned empty output" $index) }}
    {{- end }}
    {{- $bgpInstances = mustAppend $bgpInstances $_instanceParsed }}
  {{- end }}
  {{- if gt (len $bgpInstances) 16 }}
    {{- fail (printf "[cilium.bgpClusterConfigSpec] bgpInstances: expected at most 16 entries, got %d" (len $bgpInstances)) }}
  {{- end }}
  {{- include "base.field" (list "bgpInstances" $bgpInstances "base.slice") }}

  {{- /* nodeSelector（LabelSelector, 可选）: 限定应用实例的节点。 */ -}}
  {{- $_nodeSelectorParsed := include "base.get" (list . "nodeSelector") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_nodeSelectorParsed) "true" }}
    {{- fail "[cilium.bgpClusterConfigSpec] nodeSelector: must be object type" }}
  {{- end }}
  {{- if $_nodeSelectorParsed }}
    {{- $_nodeSelector := include "definitions.labelSelector" $_nodeSelectorParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_nodeSelector) "true" }}
      {{- fail "[cilium.bgpClusterConfigSpec] nodeSelector: definitions.labelSelector returned invalid YAML" }}
    {{- end }}
    {{- if $_nodeSelector }}
      {{- include "base.field" (list "nodeSelector" $_nodeSelector "base.map") }}
    {{- else }}
      {{- fail "[cilium.bgpClusterConfigSpec] nodeSelector: definitions.labelSelector returned empty output" }}
    {{- end }}
  {{- end }}
{{- end }}
