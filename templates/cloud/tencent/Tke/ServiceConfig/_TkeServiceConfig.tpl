{{- /*
  渲染腾讯云 TKE cloud.tencent.com/v1alpha1 的 TkeServiceConfig 资源。

  行为 (按 API 字段顺序):
    - apiVersion (string, 必填): 固定渲染为 cloud.tencent.com/v1alpha1。
    - kind (string, 必填): 固定渲染为 TkeServiceConfig。
    - metadata (ObjectMeta, 必填): 以当前上下文委托 definitions.objectMeta 渲染；TkeServiceConfig 为命名空间级资源，按 metadata 规则输出 namespace；缺少可用名称时中断。
    - spec (TkeServiceConfigSpec, 必填): 以当前上下文透传委托 tencent.tke.serviceConfig.tkeServiceConfigSpec 渲染；`l7Listeners` 与 `l4Listeners` 与 metadata 字段同层扁平输入。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 TkeServiceConfig；移除 _pkind，确保 metadata 使用 TkeServiceConfig 身份；不输出 status、文档分隔符或其他资源。
    - 不读取 metadata 或 spec 嵌套包装键；未定义字段静默忽略。
    - metadata 与 spec 的字段内容由下层模板收口；当前模板校验子模板输出的解析错误与必填空输出，最终 map 类型由 base.map 校验。
    - 本层透传上下文，不解析 spec 键、不合并上下文。

  入参: 可写 map 上下文，包含 definitions.objectMeta 所需字段与 l7Listeners 或 l4Listeners。

  返回值: 包含 apiVersion、kind、metadata 与 spec 的 TkeServiceConfig YAML 字符串。

  示例:
    {{- include "tencent.tke.serviceConfig.tkeServiceConfig" (dict "name" "example-config" "namespace" "default" "l7Listeners" (list (dict "protocol" "HTTP" "port" 80 "domains" (list (dict "domain" "" "rules" (list (dict "url" "/"))))))) }}
*/ -}}
{{- define "tencent.tke.serviceConfig.tkeServiceConfig" -}}
  {{- /* _rkind / _kind（string）: 固定资源身份；_pkind 为用户数据中的兼容键，委托 metadata 前移除。 */ -}}
  {{- $_ := set . "_kind" "TkeServiceConfig" -}}
  {{- $_ := set . "_rkind" "TkeServiceConfig" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：固定使用 cloud.tencent.com/v1alpha1，置于资源最前。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "cloud.tencent.com/v1alpha1"

  {{- /* kind（string）：固定资源类型为 TkeServiceConfig，紧随 apiVersion。 */ -}}
  {{- nindent 0 "" -}}kind: "TkeServiceConfig"

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据；命名空间级资源，name 必填且非空。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[tencent.tke.serviceConfig.tkeServiceConfig] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[tencent.tke.serviceConfig.tkeServiceConfig] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- if not (hasKey $metadata "name") }}
    {{- fail "[tencent.tke.serviceConfig.tkeServiceConfig] metadata.name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（TkeServiceConfigSpec，必填）：透传当前上下文委托渲染，空输出时中断。 */ -}}
  {{- $spec := include "tencent.tke.serviceConfig.tkeServiceConfigSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[tencent.tke.serviceConfig.tkeServiceConfig] spec: tencent.tke.serviceConfig.tkeServiceConfigSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $spec }}
    {{- fail "[tencent.tke.serviceConfig.tkeServiceConfig] spec: tencent.tke.serviceConfig.tkeServiceConfigSpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
