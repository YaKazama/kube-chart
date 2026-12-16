{{- /*
  渲染 Kubernetes autoscaling/v2 HorizontalPodAutoscaler 资源。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string, 必填): 固定为 autoscaling/v2。
    - kind (string, 必填): 固定为 HorizontalPodAutoscaler。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta，要求包含 name。
    - spec (HorizontalPodAutoscalerSpec, 必填): 委托 autoscaling.horizontalPodAutoscalerSpec。

  边界: 固定资源身份并移除 `_pkind`；不输出 status 或文档分隔符；metadata 缺失 name 或非法、spec 空或非法时中断；未知顶层键忽略。

  入参: 可写 map 上下文，包含 metadata 与 spec 所需字段。

  返回值: HorizontalPodAutoscaler 的 YAML 资源文本。

  示例:
    {{- include "autoscaling.horizontalPodAutoscaler" (dict "name" "demo" "maxReplicas" 3 "scaleTargetRef" "web Deployment") }}
*/ -}}
{{- define "autoscaling.horizontalPodAutoscaler" -}}
  {{- $_ := set . "_rkind" "HorizontalPodAutoscaler" -}}
  {{- $_ := set . "_kind" "HorizontalPodAutoscaler" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：资源 API 版本。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "autoscaling/v2"

  {{- /* kind（string）：资源类型。 */ -}}
  {{- nindent 0 "" -}}kind: "HorizontalPodAutoscaler"

  {{- /* metadata（ObjectMeta）：对象元数据。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[autoscaling.horizontalPodAutoscaler] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[autoscaling.horizontalPodAutoscaler] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- if not (hasKey $metadata "name") }}
    {{- fail "[autoscaling.horizontalPodAutoscaler] metadata.name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（HorizontalPodAutoscalerSpec）：扩缩容规格。 */ -}}
  {{- $spec := include "autoscaling.horizontalPodAutoscalerSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[autoscaling.horizontalPodAutoscaler] spec: autoscaling.horizontalPodAutoscalerSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $spec }}
    {{- fail "[autoscaling.horizontalPodAutoscaler] spec: autoscaling.horizontalPodAutoscalerSpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "spec" $spec "base.map") }}
{{- end }}
