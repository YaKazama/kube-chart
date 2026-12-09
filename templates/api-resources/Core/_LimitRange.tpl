{{- /*
  渲染 Kubernetes core/v1 LimitRange。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string): 固定渲染为 v1。
    - kind (string): 固定渲染为 LimitRange。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta 渲染；metadata 字段按根上下文提供，名称缺失时中断。
    - spec (LimitRangeSpec, 必填): 透传当前上下文委托 core.limitRangeSpec 渲染，并校验返回值为非空 YAML map。

  边界:
    - 只输出当前 LimitRange，不输出 status、文档分隔符或其他资源。
    - metadata 字段由 definitions.objectMeta 负责；该能力返回非法 YAML 或空输出时中断；根上下文固定 _kind/_rkind 为 LimitRange，并移除用户 _pkind。
    - _kind、_rkind 与 _pkind 为内部私有控制字段，不进入输出。
    - spec 由 core.limitRangeSpec 按其自身契约从扁平上下文读取 limits；该能力返回非法 YAML 或空输出时中断。
    - 不校验 LimitRange 与命名空间或已有资源的关系。

  入参: 可写 map 上下文，可包含以下字段:
    - metadata 字段 (ObjectMeta, 必填) name、fullname、labels、annotations、namespace 等资源元数据
    - limits (LimitRangeItem array, 必填) 限制项列表，由 core.limitRangeSpec 读取

  返回值: 单个 core/v1 LimitRange YAML 字符串。

  示例:
    {{- include "core.limitRange" (dict "name" "demo" "limits" (list (dict "type" "Container"))) }}
*/ -}}
{{- define "core.limitRange" -}}
  {{- /* _rkind / _kind（string）: 固定根上下文资源身份；_pkind 为用户数据中的兼容键，在此移除。 */ -}}
  {{- $_ := set . "_rkind" "LimitRange" -}}
  {{- $_ := set . "_kind" "LimitRange" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）: 顶层 LimitRange 固定使用 core/v1。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "v1"

  {{- /* kind（string）: 顶层资源类型固定为 LimitRange。 */ -}}
  {{- nindent 0 "" -}}kind: "LimitRange"

  {{- /* metadata（ObjectMeta, 必填）: 委托 definitions.objectMeta 渲染；metadata 字段由根上下文提供，名称缺失时中断。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[core.limitRange] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if not $metadata }}
    {{- fail "[core.limitRange] metadata: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（LimitRangeSpec, 必填）: 透传当前上下文委托 core.limitRangeSpec 渲染并校验非空输出。 */ -}}
  {{- $spec := include "core.limitRangeSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[core.limitRange] spec: core.limitRangeSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $spec }}
    {{- fail "[core.limitRange] spec: core.limitRangeSpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
