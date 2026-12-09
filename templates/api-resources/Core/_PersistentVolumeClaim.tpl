{{- /*
  渲染 Kubernetes core/v1 PersistentVolumeClaim。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string, 顶层形态): 固定渲染为 v1；父模板嵌入形态不输出。
    - kind (string, 顶层形态): 固定渲染为 PersistentVolumeClaim；父模板嵌入形态不输出。
    - metadata (ObjectMeta): 顶层形态以扁平 `.` 委托 definitions.objectMeta，按白名单只输出 annotations、generateName、labels、name 与 namespace，注解唯一来源为 annotations；父模板嵌入形态读取嵌套 metadata 并进入 PVC 受限模式，只输出 pvcAnnotations 映射的 annotations、pvcLabels 映射的 labels 与必填 name。
    - spec (PersistentVolumeClaimSpec, 必填): 委托 core.persistentVolumeClaimSpec 渲染并校验非空输出；顶层形态以扁平 `.` 读取字段，父模板嵌入形态读取嵌套 spec。

  边界:
    - 以 _rkind 判定入口：仅 StatefulSet 为父模板嵌入形态；其他值或缺失为顶层形态，不中断；顶层不要求调用方提供 _rkind=PersistentVolumeClaim。
    - 顶层形态在 `.` 上原地写入 _kind 与 _rkind 为 PersistentVolumeClaim 并移除用户 _pkind，随后以同一 `.` 委托 metadata 与 spec 子模板；输入 apiVersion、kind 与 status 不参与输出。
    - 父模板嵌入形态在解析后的 metadata 上注入 _kind=PersistentVolumeClaim 与 _rkind=StatefulSet；metadata 的字段范围与 name 必填由 definitions.objectMeta 的 PVC 受限模式负责。
    - _kind 与 _rkind 为内部私有控制字段，固定按字面键读取，不参与别名识别，且不进入输出。
    - 父模板嵌入形态不输出 apiVersion、kind 或 status。
    - 两种形态的 metadata 返回空内容或非法 YAML 时中断；spec 缺失、为空、非 map 或子模板无有效输出时中断。
    - 顶层形态忽略 pvcAnnotations 与 pvcLabels；不输出 status、文档分隔符或其他资源。

  入参: 可写 map 上下文；顶层形态可直接包含 ObjectMeta 与 PersistentVolumeClaimSpec 字段，父模板嵌入形态包含嵌套 metadata、spec 与内部私有控制键 _rkind。

  返回值: 顶层形态为完整 PersistentVolumeClaim YAML；父模板嵌入形态为 metadata 与 spec 字段片段。

  示例:
    {{- include "core.persistentVolumeClaim" (dict "name" "demo" "accessModes" (list "ReadWriteOnce")) }}
*/ -}}
{{- define "core.persistentVolumeClaim" -}}
  {{- /* _rkind（string, 可选）: 私有控制键，固定按字面键读取且不参与别名识别；StatefulSet 为父模板嵌入形态，其余值或缺失为顶层形态。 */ -}}
  {{- $_rkind := include "base.get" (list . "_rkind" (dict "alias" false)) | trim }}
  {{- $isParent := eq $_rkind "StatefulSet" }}

  {{- /* metadata 与 spec 的数据源：顶层形态为扁平 `.`，父模板嵌入形态为解析后的嵌套 map。 */ -}}
  {{- $metadataCtx := . }}
  {{- $specCtx := . }}

  {{- if $isParent }}
    {{- /* metadata（ObjectMeta）: 恢复嵌套 map，注入 PVC 受限模式所需的资源身份。 */ -}}
    {{- $metadata := include "base.get" (list . "metadata") | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
      {{- fail "[core.persistentVolumeClaim] metadata: must be map type" }}
    {{- end }}
    {{- $_ := set $metadata "_kind" "PersistentVolumeClaim" }}
    {{- $_ := set $metadata "_rkind" $_rkind }}
    {{- $_ := unset $metadata "_pkind" }}
    {{- $metadataCtx = $metadata }}

    {{- /* spec（PersistentVolumeClaimSpec, 必填）: 恢复嵌套 map，缺失或为空时中断。 */ -}}
    {{- $spec := include "base.get" (list . "spec" (dict "required" true)) | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $spec) "true" }}
      {{- fail "[core.persistentVolumeClaim] spec: must be map type" }}
    {{- end }}
    {{- if not $spec }}
      {{- fail "[core.persistentVolumeClaim] spec: required field is missing or empty" }}
    {{- end }}
    {{- $specCtx = $spec }}

  {{- else }}
    {{- /* apiVersion（string）: 顶层 PersistentVolumeClaim 固定使用 core/v1。 */ -}}
    {{- nindent 0 "" -}}apiVersion: "v1"

    {{- /* kind（string）: 顶层资源类型固定为 PersistentVolumeClaim。 */ -}}
    {{- nindent 0 "" -}}kind: "PersistentVolumeClaim"

    {{- /* _kind / _rkind（string）: 顶层扁平上下文原地固定资源身份；_pkind 为用户数据中的兼容键，在此移除。 */ -}}
    {{- $_ := set . "_kind" "PersistentVolumeClaim" -}}
    {{- $_ := set . "_rkind" "PersistentVolumeClaim" -}}
    {{- $_ := unset . "_pkind" -}}
  {{- end }}

  {{- /* metadata（ObjectMeta）: 委托 definitions.objectMeta 渲染；子模板无有效输出或返回非法 YAML 时中断。 */ -}}
  {{- $metadataRendered := include "definitions.objectMeta" $metadataCtx | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadataRendered) "true" }}
    {{- fail "[core.persistentVolumeClaim] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if not $metadataRendered }}
    {{- fail "[core.persistentVolumeClaim] metadata: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadataRendered "base.map") }}

  {{- /* spec（PersistentVolumeClaimSpec, 必填）: 委托 core.persistentVolumeClaimSpec 渲染并校验非空输出。 */ -}}
  {{- $specRendered := include "core.persistentVolumeClaimSpec" $specCtx | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $specRendered) "true" }}
    {{- fail "[core.persistentVolumeClaim] spec: core.persistentVolumeClaimSpec returned invalid YAML" }}
  {{- end }}
  {{- if not $specRendered }}
    {{- fail "[core.persistentVolumeClaim] spec: core.persistentVolumeClaimSpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "spec" $specRendered "base.map") }}
{{- end }}
