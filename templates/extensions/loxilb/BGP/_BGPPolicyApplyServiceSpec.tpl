{{- /*
  渲染 BGPPolicyApplyService spec 字段片段。

  行为 (按 CRD schema 字段顺序):
    - ipAddress (string, 可选): Applied policy IP 地址，非空时输出。
    - policyType (string, 可选): 策略应用方向，非空时输出。
    - policies (string array, 可选): 策略名称列表，逐项校验为 string，空时省略。
    - routeAction (string, 可选): 路由动作，非空时输出。

  边界: 只输出 spec 字段片段，不输出 spec 外层键；无有效字段时输出空字符串；非数组或元素类型非法时中断渲染。

  入参: BGPPolicyApplyService 上下文 map。

  返回值: BGPPolicyApplyServiceSpec 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "loxilb.bgpPolicyApplyServiceSpec" (dict "ipAddress" "10.10.10.254" "policyType" "import" "policies" (list "poltest6")) }}
*/ -}}
{{- define "loxilb.bgpPolicyApplyServiceSpec" -}}
  {{- /* ipAddress（string, 可选）: Applied policy IP 地址。 */ -}}
  {{- $ipAddress := include "base.string.normalize" (include "base.get" (list . "ipAddress")) | trim }}
  {{- if $ipAddress }}
    {{- include "base.field" (list "ipAddress" $ipAddress "quote") }}
  {{- end }}

  {{- /* policyType（string, 可选）: 策略应用方向。 */ -}}
  {{- $policyType := include "base.string.normalize" (include "base.get" (list . "policyType")) | trim }}
  {{- if $policyType }}
    {{- include "base.field" (list "policyType" $policyType "quote") }}
  {{- end }}

  {{- /* policies（string array, 可选）: 策略名称列表。 */ -}}
  {{- $_policiesParsed := include "base.get" (list . "policies") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_policiesParsed) "true" }}
    {{- fail "[loxilb.bgpPolicyApplyServiceSpec] policies: must be array type" }}
  {{- end }}
  {{- $policies := list }}
  {{- range $index, $_item := $_policiesParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[loxilb.bgpPolicyApplyServiceSpec] policies[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $_itemTrimmed := trim $_item }}
    {{- if $_itemTrimmed }}
      {{- $policies = mustAppend $policies $_itemTrimmed }}
    {{- end }}
  {{- end }}
  {{- if $policies }}
    {{- include "base.field" (list "policies" $policies "base.slice") }}
  {{- end }}

  {{- /* routeAction（string, 可选）: 路由动作。 */ -}}
  {{- $routeAction := include "base.string.normalize" (include "base.get" (list . "routeAction")) | trim }}
  {{- if $routeAction }}
    {{- include "base.field" (list "routeAction" $routeAction "quote") }}
  {{- end }}
{{- end }}
