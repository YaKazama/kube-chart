{{- /*
  渲染 Cilium cilium.io/v2alpha1 CiliumL2AnnouncementPolicy。

  行为:
    - apiVersion (string): 固定渲染为 cilium.io/v2alpha1。
    - kind (string): 固定渲染为 CiliumL2AnnouncementPolicy。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta 渲染。
    - spec (CiliumL2AnnouncementPolicySpec, 可选): 委托 cilium.l2AnnouncementPolicySpec 渲染，无有效字段时省略。

  边界:
    - 只输出当前 CiliumL2AnnouncementPolicy，不输出 status、namespace、文档分隔符或其他资源。
    - 固定资源身份并将 _kind、_rkind 设置为 CiliumL2AnnouncementPolicy，移除 _pkind；控制键不进入输出。
    - metadata 缺失、为空或委托解析失败时中断渲染。
    - 本模板失败消息使用 [cilium.l2AnnouncementPolicy] 前缀；委托 base.* 与 definitions.* 时保留其自身前缀。

  入参: 可写 map 上下文，metadata 与 spec 字段位于上下文自身。

  返回值: 单个 cilium.io/v2alpha1 CiliumL2AnnouncementPolicy YAML 字符串。

  示例:
    {{- include "cilium.l2AnnouncementPolicy" (dict "name" "example-l2-policy" "loadBalancerIPs" true) }}
*/ -}}
{{- define "cilium.l2AnnouncementPolicy" -}}
  {{- /* _rkind / _kind（string）: 固定资源身份；_pkind 为用户数据中的兼容键，在此移除。 */ -}}
  {{- $_ := set . "_rkind" "CiliumL2AnnouncementPolicy" -}}
  {{- $_ := set . "_kind" "CiliumL2AnnouncementPolicy" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）: 固定使用 cilium.io/v2alpha1。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "cilium.io/v2alpha1"

  {{- /* kind（string）: 固定资源类型为 CiliumL2AnnouncementPolicy。 */ -}}
  {{- nindent 0 "" -}}kind: "CiliumL2AnnouncementPolicy"

  {{- /* metadata（ObjectMeta, 必填）: 委托 definitions.objectMeta 渲染。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[cilium.l2AnnouncementPolicy] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[cilium.l2AnnouncementPolicy] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（CiliumL2AnnouncementPolicySpec, 可选）: 委托 cilium.l2AnnouncementPolicySpec 渲染，无有效字段时省略。 */ -}}
  {{- $spec := include "cilium.l2AnnouncementPolicySpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[cilium.l2AnnouncementPolicy] spec: cilium.l2AnnouncementPolicySpec returned invalid YAML" }}
  {{- end }}
  {{- if $spec }}
    {{- include "base.field" (list "spec" $spec "base.map") }}
  {{- end }}
{{- end }}
