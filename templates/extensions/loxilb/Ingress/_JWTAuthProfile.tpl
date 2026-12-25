{{- /*
  渲染 kube-loxilb jwtauthprofile.loxilb.io/v1 JWTAuthProfile。

  行为:
    - apiVersion (string): 固定渲染为 jwtauthprofile.loxilb.io/v1。
    - kind (string): 固定渲染为 JWTAuthProfile。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta 渲染。
    - spec (JWTAuthProfileSpec, 必填): 委托 loxilb.jwtAuthProfileSpec 渲染。

  边界:
    - 只输出当前 JWTAuthProfile，不输出 status、文档分隔符或其他资源。
    - 固定资源身份并将 _kind、_rkind 设置为 JWTAuthProfile，移除 _pkind；控制键不进入输出。
    - metadata 或 spec 缺失、为空或委托解析失败时中断渲染。
    - 本模板失败消息使用 [loxilb.jwtAuthProfile] 前缀；委托 base.* 与 definitions.* 时保留其自身前缀。

  入参: 可写 map 上下文，metadata 与 spec 字段位于上下文自身。

  返回值: 单个 jwtauthprofile.loxilb.io/v1 JWTAuthProfile YAML 字符串。

  示例:
    {{- include "loxilb.jwtAuthProfile" (dict "name" "example-profile" "issuer" "https://issuer.example.com") }}
*/ -}}
{{- define "loxilb.jwtAuthProfile" -}}
  {{- $_ := set . "_rkind" "JWTAuthProfile" -}}
  {{- $_ := set . "_kind" "JWTAuthProfile" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）: 固定使用 jwtauthprofile.loxilb.io/v1。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "jwtauthprofile.loxilb.io/v1"

  {{- /* kind（string）: 固定资源类型为 JWTAuthProfile。 */ -}}
  {{- nindent 0 "" -}}kind: "JWTAuthProfile"

  {{- /* metadata（ObjectMeta, 必填）: 委托 definitions.objectMeta 渲染。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[loxilb.jwtAuthProfile] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[loxilb.jwtAuthProfile] metadata: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（JWTAuthProfileSpec, 必填）: 委托 loxilb.jwtAuthProfileSpec 渲染。 */ -}}
  {{- $spec := include "loxilb.jwtAuthProfileSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[loxilb.jwtAuthProfile] spec: loxilb.jwtAuthProfileSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $spec }}
    {{- fail "[loxilb.jwtAuthProfile] spec: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
