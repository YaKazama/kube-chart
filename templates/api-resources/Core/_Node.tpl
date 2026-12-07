{{- /*
  渲染 Kubernetes core/v1 Node。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string, 必填): 固定渲染为 v1。
    - kind (string, 必填): 固定渲染为 Node。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta 渲染并移除 namespace。
    - spec (NodeSpec, 必填): 透传当前上下文委托 core.nodeSpec 渲染。

  边界:
    - 只输出当前 Node，不输出 status、文档分隔符或其他资源。
    - 固定资源身份并将 _kind 与 _rkind 设置为 Node；移除 _pkind，确保 metadata 使用 Node 身份。
    - metadata 与 spec 的依赖返回非法 YAML 或空对象时中断渲染。
    - core.nodeSpec 仅作为名称依赖，本模板不创建该子模板。

  入参: 可写 map 上下文，包含 definitions.objectMeta 与 core.nodeSpec 所需字段。

  返回值: 包含 apiVersion、kind、metadata 与 spec 的 Node YAML 字符串。

  示例:
    {{- include "core.node" . }}
*/ -}}
{{- define "core.node" -}}
  {{- /* _rkind / _kind（string）: 固定根上下文资源身份；_pkind 为用户数据中的兼容键，在此移除。 */ -}}
  {{- $_ := set . "_rkind" "Node" -}}
  {{- $_ := set . "_kind" "Node" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：标识资源使用的版本化 Kubernetes API schema。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "v1"

  {{- /* kind（string）：标识该 REST 资源的类型为 Node。 */ -}}
  {{- nindent 0 "" -}}kind: "Node"

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据；Node 为 cluster-scoped，省略 namespace。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[core.node] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[core.node] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- $metadata = omit $metadata "namespace" }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（NodeSpec）：描述 Node 行为；透传当前上下文委托渲染，空输出时中断。 */ -}}
  {{- $spec := include "core.nodeSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[core.node] spec: core.nodeSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $spec }}
    {{- fail "[core.node] spec: core.nodeSpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
