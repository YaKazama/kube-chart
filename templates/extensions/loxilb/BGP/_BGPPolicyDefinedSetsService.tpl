{{- /*
  渲染 kube-loxilb bgppolicydefinedsets.loxilb.io/v1 BGPPolicyDefinedSetsService。

  行为:
    - apiVersion (string): 固定渲染为 bgppolicydefinedsets.loxilb.io/v1。
    - kind (string): 固定渲染为 BGPPolicyDefinedSetsService。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta 渲染。
    - spec (BGPPolicyDefinedSetsServiceSpec, 可选): 委托 loxilb.bgpPolicyDefinedSetsServiceSpec 渲染，无有效字段时省略。

  边界:
    - 只输出当前 BGPPolicyDefinedSetsService，不输出 status、文档分隔符或其他资源。
    - 固定资源身份并将 _kind、_rkind 设置为 BGPPolicyDefinedSetsService，移除 _pkind；控制键不进入输出。
    - metadata 缺失、为空或委托解析失败时中断渲染。
    - 本模板失败消息使用 [loxilb.bgpPolicyDefinedSetsService] 前缀；委托 base.* 与 definitions.* 时保留其自身前缀。

  入参: 可写 map 上下文，metadata 与 spec 字段位于上下文自身。

  返回值: 单个 bgppolicydefinedsets.loxilb.io/v1 BGPPolicyDefinedSetsService YAML 字符串。

  示例:
    {{- include "loxilb.bgpPolicyDefinedSetsService" (dict "fullname" "policy-prefix" "name" "ps2") }}
*/ -}}
{{- define "loxilb.bgpPolicyDefinedSetsService" -}}
  {{- $_ := set . "_rkind" "BGPPolicyDefinedSetsService" -}}
  {{- $_ := set . "_kind" "BGPPolicyDefinedSetsService" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）: 固定使用 bgppolicydefinedsets.loxilb.io/v1。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "bgppolicydefinedsets.loxilb.io/v1"

  {{- /* kind（string）: 固定资源类型为 BGPPolicyDefinedSetsService。 */ -}}
  {{- nindent 0 "" -}}kind: "BGPPolicyDefinedSetsService"

  {{- /* metadata（ObjectMeta, 必填）: 委托 definitions.objectMeta 渲染。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[loxilb.bgpPolicyDefinedSetsService] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[loxilb.bgpPolicyDefinedSetsService] metadata: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（BGPPolicyDefinedSetsServiceSpec, 可选）: 委托 loxilb.bgpPolicyDefinedSetsServiceSpec 渲染，无有效字段时省略。 */ -}}
  {{- $spec := include "loxilb.bgpPolicyDefinedSetsServiceSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[loxilb.bgpPolicyDefinedSetsService] spec: loxilb.bgpPolicyDefinedSetsServiceSpec returned invalid YAML" }}
  {{- end }}
  {{- if $spec }}
    {{- include "base.field" (list "spec" $spec "base.map") }}
  {{- end }}
{{- end }}
