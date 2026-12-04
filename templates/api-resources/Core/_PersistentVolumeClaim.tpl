{{- /*
  渲染 Kubernetes core/v1 PersistentVolumeClaim。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string, 顶层形态输出): 顶层形态固定渲染为 v1；父模板嵌入形态不输出。
    - kind (string, 顶层形态输出): 顶层形态固定渲染为 PersistentVolumeClaim；父模板嵌入形态不输出。
    - metadata (ObjectMeta, 可选): 委托 definitions.objectMeta 渲染；父模板嵌入形态进入 PVC 受限模式，只输出 pvcAnnotations 映射的 annotations、labels 与必填 name；顶层形态进入全字段模式，完整透传原生 metadata 并将 pvcAnnotations 输出为 annotations。
    - spec (PersistentVolumeClaimSpec, 必填): 委托 core.persistentVolumeClaimSpec 渲染并校验非空输出。

  边界:
    - 以 _kind 判定入口：仅 StatefulSetSpec 为父模板嵌入形态；其他值或缺失为顶层形态，不中断；顶层不要求调用方提供 _kind=PersistentVolumeClaim。
    - _pkind 不参与入口判定，仅作为 definitions.objectMeta 的父级身份控制键；父模板嵌入形态注入 _kind=PersistentVolumeClaim 与 _pkind=StatefulSetSpec，顶层形态注入 _kind=PersistentVolumeClaim 并移除 _pkind。
    - _kind 与 _pkind 为内部私有控制字段，固定按字面键读取，不参与别名识别。
    - 父模板嵌入形态不输出 apiVersion、kind 或 status；metadata 的字段范围与 name 必填由 definitions.objectMeta 的 PVC 受限模式负责。
    - 顶层形态忽略输入 apiVersion、kind，固定输出 v1 与 PersistentVolumeClaim；metadata 无有效输出时省略。
    - spec 缺失、为空、非 map 或子模板无有效输出时中断。
    - 不输出 status、文档分隔符或其他资源。

  入参: 原生 map 上下文，可包含内部私有控制键 _kind 以及 metadata、spec；顶层形态可包含 apiVersion、kind。

  返回值: 顶层形态为完整 PersistentVolumeClaim YAML；父模板嵌入形态为 metadata 与 spec 字段片段。

  示例:
    {{- include "core.persistentVolumeClaim" (dict "_kind" "PersistentVolumeClaim" "metadata" (dict "name" "demo") "spec" (dict "accessModes" (list "ReadWriteOnce"))) }}
*/ -}}
{{- define "core.persistentVolumeClaim" -}}
  {{- /* _kind（string, 可选）: 私有控制键，固定按字面键读取且不参与别名识别；StatefulSetSpec 为父模板嵌入形态，其余值或缺失为顶层形态。 */ -}}
  {{- $isParent := eq (include "base.get" (list . "_kind" (dict "alias" false)) | trim) "StatefulSetSpec" }}

  {{- if not $isParent }}
    {{- /* apiVersion（string）: 顶层 PersistentVolumeClaim 固定使用 core/v1。 */ -}}
    {{- nindent 0 "" -}}apiVersion: "v1"

    {{- /* kind（string）: 顶层资源类型固定为 PersistentVolumeClaim。 */ -}}
    {{- nindent 0 "" -}}kind: "PersistentVolumeClaim"
  {{- end }}

  {{- /* metadata（ObjectMeta）: 恢复原生 map；父模板注入 _kind=PersistentVolumeClaim、_pkind=StatefulSetSpec，顶层注入 _kind=PersistentVolumeClaim 并移除 _pkind。 */ -}}
  {{- $metadata := include "base.get" (list . "metadata") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[core.persistentVolumeClaim] metadata: must be map type" }}
  {{- end }}
  {{- $_ := set $metadata "_kind" "PersistentVolumeClaim" }}
  {{- if $isParent }}
    {{- $_ := set $metadata "_pkind" "StatefulSetSpec" }}
  {{- else }}
    {{- $_ := unset $metadata "_pkind" }}
  {{- end }}

  {{- $metadataRendered := include "definitions.objectMeta" $metadata | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadataRendered) "true" }}
    {{- fail "[core.persistentVolumeClaim] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if $metadataRendered }}
    {{- include "base.field" (list "metadata" $metadataRendered "base.map") }}
  {{- else if $isParent }}
    {{- fail "[core.persistentVolumeClaim] metadata: required field is missing or empty" }}
  {{- end }}

  {{- /* spec（PersistentVolumeClaimSpec）: 必填，委托 core.persistentVolumeClaimSpec 渲染并校验非空输出。 */ -}}
  {{- $spec := include "base.get" (list . "spec" (dict "required" true)) | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $spec) "true" }}
    {{- fail "[core.persistentVolumeClaim] spec: must be map type" }}
  {{- end }}
  {{- if not $spec }}
    {{- fail "[core.persistentVolumeClaim] spec: required field is missing or empty" }}
  {{- end }}
  {{- $specRendered := include "core.persistentVolumeClaimSpec" $spec | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $specRendered) "true" }}
    {{- fail "[core.persistentVolumeClaim] spec: core.persistentVolumeClaimSpec returned invalid YAML" }}
  {{- end }}
  {{- if not $specRendered }}
    {{- fail "[core.persistentVolumeClaim] spec: core.persistentVolumeClaimSpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "spec" $specRendered "base.map") }}
{{- end }}
