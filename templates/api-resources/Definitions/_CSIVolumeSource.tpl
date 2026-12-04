{{- /*
  渲染 Kubernetes CSIVolumeSource 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - driver               (string, 必填): 经 base.get 必填模式取值并按 YAML 标量语义解码，trim 后判空；非空时以带引号标量输出。
    - fsType               (string, 可选): 空值跳过；非空时大小写不敏感匹配 ext4、xfs、ntfs，归一化为官方小写后输出。
    - nodePublishSecretRef (LocalObjectReference 或 string, 可选): string 形态表示 secret 名称，按 YAML 标量语义解码并 trim 后为空则跳过，非空时组装为 name 上下文；map 形态原样透传；委托 definitions.localObjectReference 渲染，结果为空时跳过。
    - readOnly             (boolean, 可选): 按 YAML 标量语义归一化并 trim 后为空则跳过，其余交 base.bool 校验并输出，显式 false 生效。
    - volumeAttributes     (object, 可选): 非空 map 输出，值必须为 string。

  边界:
    - 只输出当前层字段，不输出 csi 父键、apiVersion 或 kind；无有效内容时为空内容。
    - nodePublishSecretRef 经 base.get 取值，支持同级 <字段>Alias 与数据源优先级；string 形态按 YAML 标量语义解码，map 形态原样透传，其他类型中断。
    - nodePublishSecretRef 的 string 形态解码结果必须为 string，因此 true、false 等名称作为字符串下传。
    - 可选字段为 nil、空字符串或空 map 时不输出对应键；除上述字段以外的入参字段静默忽略；不输出 status。
    - 本模板自身产生的失败消息使用 [definitions.csiVolumeSource] 前缀并带字段名；委托 base.* 与 definitions.localObjectReference 时保留其自身前缀。
    - 委托子模板输出不是合法 YAML 时中断。

  入参: 上下文 map，可包含以下字段:
    - driver               (string, 必填)                        CSI 驱动名称
    - fsType               (string, 可选)                        文件系统类型，取值为 ext4、xfs、ntfs
    - nodePublishSecretRef (LocalObjectReference 或 string, 可选) 发布时引用的 Secret
    - readOnly             (boolean, 可选)                       是否只读挂载
    - volumeAttributes     (object, 可选)                        驱动私有属性，值为 string

  返回值: 可嵌入 Volume.csi 位置的 CSIVolumeSource YAML 字段片段；无有效内容时为空内容。

  示例:
    {{- include "definitions.csiVolumeSource" (dict "driver" "csi.example.com") }}
      // driver: "csi.example.com"
    {{- include "definitions.csiVolumeSource" (dict "driver" "csi.example.com" "fsType" "ext4" "nodePublishSecretRef" "regcred" "readOnly" false "volumeAttributes" (dict "mode" "0777")) }}
      // driver: "csi.example.com"
      // fsType: ext4
      // nodePublishSecretRef:
      //   name: "regcred"
      // readOnly: false
      // volumeAttributes:
      //   mode: "0777"
*/ -}}
{{- define "definitions.csiVolumeSource" -}}

  {{- /* driver（string, 必填）: 经 base.get 与 YAML 标量解码后 trim 判空；非空时以带引号标量输出。 */ -}}
  {{- $driver := include "base.string.normalize" (include "base.get" (list . "driver" (dict "required" true))) | trim }}
  {{- if not $driver }}
    {{- fail "[definitions.csiVolumeSource] driver: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "driver" $driver "quote") }}

  {{- /* fsType（string, 可选）: 空值跳过；非空时大小写不敏感匹配 ext4、xfs、ntfs，归一化为官方小写后输出。 */ -}}
  {{- $fsType := include "base.string.normalize" (include "base.get" (list . "fsType")) | trim }}
  {{- if $fsType }}
    {{- $allows := list "ext4" "xfs" "ntfs" }}
    {{- $fsType = include "base.string.enum" (list $fsType $allows) }}
    {{- include "base.field" (list "fsType" $fsType "base.string" $allows) }}
  {{- end }}

  {{- /* nodePublishSecretRef（LocalObjectReference 或 string, 可选）: 经 base.get 取值并区分 map 与 string；string 形态按 YAML 标量语义解码并 trim 后作为 name 组装上下文，map 形态原样透传；委托子模板结果为空时跳过。 */ -}}
  {{- $_secretRefRaw := include "base.get" (list . "nodePublishSecretRef") | trim }}
  {{- $_secretRef := dict }}
  {{- if $_secretRefRaw }}
    {{- $_secretRefMap := $_secretRefRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_secretRefMap) "true" }}
      {{- $_secretRefArray := $_secretRefRaw | fromYamlArray }}
      {{- if ne (include "base.isFromYamlArrayError" $_secretRefArray) "true" }}
        {{- fail "[definitions.csiVolumeSource] nodePublishSecretRef: must be object or string type, got 'slice'" }}
      {{- end }}
      {{- $_secretRefScalar := include "base.scalar" $_secretRefRaw | fromYaml }}
      {{- if ne $_secretRefScalar.kind "string" }}
        {{- fail (printf "[definitions.csiVolumeSource] nodePublishSecretRef: must be object or string type, got '%s'" $_secretRefScalar.kind) }}
      {{- end }}
      {{- $_secretName := trim $_secretRefScalar.value }}
      {{- if $_secretName }}
        {{- $_secretRef = dict "name" $_secretName }}
      {{- end }}

    {{- else if kindIs "map" $_secretRefMap }}
      {{- $_secretRef = $_secretRefMap }}

    {{- else }}
      {{- fail (printf "[definitions.csiVolumeSource] nodePublishSecretRef: must be object or string type, got '%s'" (kindOf $_secretRefMap)) }}
    {{- end }}
  {{- end }}
  {{- if $_secretRef }}
    {{- $_secretRefRendered := include "definitions.localObjectReference" $_secretRef | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_secretRefRendered) "true" }}
      {{- fail "[definitions.csiVolumeSource] nodePublishSecretRef: definitions.localObjectReference rendered invalid YAML" }}
    {{- end }}
    {{- if $_secretRefRendered }}
      {{- include "base.field" (list "nodePublishSecretRef" $_secretRefRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* readOnly（boolean, 可选）: 按 YAML 标量语义归一化并 trim 后为空则跳过，其余交 base.bool 校验并输出，显式 false 生效。 */ -}}
  {{- $_readOnly := include "base.scalar.bool" (include "base.get" (list . "readOnly") | trim) }}
  {{- if $_readOnly }}
    {{- include "base.field" (list "readOnly" $_readOnly "base.bool") }}
  {{- end }}

  {{- /* volumeAttributes（object, 可选）: 非空 map 输出，值必须为 string。 */ -}}
  {{- $_volumeAttributesRaw := include "base.get" (list . "volumeAttributes") | trim }}
  {{- if $_volumeAttributesRaw }}
    {{- $_volumeAttributes := $_volumeAttributesRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_volumeAttributes) "true" }}
      {{- fail "[definitions.csiVolumeSource] volumeAttributes: must be object type" }}
    {{- end }}
    {{- range $key, $value := $_volumeAttributes }}
      {{- if not (kindIs "string" $value) }}
        {{- fail (printf "[definitions.csiVolumeSource] volumeAttributes.%s: expected string type, got '%s'" $key (kindOf $value)) }}
      {{- end }}
    {{- end }}
    {{- if $_volumeAttributes }}
      {{- include "base.field" (list "volumeAttributes" $_volumeAttributes "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
