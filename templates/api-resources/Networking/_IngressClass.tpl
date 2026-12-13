{{- /*
  渲染 Kubernetes networking.k8s.io/v1 IngressClass 资源。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string, 必填): 固定渲染为 networking.k8s.io/v1。
    - kind (string, 必填): 固定渲染为 IngressClass。
    - metadata (ObjectMeta, 必填): 以当前上下文委托 definitions.objectMeta 渲染；IngressClass 为 cluster-scoped，namespace 由该模板按资源身份省略。
    - spec (IngressClassSpec, 必填): 以当前上下文委托 networking.ingressClassSpec 渲染。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 IngressClass；移除 _pkind，确保 metadata 使用 IngressClass 身份；不输出 status、文档分隔符或其他资源。
    - metadata 与 spec 的字段内容由下层模板收口；当前模板校验子模板输出的解析错误与必填空输出，metadata 另校验 name 存在，最终 map 类型由 base.map 校验。
    - 本层透传上下文，不解析 spec 键、不合并上下文。

  入参: 可写 map 上下文，包含 definitions.objectMeta 与 networking.ingressClassSpec 所需字段。

  返回值: 包含 apiVersion、kind、metadata 与 spec 的 IngressClass YAML 字符串。

  示例:
    {{- include "networking.ingressClass" (dict "name" "demo" "controller" "example.com/ingress-controller") }}
*/ -}}
{{- define "networking.ingressClass" -}}
  {{- $_ := set . "_rkind" "IngressClass" -}}
  {{- $_ := set . "_kind" "IngressClass" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：标识资源使用的版本化 Kubernetes API schema。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "networking.k8s.io/v1"

  {{- /* kind（string）：标识该 REST 资源的类型为 IngressClass。 */ -}}
  {{- nindent 0 "" -}}kind: "IngressClass"

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据；IngressClass 为 cluster-scoped，不输出 namespace。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[networking.ingressClass] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[networking.ingressClass] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- if not (hasKey $metadata "name") }}
    {{- fail "[networking.ingressClass] metadata.name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（IngressClassSpec）：描述控制器与可选参数引用；透传当前上下文委托渲染，空输出时中断。 */ -}}
  {{- $spec := include "networking.ingressClassSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[networking.ingressClass] spec: networking.ingressClassSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $spec }}
    {{- fail "[networking.ingressClass] spec: networking.ingressClassSpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
