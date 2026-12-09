{{- /*
  渲染 Kubernetes core/v1 Service。

  行为 (按 K8s API 规范字段顺序，apiVersion/kind 置前):
    - apiVersion (string): 固定渲染为 v1。
    - kind (string): 固定渲染为 Service。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta 渲染，并校验返回值为非空 YAML map。
    - spec (ServiceSpec, 必填): 委托 core.serviceSpec 渲染，并校验返回值为非空 YAML map。

  边界:
    - 只输出当前 Service，不输出 status、文档分隔符或其他资源。
    - 固定资源身份并将 _kind、_rkind 设置为 Service，移除 _pkind；控制键不进入输出。
    - 入口先把非空 .Context.service 覆盖合并进 .Context 副本，.Context 缺失或非 map 时按直传形态使用上下文自身。
    - 合并只写回 .Context 的深拷贝；.Context.service 存在但不是 map 时中断渲染。
    - 本模板自身产生的失败消息使用 [core.service] 前缀并带字段名；委托 base.* 与 definitions.* 时保留其自身前缀。

  入参: 可写 map 上下文，服务字段位于上下文自身或 .Context，可由 .Context.service 覆盖。

  返回值: 单个 core/v1 Service YAML 字符串。

  示例:
    {{- include "core.service" (dict "name" "demo" "port" 80) }}
    {{- include "core.service" (dict "Context" (dict "name" "demo" "service" (dict "port" 80))) }}
*/ -}}
{{- define "core.service" -}}
  {{- /* _rkind / _kind（string）: 固定资源身份；_pkind 为用户数据中的兼容键，委托 metadata 前移除。 */ -}}
  {{- $_ := set . "_rkind" "Service" -}}
  {{- $_ := set . "_kind" "Service" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：固定使用 core/v1，置于资源最前。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "v1"

  {{- /* kind（string）：固定资源类型为 Service，紧随 apiVersion。 */ -}}
  {{- nindent 0 "" -}}kind: "Service"

  {{- /* 入口归一化: 非空 .Context.service 覆盖合并进 .Context 深拷贝；缺失、为空或 .Context 非 map 时不做处理。 */ -}}
  {{- $_context := get . "Context" -}}
  {{- if kindIs "map" $_context -}}
    {{- $_service := include "base.get" (list $_context "service") | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_service) "true" -}}
      {{- fail "[core.service] Context.service: must be map type" -}}
    {{- end -}}
    {{- if $_service -}}
      {{- $_ = set . "Context" (mustMergeOverwrite (mustDeepCopy $_context) $_service) -}}
    {{- end -}}
  {{- end -}}

  {{- /* metadata（ObjectMeta, 必填）: 委托 definitions.objectMeta 渲染并校验非空 map，字段级失败由下层收口。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml -}}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[core.service] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[core.service] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（ServiceSpec, 必填）: 委托 core.serviceSpec 渲染并校验非空 map，空输出与解析失败均中断。 */ -}}
  {{- $spec := include "core.serviceSpec" . | fromYaml -}}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[core.service] spec: core.serviceSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $spec }}
    {{- fail "[core.service] spec: core.serviceSpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
