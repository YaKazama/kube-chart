{{- /*
  渲染 Kubernetes networking.k8s.io/v1 Ingress 资源。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string, 必填): 固定渲染为 networking.k8s.io/v1。
    - kind (string, 必填): 固定渲染为 Ingress。
    - metadata (ObjectMeta, 必填): 以当前上下文委托 definitions.objectMeta 渲染；名称使用默认模式并输出 namespace。
    - spec (IngressSpec, 必填): 以当前上下文委托 networking.ingressSpec 渲染。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 Ingress；移除 _pkind，确保 metadata 使用 Ingress 身份；不输出 status、文档分隔符或其他资源。
    - metadata 与 spec 的字段内容由下层模板收口；当前模板校验子模板输出的解析错误与必填空输出，最终 map 类型由 base.map 校验。
    - 本层透传上下文，不解析 spec 键、不合并上下文。

  入参: 可写 map 上下文，包含 definitions.objectMeta 与 networking.ingressSpec 所需字段。

  返回值: 包含 apiVersion、kind、metadata 与 spec 的 Ingress YAML 字符串。

  示例:
    {{- include "networking.ingress" (dict "name" "demo" "defaultBackend" "service web 80") }}
*/ -}}
{{- define "networking.ingress" -}}
  {{- $_ := set . "_rkind" "Ingress" -}}
  {{- $_ := set . "_kind" "Ingress" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：标识资源使用的版本化 Kubernetes API schema。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "networking.k8s.io/v1"

  {{- /* kind（string）：标识该 REST 资源的类型为 Ingress。 */ -}}
  {{- nindent 0 "" -}}kind: "Ingress"

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据；name 必填且非空。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[networking.ingress] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[networking.ingress] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- if not (hasKey $metadata "name") }}
    {{- fail "[networking.ingress] metadata.name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（IngressSpec）：描述默认后端、规则与 TLS 配置；透传当前上下文委托渲染，空输出时中断。 */ -}}
  {{- $spec := include "networking.ingressSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[networking.ingress] spec: networking.ingressSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $spec }}
    {{- fail "[networking.ingress] spec: networking.ingressSpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
