{{- /*
  渲染 Gateway API v1.7 ListenerSet 资源。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string, 必填): 固定渲染为 gateway.networking.k8s.io/v1。
    - kind (string, 必填): 固定渲染为 ListenerSet。
    - metadata (ObjectMeta, 必填): 以当前上下文委托 definitions.objectMeta 渲染；ListenerSet 为命名空间级资源，按 metadata 规则输出 namespace。
    - spec (ListenerSetSpec, 必填): 以当前上下文透传委托 gateway-api.infrastructure.listenerSetSpec 渲染，Spec 字段与 metadata 字段同层扁平输入。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 ListenerSet；移除 _pkind，确保 metadata 使用 ListenerSet 身份；不输出 status、文档分隔符或其他资源。
    - metadata 与 spec 的字段内容由下层模板收口；当前模板校验子模板输出的解析错误与必填空输出，最终 map 类型由 base.map 校验。
    - 本层透传上下文，不解析 spec 键、不合并上下文。

  入参: 可写 map 上下文，包含 ObjectMeta 上下文字段与 ListenerSetSpec 字段。

  返回值: 包含 apiVersion、kind、metadata 与 spec 的 ListenerSet YAML 字符串。

  示例:
    {{- include "gateway-api.infrastructure.listenerSet" (dict "name" "edge-listeners" "parentRef" (dict "name" "edge") "listeners" (list (dict "name" "web" "port" 80 "protocol" "HTTP"))) }}
*/ -}}
{{- define "gateway-api.infrastructure.listenerSet" -}}
  {{- /* _rkind / _kind（string）: 固定资源身份；_pkind 为用户数据中的兼容键，委托 metadata 前移除。 */ -}}
  {{- $_ := set . "_kind" "ListenerSet" -}}
  {{- $_ := set . "_rkind" "ListenerSet" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：标识资源使用的版本化 Kubernetes API schema。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "gateway.networking.k8s.io/v1"

  {{- /* kind（string）：标识该 REST 资源的类型为 ListenerSet。 */ -}}
  {{- nindent 0 "" -}}kind: "ListenerSet"

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据；name 必填且非空，ListenerSet 为命名空间级资源。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[gateway-api.infrastructure.listenerSet] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[gateway-api.infrastructure.listenerSet] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（ListenerSetSpec，必填）：透传当前上下文委托渲染，空输出时中断。 */ -}}
  {{- $spec := include "gateway-api.infrastructure.listenerSetSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[gateway-api.infrastructure.listenerSet] spec: gateway-api.infrastructure.listenerSetSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $spec }}
    {{- fail "[gateway-api.infrastructure.listenerSet] spec: gateway-api.infrastructure.listenerSetSpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
