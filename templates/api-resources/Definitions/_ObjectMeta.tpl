{{- /*
  渲染 Kubernetes ObjectMeta 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - annotations (object, 可选): 按资源身份选择 annotations、podAnnotations、jobAnnotations 或 pvcAnnotations，并校验值为 string 类型；PersistentVolumeClaimTemplate 使用 annotations。
    - generateName (string, 可选): 仅在非 PersistentVolumeClaimTemplate、name 为空且 generateName 非空时，按 YAML 标量语义解码后委托 base.rfc 按 RFC1035 校验，并以带引号标量渲染。
    - labels (object, 可选): 默认委托 base.labels 渲染并固定输出；PersistentVolumeClaimTemplate 只渲染显式 labels，不补充 Helm 标签或 name 兜底。
    - name (string, 可选): generateName 未生效且资源不是嵌套模板或 PersistentVolumeClaimTemplate 时，按资源身份委托 base.name 渲染，并以带引号标量输出。
    - namespace (string, 可选): 除嵌套模板、PersistentVolumeClaimTemplate、PersistentVolumeClaim 与集群级资源外，委托 base.namespace 渲染，并以带引号标量输出。

  边界:
    - 只输出 annotations、generateName、labels、name 和 namespace，不包含 metadata 外层键。
    - PersistentVolumeClaimTemplate 仅渲染 annotations 与 labels，name、generateName、namespace 一律省略。
    - _pkind 优先于 _kind 决定资源身份，两个控制字段均只读且不进入输出。
    - 专用注解来源、名称模式和 namespace 排除范围由资源身份决定。

  入参: 上下文 map，可包含以下字段:
    - _pkind / _kind                  (string, 可选)             资源身份控制字段，_pkind 优先
    - annotations                     (object, 可选)  通用资源注解，值必须为 string 类型
    - podAnnotations                  (object, 可选)  PodTemplateSpec 专用注解，值必须为 string 类型
    - jobAnnotations                  (object, 可选)  JobTemplateSpec 专用注解，值必须为 string 类型
    - pvcAnnotations                  (object, 可选)  PersistentVolumeClaim 专用注解，值必须为 string 类型
    - generateName / name / namespace (string, 可选)             标准 ObjectMeta 名称字段
    - labels                          (object, 可选)  用户标签；默认由 base.labels 补齐，PVC 模板仅使用显式标签

  返回值: 可嵌入 metadata 下的 ObjectMeta YAML 字段片段；非法入参中断渲染。

  示例:
    {{- include "definitions.objectMeta" (dict "_kind" "Deployment" "name" "demo") }}
*/ -}}
{{- define "definitions.objectMeta" -}}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[definitions.objectMeta] context: expected map type, got '%v' (kind: %s)" . (kindOf .)) }}
  {{- end }}

  {{- $_pkind := include "base.get" (list . "_pkind") }}
  {{- $_kind := include "base.get" (list . "_kind") }}
  {{- $effectiveKind := coalesce $_pkind $_kind }}
  {{- $isPvcTemplate := eq $effectiveKind "PersistentVolumeClaimTemplate" }}

  {{- /* annotations（object）: 按有效资源身份选择专用或通用注解来源。 */ -}}
  {{- $annotationsPath := "annotations" }}
  {{- if eq $effectiveKind "PodTemplateSpec" }}
    {{- $annotationsPath = "podAnnotations" }}

  {{- else if eq $effectiveKind "JobTemplateSpec" }}
    {{- $annotationsPath = "jobAnnotations" }}

  {{- else if eq $effectiveKind "PersistentVolumeClaim" }}
    {{- $annotationsPath = "pvcAnnotations" }}
  {{- end }}
  {{- $annotations := include "base.get" (list . $annotationsPath) | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $annotations) "true" }}
    {{- fail (printf "[definitions.objectMeta] %s: base.get returned invalid YAML" $annotationsPath) }}
  {{- end }}
  {{- range $key, $value := $annotations }}
    {{- if not (kindIs "string" $value) }}
      {{- fail (printf "[definitions.objectMeta] %s.%s: expected string type, got %s" $annotationsPath $key (kindOf $value)) }}
    {{- end }}
  {{- end }}
  {{- if $annotations }}
    {{- include "base.field" (list "annotations" $annotations "base.map") }}
  {{- end }}

  {{- $_name := include "base.string.normalize" (include "base.get" (list . "name")) }}
  {{- $_generateName := include "base.string.normalize" (include "base.get" (list . "generateName")) }}
  {{- $useGenerateName := and (not $isPvcTemplate) (empty $_name) (not (empty $_generateName)) }}

  {{- /* generateName（string）: 仅在 name 解析为空时按 RFC1035 校验并以带引号标量渲染。 */ -}}
  {{- if $useGenerateName }}
    {{- $generateName := include "base.rfc" (list $_generateName "1035") }}
    {{- include "base.field" (list "generateName" (quote $generateName) "base.rawString") }}
  {{- end }}

  {{- /* labels（object）: PVC 模板只渲染显式 labels；其余资源原样委托 base.labels 并验证其结构化返回值。 */ -}}
  {{- $labels := dict }}
  {{- if $isPvcTemplate }}
    {{- $_labelsParsed := include "base.get" (list . "labels") | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_labelsParsed) "true" }}
      {{- fail "[definitions.objectMeta] labels: base.get returned invalid YAML" }}
    {{- end }}
    {{- if not (kindIs "map" $_labelsParsed) }}
      {{- fail (printf "[definitions.objectMeta] labels: expected map type, got '%s'" (kindOf $_labelsParsed)) }}
    {{- end }}
    {{- $labels = $_labelsParsed }}
  {{- else }}
    {{- $labels = include "base.labels" . | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $labels) "true" }}
      {{- fail "[definitions.objectMeta] labels: base.labels returned invalid YAML" }}
    {{- end }}
  {{- end }}
  {{- range $key, $value := $labels }}
    {{- if not (kindIs "string" $value) }}
      {{- fail (printf "[definitions.objectMeta] labels.%s: expected string type, got %s" $key (kindOf $value)) }}
    {{- end }}
  {{- end }}
  {{- if $labels }}
    {{- include "base.field" (list "labels" $labels "base.map") }}
  {{- end }}

  {{- /* name（string）: 按资源身份委托 base.name，嵌套模板、PVC 模板或 generateName 生效时省略。 */ -}}
  {{- if and (not $useGenerateName) (not (has $effectiveKind (list "PodTemplateSpec" "JobTemplateSpec" "PersistentVolumeClaimTemplate"))) }}
    {{- $nameMode := "name" }}
    {{- if has $effectiveKind (list "ClusterRole" "Role" "ClusterRoleBinding" "RoleBinding") }}
      {{- $nameMode = "rbac" }}

    {{- else if eq $effectiveKind "APIService" }}
      {{- $nameMode = "apiservice" }}
    {{- end }}

    {{- $name := "" }}
    {{- if eq $nameMode "name" }}
      {{- $name = include "base.name" . }}

    {{- else }}
      {{- $name = include "base.name" (list . $nameMode) }}
    {{- end }}
    {{- include "base.field" (list "name" (quote $name) "base.rawString") }}
  {{- end }}

  {{- /* namespace（string）: 除嵌套模板、PVC 模板、PVC 与集群级对象外原样委托 base.namespace。 */ -}}
  {{- if not (has $effectiveKind (list "PodTemplateSpec" "JobTemplateSpec" "PersistentVolumeClaimTemplate" "PersistentVolumeClaim" "ClusterRole" "ClusterRoleBinding")) }}
    {{- $namespace := include "base.namespace" . }}
    {{- include "base.field" (list "namespace" (quote $namespace) "base.rawString") }}
  {{- end }}
{{- end }}
