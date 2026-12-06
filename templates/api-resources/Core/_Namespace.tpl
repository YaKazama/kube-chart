{{- /*
  渲染 Kubernetes core/v1 Namespace。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string): 固定渲染为 v1。
    - kind (string): 固定渲染为 Namespace。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta 渲染；名称按 namespace > fullname > name 解析为 name，不传递 namespace。

  边界:
    - 只输出当前 Namespace，不输出 spec、status、文档分隔符或其他资源。
    - 名称按 RFC 1123 DNS Label 校验，最多 63 字符；default 与 kube-* 前缀中断渲染。
    - 三个名称字段均缺失或为空时中断渲染。
    - metadata 的 labels、annotations 等非名称字段原样透传给 definitions.objectMeta。
    - 在根上下文固定 _kind、_rkind 为 Namespace 并移除 _pkind；控制键不进入输出。
    - 不校验 Namespace 是否已存在于集群。

  入参: 可写 map 上下文，包含 name、fullname、namespace 以及可选 labels、annotations 等 metadata 字段。

  返回值: 单个 core/v1 Namespace YAML 字符串。

  示例:
    {{- include "core.namespace" (dict "namespace" "demo") }}
*/ -}}
{{- define "core.namespace" -}}
  {{- /* _rkind / _kind（string）: 固定根上下文资源身份；_pkind 为用户数据中的兼容键，在此移除。 */ -}}
  {{- $_ := set . "_rkind" "Namespace" -}}
  {{- $_ := set . "_kind" "Namespace" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* name / fullname / namespace（string, 可选）: 按 namespace > fullname > name 取首个非空值。 */ -}}
  {{- $_namespace := include "base.string.normalize" (include "base.get" (list . "namespace")) | trim }}
  {{- $_fullname := include "base.string.normalize" (include "base.get" (list . "fullname")) | trim }}
  {{- $_name := include "base.string.normalize" (include "base.get" (list . "name")) | trim }}
  {{- $name := coalesce $_namespace $_fullname $_name }}
  {{- if not $name }}
    {{- fail "[core.namespace] name/fullname/namespace: required field is missing or empty" }}
  {{- end }}

  {{- /* name（string）: 按 RFC1123 DNS Label 校验，并拒绝 default 与 kube-*。 */ -}}
  {{- $name = include "base.rfc" (list $name "1123") }}
  {{- if eq $name "default" }}
    {{- fail "[core.namespace] name: 'default' is reserved for the default namespace" }}
  {{- end }}
  {{- if hasPrefix "kube-" $name }}
    {{- fail (printf "[core.namespace] name: '%s' uses the reserved 'kube-' prefix" $name) }}
  {{- end }}

  {{- /* metadata（ObjectMeta）: 移除名称字段与 namespace，只写入解析后的 name 后委托 definitions.objectMeta；资源身份由根上下文继承。 */ -}}
  {{- $metadataCtx := omit . "name" "nameAlias" "fullname" "fullnameAlias" "namespace" "namespaceAlias" }}
  {{- $_ := set $metadataCtx "name" $name }}
  {{- $metadata := include "definitions.objectMeta" $metadataCtx | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[core.namespace] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if not $metadata }}
    {{- fail "[core.namespace] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}

  {{- /* apiVersion（string）：固定使用 core/v1。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "v1"

  {{- /* kind（string）：固定资源类型为 Namespace。 */ -}}
  {{- nindent 0 "" -}}kind: "Namespace"

  {{- /* metadata（ObjectMeta, 必填）：共享能力已校验，按固定位置输出。 */ -}}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}
{{- end }}
