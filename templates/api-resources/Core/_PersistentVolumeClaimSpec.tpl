{{- /*
  渲染 Kubernetes PersistentVolumeClaimSpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - accessModes (string array, 可选): 元素必须为 string，去除首尾空白后大小写不敏感归一化为官方枚举值；空数组不输出。
    - dataSource (TypedLocalObjectReference, 可选): 非空 map 委托 definitions.typedLocalObjectReference 渲染。
    - dataSourceRef (TypedObjectReference, 可选): 非空 map 委托 definitions.typedObjectReference 渲染。
    - resources (VolumeResourceRequirements, 可选): 非空 map 委托 definitions.volumeResourceRequirements 渲染。
    - selector (LabelSelector, 可选): 非空 map 委托 definitions.labelSelector 渲染。
    - storageClassName (string, 可选): 按 YAML 标量语义解码并去除首尾空白后非空时以带引号标量输出。
    - volumeAttributesClassName (string, 可选): 同 storageClassName。
    - volumeMode (string, 可选): 按 YAML 标量语义解码并去除首尾空白后大小写不敏感归一化为官方枚举值并输出。
    - volumeName (string, 可选): 同 storageClassName。

  边界:
    - 所有字段可选；全部无有效输出时本模板输出空内容，不输出 spec 父键、status、apiVersion 或 kind。
    - 只识别上述九个规范键；其他入参字段静默忽略。
    - 子结构的字段范围、校验与失败由对应 Definitions 模板负责；本模板只做取值、类型门禁、空值省略与委托。
    - 本模板自身产生的失败消息使用 [core.persistentVolumeClaimSpec] 前缀；委托 base.* 与子模板时保留其自身前缀。

  入参: 上下文 map，可包含以下字段:
    - accessModes               (string array, 可选)
    - dataSource                (TypedLocalObjectReference, 可选)
    - dataSourceRef             (TypedObjectReference, 可选)
    - resources                 (VolumeResourceRequirements, 可选)
    - selector                  (LabelSelector, 可选)
    - storageClassName          (string, 可选)
    - volumeAttributesClassName (string, 可选)
    - volumeMode                (string, 可选)
    - volumeName                (string, 可选)

  返回值: 可嵌入 spec 下的 PersistentVolumeClaimSpec YAML 字段片段；无有效内容时为空。

  示例:
    {{- include "core.persistentVolumeClaimSpec" (dict "accessModes" (list "ReadWriteOnce")) }}
      // accessModes:
      // - ReadWriteOnce
*/ -}}
{{- define "core.persistentVolumeClaimSpec" -}}
  {{- /* accessModes（string array, 可选）: 逐项校验 string 类型并归一化为官方枚举，按输入顺序输出；空数组不输出。 */ -}}
  {{- $accessModesAllows := list "ReadWriteOnce" "ReadOnlyMany" "ReadWriteMany" "ReadWriteOncePod" }}
  {{- $_accessModes := include "base.get" (list . "accessModes") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_accessModes) "true" }}
    {{- fail "[core.persistentVolumeClaimSpec] accessModes: must be array type" }}
  {{- end }}
  {{- $accessModes := list }}
  {{- range $_index, $_mode := $_accessModes }}
    {{- if not (kindIs "string" $_mode) }}
      {{- fail (printf "[core.persistentVolumeClaimSpec] accessModes[%d]: must be string type" $_index) }}
    {{- end }}
    {{- $accessModes = mustAppend $accessModes (include "base.string.enum" (list (trim $_mode) $accessModesAllows)) }}
  {{- end }}
  {{- if $accessModes }}
    {{- include "base.field" (list "accessModes" $accessModes "base.slice") }}
  {{- end }}

  {{- /* dataSource（TypedLocalObjectReference, 可选）: 非空 map 委托 definitions.typedLocalObjectReference 渲染。 */ -}}
  {{- $dataSource := include "base.get" (list . "dataSource") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $dataSource) "true" }}
    {{- fail "[core.persistentVolumeClaimSpec] dataSource: must be map type" }}
  {{- end }}
  {{- if $dataSource }}
    {{- $_dataSourceRendered := include "definitions.typedLocalObjectReference" $dataSource | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_dataSourceRendered) "true" }}
      {{- fail "[core.persistentVolumeClaimSpec] dataSource: definitions.typedLocalObjectReference returned invalid YAML" }}
    {{- end }}
    {{- if $_dataSourceRendered }}
      {{- include "base.field" (list "dataSource" $_dataSourceRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* dataSourceRef（TypedObjectReference, 可选）: 非空 map 委托 definitions.typedObjectReference 渲染。 */ -}}
  {{- $dataSourceRef := include "base.get" (list . "dataSourceRef") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $dataSourceRef) "true" }}
    {{- fail "[core.persistentVolumeClaimSpec] dataSourceRef: must be map type" }}
  {{- end }}
  {{- if $dataSourceRef }}
    {{- $_dataSourceRefRendered := include "definitions.typedObjectReference" $dataSourceRef | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_dataSourceRefRendered) "true" }}
      {{- fail "[core.persistentVolumeClaimSpec] dataSourceRef: definitions.typedObjectReference returned invalid YAML" }}
    {{- end }}
    {{- if $_dataSourceRefRendered }}
      {{- include "base.field" (list "dataSourceRef" $_dataSourceRefRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* resources（VolumeResourceRequirements, 可选）: 非空 map 委托 definitions.volumeResourceRequirements 渲染。 */ -}}
  {{- $resources := include "base.get" (list . "resources") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $resources) "true" }}
    {{- fail "[core.persistentVolumeClaimSpec] resources: must be map type" }}
  {{- end }}
  {{- if $resources }}
    {{- $_resourcesRendered := include "definitions.volumeResourceRequirements" $resources | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_resourcesRendered) "true" }}
      {{- fail "[core.persistentVolumeClaimSpec] resources: definitions.volumeResourceRequirements returned invalid YAML" }}
    {{- end }}
    {{- if $_resourcesRendered }}
      {{- include "base.field" (list "resources" $_resourcesRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* selector（LabelSelector, 可选）: 非空 map 委托 definitions.labelSelector 渲染。 */ -}}
  {{- $selector := include "base.get" (list . "selector") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $selector) "true" }}
    {{- fail "[core.persistentVolumeClaimSpec] selector: must be map type" }}
  {{- end }}
  {{- if $selector }}
    {{- $_selectorRendered := include "definitions.labelSelector" $selector | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_selectorRendered) "true" }}
      {{- fail "[core.persistentVolumeClaimSpec] selector: definitions.labelSelector returned invalid YAML" }}
    {{- end }}
    {{- if $_selectorRendered }}
      {{- include "base.field" (list "selector" $_selectorRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* storageClassName（string, 可选）: 按 YAML 标量语义解码并去除首尾空白，非空时以带引号标量输出。 */ -}}
  {{- $storageClassName := include "base.string.normalize" (include "base.get" (list . "storageClassName")) | trim }}
  {{- if $storageClassName }}
    {{- include "base.field" (list "storageClassName" (quote $storageClassName) "base.rawString") }}
  {{- end }}

  {{- /* volumeAttributesClassName（string, 可选）: 按 YAML 标量语义解码并去除首尾空白，非空时以带引号标量输出。 */ -}}
  {{- $volumeAttributesClassName := include "base.string.normalize" (include "base.get" (list . "volumeAttributesClassName")) | trim }}
  {{- if $volumeAttributesClassName }}
    {{- include "base.field" (list "volumeAttributesClassName" (quote $volumeAttributesClassName) "base.rawString") }}
  {{- end }}

  {{- /* volumeMode（string, 可选）: 按 YAML 标量语义解码并去除首尾空白，大小写不敏感归一化为官方枚举值后输出。 */ -}}
  {{- $volumeMode := include "base.string.normalize" (include "base.get" (list . "volumeMode")) | trim }}
  {{- if $volumeMode }}
    {{- $volumeModeAllows := list "Filesystem" "Block" }}
    {{- $volumeMode = include "base.string.enum" (list $volumeMode $volumeModeAllows) }}
    {{- include "base.field" (list "volumeMode" $volumeMode "base.string" $volumeModeAllows) }}
  {{- end }}

  {{- /* volumeName（string, 可选）: 按 YAML 标量语义解码并去除首尾空白，非空时以带引号标量输出。 */ -}}
  {{- $volumeName := include "base.string.normalize" (include "base.get" (list . "volumeName")) | trim }}
  {{- if $volumeName }}
    {{- include "base.field" (list "volumeName" (quote $volumeName) "base.rawString") }}
  {{- end }}
{{- end }}
