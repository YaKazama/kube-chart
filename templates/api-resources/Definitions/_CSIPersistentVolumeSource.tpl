{{- /*
  渲染 Kubernetes CSIPersistentVolumeSource 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - controllerExpandSecretRef  (SecretReference, 可选): 非空 map 委托 definitions.secretReference 渲染。
    - controllerPublishSecretRef (SecretReference, 可选): 同上。
    - driver                     (string, 必填): 解码后 trim 判空，以带引号标量输出。
    - fsType                     (string, 可选): 解码后 trim；空值跳过，非空时大小写不敏感匹配 ext4、xfs、ntfs 并输出官方小写。
    - nodeExpandSecretRef        (SecretReference, 可选): 同 controllerExpandSecretRef。
    - nodePublishSecretRef       (SecretReference, 可选): 同上。
    - nodeStageSecretRef         (SecretReference, 可选): 同上。
    - readOnly                   (boolean, 可选): 大小写不敏感归一化为小写布尔值；空值、null、空字符串或仅空白字符串跳过，显式 false 输出。
    - volumeAttributes           (object, 可选): 非空 map 输出，值必须为 string。
    - volumeHandle               (string, 必填): 解码后 trim 判空，以带引号标量输出。

  边界:
    - 只输出当前层字段，不输出 csi 父键、apiVersion 或 kind；无有效内容时为空内容。
    - 入参是字段 map；除上述字段外的入参字段静默忽略；base.get 默认开启别名识别。
    - 每个 *SecretRef 只接受 map；非 map 或缺少 name 时中断；委托 definitions.secretReference 渲染。
    - 本模板自身产生的失败消息使用 [definitions.csiPersistentVolumeSource] 前缀并带字段名；委托 base.*、definitions.secretReference 时保留其自身前缀。

  入参: CSIPersistentVolumeSource 字段 map，可包含以下字段:
    - controllerExpandSecretRef  (SecretReference, 可选)
    - controllerPublishSecretRef (SecretReference, 可选)
    - driver                     (string, 必填) CSI 驱动名称
    - fsType                     (string, 可选) 文件系统类型，取值为 ext4、xfs、ntfs
    - nodeExpandSecretRef        (SecretReference, 可选)
    - nodePublishSecretRef       (SecretReference, 可选)
    - nodeStageSecretRef         (SecretReference, 可选)
    - readOnly                   (boolean, 可选) 是否只读
    - volumeAttributes           (object, 可选) 驱动私有属性，值为 string
    - volumeHandle               (string, 必填) CSI 卷句柄

  返回值: 可嵌入 PersistentVolumeSpec.csi 位置的 CSIPersistentVolumeSource YAML 字段片段。

  示例:
    {{- include "definitions.csiPersistentVolumeSource" (dict "driver" "csi.example.com" "volumeHandle" "vol-1") }}
      // driver: "csi.example.com"
      // volumeHandle: "vol-1"
*/ -}}
{{- define "definitions.csiPersistentVolumeSource" -}}
  {{- /* controllerExpandSecretRef（SecretReference, 可选）: 非空 map 委托 definitions.secretReference，结果非空时输出。 */ -}}
  {{- $_controllerExpandSecretRefRaw := include "definitions.csiPersistentVolumeSource.secretRef" (list . "controllerExpandSecretRef") | trim }}
  {{- if $_controllerExpandSecretRefRaw }}
    {{- $_controllerExpandSecretRefData := $_controllerExpandSecretRefRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_controllerExpandSecretRefData) "true" }}
      {{- fail "[definitions.csiPersistentVolumeSource] controllerExpandSecretRef: definitions.csiPersistentVolumeSource.secretRef returned invalid YAML" }}
    {{- end }}
    {{- if $_controllerExpandSecretRefData }}
      {{- include "base.field" (list "controllerExpandSecretRef" $_controllerExpandSecretRefData "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* controllerPublishSecretRef（SecretReference, 可选）: 同上。 */ -}}
  {{- $_controllerPublishSecretRefRaw := include "definitions.csiPersistentVolumeSource.secretRef" (list . "controllerPublishSecretRef") | trim }}
  {{- if $_controllerPublishSecretRefRaw }}
    {{- $_controllerPublishSecretRefData := $_controllerPublishSecretRefRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_controllerPublishSecretRefData) "true" }}
      {{- fail "[definitions.csiPersistentVolumeSource] controllerPublishSecretRef: definitions.csiPersistentVolumeSource.secretRef returned invalid YAML" }}
    {{- end }}
    {{- if $_controllerPublishSecretRefData }}
      {{- include "base.field" (list "controllerPublishSecretRef" $_controllerPublishSecretRefData "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* driver（string, 必填）: 解码后 trim 判空，以带引号标量输出。 */ -}}
  {{- $driver := include "base.string.normalize" (include "base.get" (list . "driver" (dict "required" true))) | trim }}
  {{- if not $driver }}
    {{- fail "[definitions.csiPersistentVolumeSource] driver: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "driver" $driver "quote") }}

  {{- /* fsType（string, 可选）: 解码后 trim；空值跳过，非空时大小写不敏感匹配 ext4、xfs、ntfs 并输出官方小写。 */ -}}
  {{- $fsType := include "base.string.normalize" (include "base.get" (list . "fsType")) | trim }}
  {{- if $fsType }}
    {{- $allows := list "ext4" "xfs" "ntfs" }}
    {{- $fsType = include "base.string.enum" (list $fsType $allows) }}
    {{- include "base.field" (list "fsType" $fsType "base.string" $allows) }}
  {{- end }}

  {{- /* nodeExpandSecretRef（SecretReference, 可选）: 同上。 */ -}}
  {{- $_nodeExpandSecretRefRaw := include "definitions.csiPersistentVolumeSource.secretRef" (list . "nodeExpandSecretRef") | trim }}
  {{- if $_nodeExpandSecretRefRaw }}
    {{- $_nodeExpandSecretRefData := $_nodeExpandSecretRefRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_nodeExpandSecretRefData) "true" }}
      {{- fail "[definitions.csiPersistentVolumeSource] nodeExpandSecretRef: definitions.csiPersistentVolumeSource.secretRef returned invalid YAML" }}
    {{- end }}
    {{- if $_nodeExpandSecretRefData }}
      {{- include "base.field" (list "nodeExpandSecretRef" $_nodeExpandSecretRefData "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* nodePublishSecretRef（SecretReference, 可选）: 同上。 */ -}}
  {{- $_nodePublishSecretRefRaw := include "definitions.csiPersistentVolumeSource.secretRef" (list . "nodePublishSecretRef") | trim }}
  {{- if $_nodePublishSecretRefRaw }}
    {{- $_nodePublishSecretRefData := $_nodePublishSecretRefRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_nodePublishSecretRefData) "true" }}
      {{- fail "[definitions.csiPersistentVolumeSource] nodePublishSecretRef: definitions.csiPersistentVolumeSource.secretRef returned invalid YAML" }}
    {{- end }}
    {{- if $_nodePublishSecretRefData }}
      {{- include "base.field" (list "nodePublishSecretRef" $_nodePublishSecretRefData "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* nodeStageSecretRef（SecretReference, 可选）: 同上。 */ -}}
  {{- $_nodeStageSecretRefRaw := include "definitions.csiPersistentVolumeSource.secretRef" (list . "nodeStageSecretRef") | trim }}
  {{- if $_nodeStageSecretRefRaw }}
    {{- $_nodeStageSecretRefData := $_nodeStageSecretRefRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_nodeStageSecretRefData) "true" }}
      {{- fail "[definitions.csiPersistentVolumeSource] nodeStageSecretRef: definitions.csiPersistentVolumeSource.secretRef returned invalid YAML" }}
    {{- end }}
    {{- if $_nodeStageSecretRefData }}
      {{- include "base.field" (list "nodeStageSecretRef" $_nodeStageSecretRefData "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* readOnly（boolean, 可选）: 大小写不敏感归一化为小写布尔值，空值跳过，显式 false 生效。 */ -}}
  {{- $readOnly := include "base.scalar.bool" (include "base.get" (list . "readOnly") | trim) }}
  {{- if $readOnly }}
    {{- include "base.field" (list "readOnly" $readOnly "base.bool") }}
  {{- end }}

  {{- /* volumeAttributes（object, 可选）: 非空 map 输出，值必须为 string。 */ -}}
  {{- $_volumeAttributes := include "base.get" (list . "volumeAttributes") | trim | fromYaml }}
  {{- if $_volumeAttributes }}
    {{- if eq (include "base.isFromYamlError" $_volumeAttributes) "true" }}
      {{- fail "[definitions.csiPersistentVolumeSource] volumeAttributes: must be object type" }}
    {{- end }}
    {{- range $key, $value := $_volumeAttributes }}
      {{- if not (kindIs "string" $value) }}
        {{- fail (printf "[definitions.csiPersistentVolumeSource] volumeAttributes.%s: expected string type, got '%s'" $key (kindOf $value)) }}
      {{- end }}
    {{- end }}
    {{- include "base.field" (list "volumeAttributes" $_volumeAttributes "base.map") }}
  {{- end }}

  {{- /* volumeHandle（string, 必填）: 解码后 trim 判空，以带引号标量输出。 */ -}}
  {{- $volumeHandle := include "base.string.normalize" (include "base.get" (list . "volumeHandle" (dict "required" true))) | trim }}
  {{- if not $volumeHandle }}
    {{- fail "[definitions.csiPersistentVolumeSource] volumeHandle: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "volumeHandle" $volumeHandle "quote") }}
{{- end }}

{{- /*
  处理 CSIPersistentVolumeSource 的单个 SecretReference 字段数据。

  行为:
    - 入参为 list [上下文 map, 字段名]。
    - 经 base.get 取值并 trim 后直接 fromYaml；空输入解析为空 map 时返回空字符串。
    - 非空 map 交 definitions.secretReference；非 map 或缺少 name 时由 definitions.secretReference 中断；结果非空时返回其 YAML 文本。

  边界:
    - 只处理单个秘密引用字段数据，不调用 base.field，不输出字段，不输出父级键。
    - 委托 definitions.secretReference 时保留其自身前缀。

  入参: list [上下文 map, 字段名]。

  返回值: SecretReference 字段数据 YAML 文本；字段为空时为空字符串。
*/ -}}
{{- define "definitions.csiPersistentVolumeSource.secretRef" -}}
  {{- $field := index . 1 }}
  {{- $_parsed := include "base.get" (list (index . 0) $field) | trim | fromYaml }}
  {{- if $_parsed }}
    {{- $raw := include "definitions.secretReference" $_parsed }}
    {{- $_rendered := $raw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[definitions.csiPersistentVolumeSource] %s: definitions.secretReference returned invalid YAML" $field) }}
    {{- end }}
    {{- if $_rendered }}
      {{- $raw }}
    {{- end }}
  {{- end }}
{{- end }}
