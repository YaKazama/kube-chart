{{- /*
  渲染 Kubernetes core/v1 Endpoints。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string): 固定渲染为 v1。
    - kind (string): 固定渲染为 Endpoints。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta 渲染；metadata.name 必须与 Service 资源同名，该说明仅作注释，不做校验。
    - subsets (EndpointSubset array, 可选): 从顶层上下文读取；每个 subset 委托 definitions.endpointSubset；回收结果去空、去重并保持首次出现顺序。

  边界:
    - 只输出当前 Endpoints，不输出 status、文档分隔符或其他资源。
    - subsets 缺失、为 null 或空数组时不输出；非数组或元素非对象时中断。
    - metadata 的 name、labels、annotations 与 namespace 规则由 definitions.objectMeta 负责；该能力返回非法 YAML 或空输出时中断。
    - 子模板返回非法 YAML 时中断。
    - 除 subsets 及其同级别名以外的入参字段由 metadata 或下游模板消费；未知字段静默忽略。

  入参: 可写 map 上下文，包含 name/fullname/namespace、labels/annotations 以及可选 subsets；metadata 数据源优先级由 base.get 决定。

  返回值: 单个 core/v1 Endpoints YAML 字符串。

  示例:
    {{- include "core.endpoints" (dict "name" "demo" "subsets" (list (dict "addresses" (list "10.0.0.1") "ports" (list "80/TCP#http")))) }}
*/ -}}
{{- define "core.endpoints" -}}
  {{- /* _rkind / _kind（string）: 固定资源身份；_pkind 为用户数据中的兼容键，委托 metadata 前移除。 */ -}}
  {{- $_ := set . "_rkind" "Endpoints" -}}
  {{- $_ := set . "_kind" "Endpoints" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：固定使用 core/v1。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "v1"

  {{- /* kind（string）：固定资源类型为 Endpoints。 */ -}}
  {{- nindent 0 "" -}}kind: "Endpoints"

  {{- /* metadata（ObjectMeta, 必填）: 取值并委托 definitions.objectMeta；name 必须与 Service 同名，仅作说明，不做校验。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[core.endpoints] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if not $metadata }}
    {{- fail "[core.endpoints] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* subsets（EndpointSubset array, 可选）: 取值并从顶层上下文逐 subset 委托 definitions.endpointSubset；回收结果去空、去重。 */ -}}
  {{- $subsets := list }}
  {{- $_subsetsRaw := include "base.get" (list . "subsets") }}
  {{- if $_subsetsRaw }}
    {{- $_parsed := $_subsetsRaw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_parsed) "true" }}
      {{- fail "[core.endpoints] subsets: must be array type" }}
    {{- end }}
    {{- range $_subset := $_parsed }}
      {{- if not (kindIs "map" $_subset) }}
        {{- fail "[core.endpoints] subsets: each item must be object type" }}
      {{- end }}
      {{- $_rendered := include "definitions.endpointSubset" $_subset | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail "[core.endpoints] subsets: invalid YAML output from definitions.endpointSubset" }}
      {{- end }}
      {{- if $_rendered }}
        {{- $subsets = mustAppend $subsets $_rendered }}
      {{- end }}
    {{- end }}
    {{- $subsets = $subsets | mustCompact | mustUniq }}
  {{- end }}

  {{- /* subsets（EndpointSubset array, 可选）：非空时按 base.slice 输出。 */ -}}
  {{- if $subsets }}
    {{- include "base.field" (list "subsets" $subsets "base.slice") }}
  {{- end }}
{{- end }}
