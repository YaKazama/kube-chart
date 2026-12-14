{{- /*
  渲染 Kubernetes NetworkPolicyPeer 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - ipBlock (IPBlock, 可选): 非空 map 委托 definitions.ipBlock 渲染。
    - namespaceSelector (LabelSelector, 可选): 空 map 直接渲染 {}，非空 map 委托 definitions.labelSelector 渲染。
    - podSelector (LabelSelector, 可选): 同上。

  边界:
    - 只输出 ipBlock、namespaceSelector、podSelector，不包含 peer 父键。
    - 三者全缺时中断；ipBlock 与任一 selector 同时存在时中断。
    - selector 取值只接受 map；传入字符串或其他标量时中断。
    - 除三字段及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - ipBlock           (IPBlock, 可选)       IP 网段来源
    - namespaceSelector (LabelSelector, 可选)  命名空间选择器
    - podSelector       (LabelSelector, 可选)  Pod 选择器

  返回值: 可嵌入 to / from 元素的 NetworkPolicyPeer YAML 字段片段。

  示例:
    {{- include "definitions.networkPolicyPeer" (dict "ipBlock" (dict "cidr" "10.0.0.0/8")) }}
    {{- include "definitions.networkPolicyPeer" (dict "namespaceSelector" (dict) "podSelector" (dict "matchLabels" (dict "app" "web"))) }}
*/ -}}
{{- define "definitions.networkPolicyPeer" -}}
  {{- $_ipBlockRaw := include "base.get" (list . "ipBlock") | trim }}
  {{- $_namespaceSelectorRaw := include "base.get" (list . "namespaceSelector") | trim }}
  {{- $_podSelectorRaw := include "base.get" (list . "podSelector") | trim }}

  {{- if and (not $_ipBlockRaw) (not $_namespaceSelectorRaw) (not $_podSelectorRaw) }}
    {{- fail "[definitions.networkPolicyPeer] fields: at least one of ipBlock, namespaceSelector or podSelector is required" }}
  {{- end }}
  {{- if and $_ipBlockRaw (or $_namespaceSelectorRaw $_podSelectorRaw) }}
    {{- fail "[definitions.networkPolicyPeer] ipBlock: mutually exclusive with namespaceSelector and podSelector" }}
  {{- end }}

  {{- /* ipBlock（IPBlock, 可选）: 非空 map 恢复后委托 definitions.ipBlock，输出为空时中断。 */ -}}
  {{- if $_ipBlockRaw }}
    {{- $_ipBlockParsed := $_ipBlockRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_ipBlockParsed) "true" }}
      {{- fail "[definitions.networkPolicyPeer] ipBlock: must be map type" }}
    {{- end }}
    {{- $_rendered := include "definitions.ipBlock" $_ipBlockParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[definitions.networkPolicyPeer] ipBlock: definitions.ipBlock returned invalid YAML" }}
    {{- end }}
    {{- if $_rendered }}
      {{- include "base.field" (list "ipBlock" $_rendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* namespaceSelector（LabelSelector, 可选）: 空 map 直接渲染 {}，非空 map 委托 definitions.labelSelector；缺失时不输出。 */ -}}
  {{- if $_namespaceSelectorRaw }}
    {{- $namespaceSelector := dict }}
    {{- $_selector := fromYaml $_namespaceSelectorRaw }}
    {{- if eq (include "base.isFromYamlError" $_selector) "true" }}
      {{- fail "[definitions.networkPolicyPeer] namespaceSelector: must be map type" }}
    {{- end }}
    {{- if $_selector }}
      {{- $namespaceSelector = include "definitions.labelSelector" $_selector | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $namespaceSelector) "true" }}
        {{- fail "[definitions.networkPolicyPeer] namespaceSelector: definitions.labelSelector returned invalid YAML" }}
      {{- end }}
      {{- if not $namespaceSelector }}
        {{- fail "[definitions.networkPolicyPeer] namespaceSelector: definitions.labelSelector returned empty output" }}
      {{- end }}
    {{- end }}
    {{- include "base.field" (list "namespaceSelector" $namespaceSelector "base.map") }}
  {{- end }}

  {{- /* podSelector（LabelSelector, 可选）: 空 map 直接渲染 {}，非空 map 委托 definitions.labelSelector；缺失时不输出。 */ -}}
  {{- if $_podSelectorRaw }}
    {{- $podSelector := dict }}
    {{- $_selector := fromYaml $_podSelectorRaw }}
    {{- if eq (include "base.isFromYamlError" $_selector) "true" }}
      {{- fail "[definitions.networkPolicyPeer] podSelector: must be map type" }}
    {{- end }}
    {{- if $_selector }}
      {{- $podSelector = include "definitions.labelSelector" $_selector | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $podSelector) "true" }}
        {{- fail "[definitions.networkPolicyPeer] podSelector: definitions.labelSelector returned invalid YAML" }}
      {{- end }}
      {{- if not $podSelector }}
        {{- fail "[definitions.networkPolicyPeer] podSelector: definitions.labelSelector returned empty output" }}
      {{- end }}
    {{- end }}
    {{- include "base.field" (list "podSelector" $podSelector "base.map") }}
  {{- end }}
{{- end }}
