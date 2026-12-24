{{- /*
  渲染 CiliumL2AnnouncementPolicy spec 字段片段。

  行为 (按 CRD schema 字段顺序):
    - externalIPs (boolean, 可选): 显式值按小写 true/false 输出。
    - interfaces (string array, 可选): 通告使用的网络接口正则表达式，元素原样输出。
    - loadBalancerIPs (boolean, 可选): 显式值按小写 true/false 输出。
    - nodeSelector (LabelSelector, 可选): 委托 definitions.labelSelector。
    - serviceSelector (LabelSelector, 可选): 委托 definitions.labelSelector。

  边界:
    - 只输出 spec 字段片段，不输出 spec 外层键；无有效字段时输出空字符串。
    - 未知字段忽略；未定义默认值不注入；空集合按未设置省略。
    - 布尔值非法、interfaces 元素不是 string 或 selector 委托失败时中断渲染。
    - 本模板失败消息使用 [cilium.l2AnnouncementPolicySpec] 前缀；委托 base.* 与 definitions.* 时保留其自身前缀。

  入参: CiliumL2AnnouncementPolicy 上下文 map。

  返回值: CiliumL2AnnouncementPolicySpec 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "cilium.l2AnnouncementPolicySpec" (dict "loadBalancerIPs" true "interfaces" (list "^eth[0-9]+$")) }}
*/ -}}
{{- define "cilium.l2AnnouncementPolicySpec" -}}
  {{- /* externalIPs（boolean, 可选）: 是否通告服务的 ExternalIP。 */ -}}
  {{- $externalIPs := include "base.scalar.bool" (include "base.get" (list . "externalIPs") | trim) }}
  {{- if $externalIPs }}
    {{- include "base.field" (list "externalIPs" $externalIPs "base.bool") }}
  {{- end }}

  {{- /* interfaces（string array, 可选）: 通告使用的网络接口正则表达式数组。 */ -}}
  {{- $_interfacesParsed := include "base.get" (list . "interfaces") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_interfacesParsed) "true" }}
    {{- fail "[cilium.l2AnnouncementPolicySpec] interfaces: must be array type" }}
  {{- end }}
  {{- $interfaces := list }}
  {{- range $index, $_interface := $_interfacesParsed }}
    {{- if not (kindIs "string" $_interface) }}
      {{- fail (printf "[cilium.l2AnnouncementPolicySpec] interfaces[%d]: must be string type, got '%s'" $index (kindOf $_interface)) }}
    {{- end }}
    {{- $interfaces = mustAppend $interfaces $_interface }}
  {{- end }}
  {{- if $interfaces }}
    {{- include "base.field" (list "interfaces" $interfaces "base.slice") }}
  {{- end }}

  {{- /* loadBalancerIPs（boolean, 可选）: 是否通告服务的 LoadBalancer IP。 */ -}}
  {{- $loadBalancerIPs := include "base.scalar.bool" (include "base.get" (list . "loadBalancerIPs") | trim) }}
  {{- if $loadBalancerIPs }}
    {{- include "base.field" (list "loadBalancerIPs" $loadBalancerIPs "base.bool") }}
  {{- end }}

  {{- /* nodeSelector（LabelSelector, 可选）: 限定通告节点。 */ -}}
  {{- $_nodeSelectorParsed := include "base.get" (list . "nodeSelector") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_nodeSelectorParsed) "true" }}
    {{- fail "[cilium.l2AnnouncementPolicySpec] nodeSelector: must be object type" }}
  {{- end }}
  {{- if $_nodeSelectorParsed }}
    {{- $_nodeSelector := include "definitions.labelSelector" $_nodeSelectorParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_nodeSelector) "true" }}
      {{- fail "[cilium.l2AnnouncementPolicySpec] nodeSelector: definitions.labelSelector returned invalid YAML" }}
    {{- end }}
    {{- if $_nodeSelector }}
      {{- include "base.field" (list "nodeSelector" $_nodeSelector "base.map") }}
    {{- else }}
      {{- fail "[cilium.l2AnnouncementPolicySpec] nodeSelector: definitions.labelSelector returned empty output" }}
    {{- end }}
  {{- end }}

  {{- /* serviceSelector（LabelSelector, 可选）: 限定通告服务。 */ -}}
  {{- $_serviceSelectorParsed := include "base.get" (list . "serviceSelector") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_serviceSelectorParsed) "true" }}
    {{- fail "[cilium.l2AnnouncementPolicySpec] serviceSelector: must be object type" }}
  {{- end }}
  {{- if $_serviceSelectorParsed }}
    {{- $_serviceSelector := include "definitions.labelSelector" $_serviceSelectorParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_serviceSelector) "true" }}
      {{- fail "[cilium.l2AnnouncementPolicySpec] serviceSelector: definitions.labelSelector returned invalid YAML" }}
    {{- end }}
    {{- if $_serviceSelector }}
      {{- include "base.field" (list "serviceSelector" $_serviceSelector "base.map") }}
    {{- else }}
      {{- fail "[cilium.l2AnnouncementPolicySpec] serviceSelector: definitions.labelSelector returned empty output" }}
    {{- end }}
  {{- end }}
{{- end }}
