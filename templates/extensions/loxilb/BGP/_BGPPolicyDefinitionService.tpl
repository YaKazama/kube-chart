{{- /*
  渲染 kube-loxilb bgppolicydefinition.loxilb.io/v1 BGPPolicyDefinitionService。

  行为:
    - apiVersion (string): 固定渲染为 bgppolicydefinition.loxilb.io/v1。
    - kind (string): 固定渲染为 BGPPolicyDefinitionService。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta 渲染。
    - spec (BGPPolicyDefinitionServiceSpec, 可选): 委托 loxilb.bgpPolicyDefinitionServiceSpec 渲染，无有效字段时省略。

  边界:
    - 只输出当前 BGPPolicyDefinitionService，不输出 status、文档分隔符或其他资源。
    - 固定资源身份并将 _kind、_rkind 设置为 BGPPolicyDefinitionService，移除 _pkind；控制键不进入输出。
    - metadata 缺失、为空或委托解析失败时中断渲染。
    - 本模板失败消息使用 [loxilb.bgpPolicyDefinitionService] 前缀；委托 base.* 与 definitions.* 时保留其自身前缀。

  入参: 可写 map 上下文，metadata 与 spec 字段位于上下文自身。

  返回值: 单个 bgppolicydefinition.loxilb.io/v1 BGPPolicyDefinitionService YAML 字符串。

  示例:
    {{- include "loxilb.bgpPolicyDefinitionService" (dict "fullname" "my-custom-resource" "name" "poltest") }}
*/ -}}
{{- define "loxilb.bgpPolicyDefinitionService" -}}
  {{- $_ := set . "_rkind" "BGPPolicyDefinitionService" -}}
  {{- $_ := set . "_kind" "BGPPolicyDefinitionService" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）: 固定使用 bgppolicydefinition.loxilb.io/v1。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "bgppolicydefinition.loxilb.io/v1"

  {{- /* kind（string）: 固定资源类型为 BGPPolicyDefinitionService。 */ -}}
  {{- nindent 0 "" -}}kind: "BGPPolicyDefinitionService"

  {{- /* metadata（ObjectMeta, 必填）: 委托 definitions.objectMeta 渲染。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[loxilb.bgpPolicyDefinitionService] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[loxilb.bgpPolicyDefinitionService] metadata: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（BGPPolicyDefinitionServiceSpec, 可选）: 委托 loxilb.bgpPolicyDefinitionServiceSpec 渲染，无有效字段时省略。 */ -}}
  {{- $spec := include "loxilb.bgpPolicyDefinitionServiceSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[loxilb.bgpPolicyDefinitionService] spec: loxilb.bgpPolicyDefinitionServiceSpec returned invalid YAML" }}
  {{- end }}
  {{- if $spec }}
    {{- include "base.field" (list "spec" $spec "base.map") }}
  {{- end }}
{{- end }}
