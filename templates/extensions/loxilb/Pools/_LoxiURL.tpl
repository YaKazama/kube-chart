{{- /*
  渲染 kube-loxilb loxiurl.loxilb.io/v1 LoxiURL。

  行为:
    - apiVersion (string): 固定渲染为 loxiurl.loxilb.io/v1。
    - kind (string): 固定渲染为 LoxiURL。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta 渲染。
    - spec (LoxiURLSpec, 必填): 委托 loxilb.loxiURLSpec 渲染。

  边界:
    - 只输出当前 LoxiURL，不输出 status、文档分隔符或其他资源。
    - 固定资源身份并将 _kind、_rkind 设置为 LoxiURL，移除 _pkind；控制键不进入输出。
    - metadata 或 spec 缺失、为空或委托解析失败时中断渲染。
    - 本模板失败消息使用 [loxilb.loxiURL] 前缀；委托 base.* 与 definitions.* 时保留其自身前缀。

  入参: 可写 map 上下文，metadata 与 spec 字段位于上下文自身。

  返回值: 单个 loxiurl.loxilb.io/v1 LoxiURL YAML 字符串。

  示例:
    {{- include "loxilb.loxiURL" (dict "name" "llb" "loxiURL" "http://10.10.10.1:11111") }}
*/ -}}
{{- define "loxilb.loxiURL" -}}
  {{- $_ := set . "_rkind" "LoxiURL" -}}
  {{- $_ := set . "_kind" "LoxiURL" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）: 固定使用 loxiurl.loxilb.io/v1。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "loxiurl.loxilb.io/v1"

  {{- /* kind（string）: 固定资源类型为 LoxiURL。 */ -}}
  {{- nindent 0 "" -}}kind: "LoxiURL"

  {{- /* metadata（ObjectMeta, 必填）: 委托 definitions.objectMeta 渲染。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[loxilb.loxiURL] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[loxilb.loxiURL] metadata: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（LoxiURLSpec, 必填）: 委托 loxilb.loxiURLSpec 渲染。 */ -}}
  {{- $spec := include "loxilb.loxiURLSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[loxilb.loxiURL] spec: loxilb.loxiURLSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $spec }}
    {{- fail "[loxilb.loxiURL] spec: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
