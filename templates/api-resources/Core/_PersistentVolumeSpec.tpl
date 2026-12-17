{{- /*
  渲染 Kubernetes PersistentVolumeSpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - accessModes                   (string array, 必填): 元素必须为 string，去除首尾空白后大小写不敏感归一化为官方枚举值；按输入顺序输出。
    - capacity                      (object, 必填): 只支持 storage 键；storage 按存储类 Quantity 规则校验并归一化，其他资源键中断。
    - claimRef                      (ObjectReference 或 string, 可选): 非空 map 直接使用；string 按 `[apiVersion][:kind][:namespace][/name][<comma|space>uid][<comma|space>resourceVersion][<comma|space>fieldPath]` 解析为字段 map；结果非空时委托 definitions.objectReference 渲染。
    - csi                           (CSIPersistentVolumeSource, 可选): 只接受原生 map；string 输入中断并提示只支持原生 map。
    - fc                            (FCVolumeSource 或 string, 可选): map 直接渲染；string 由本模板解析为字段 map 后交 definitions.fcVolumeSource。
    - hostPath                      (HostPathVolumeSource 或 string, 可选): map 直接渲染；string 由本模板解析为字段 map 后交 definitions.hostPathVolumeSource。
    - iscsi                         (ISCSIPersistentVolumeSource 或 string, 可选): map 直接渲染；string 由本模板解析为字段 map 后交 definitions.iscsiPersistentVolumeSource。
    - local                         (LocalVolumeSource 或 string, 可选): 仅当 volumeMode 为 Filesystem 时渲染；缺省按 API 默认值 Filesystem 处理；map 直接渲染，`<path> [fsType]` 简写由本模板解析后交 definitions.localVolumeSource。
    - mountOptions                  (string array, 可选): 逐项去除首尾空白，仅输出非空项；仅当 csi、iscsi 或 nfs 至少一项生效时输出。
    - nfs                           (NFSVolumeSource 或 string, 可选): map 直接渲染；string 由本模板解析为字段 map 后交 definitions.nfsVolumeSource。
    - nodeAffinity                  (VolumeNodeAffinity, 可选): 非空 map 委托 definitions.volumeNodeAffinity 渲染；只处理 required。
    - persistentVolumeReclaimPolicy (string, 可选): 大小写不敏感归一化为官方枚举值后输出。
    - storageClassName              (string, 可选): 去除首尾空白后非空时以带引号标量输出。
    - volumeAttributesClassName     (string, 可选): 同 storageClassName。
    - volumeMode                    (string, 可选): 大小写不敏感归一化为官方枚举值后输出。

  边界:
    - 字段均从与 core.persistentVolume 相同的 `.` 顶层读取；map 与 string 两种卷源形态按同一契约渲染。
    - 卷源 string 简写由本模板解析为字段 map，Definitions 子模板只渲染 map；csi 不支持 string。
    - 只识别上述字段；其他字段（含 Deprecated 字段）静默忽略；不输出 apiVersion、kind、metadata、spec 父键或 status。
    - 多个卷源同时出现时全部渲染，不做互斥取舍；互斥由 values schema 承担。
    - 本模板自身产生的失败消息使用 [core.persistentVolumeSpec] 前缀并带字段路径；委托 base.*、definitions.* 时保留其自身前缀。

  入参: 上下文 map，可包含上述字段。

  返回值: 可嵌入 spec 下的 PersistentVolumeSpec YAML 字段片段。

  示例:
    {{- include "core.persistentVolumeSpec" (dict "capacity" (dict "storage" "10Gi") "accessModes" (list "ReadWriteOnce") "nfs" "server.example.com /data") }}
*/ -}}
{{- define "core.persistentVolumeSpec" -}}
  {{- /* 前置取值: mountOptions 的生效条件依赖 csi/iscsi/nfs，local 的生效条件依赖 volumeMode；先归一化 volumeMode 并读取三个卷源原文。 */ -}}
  {{- $volumeModeAllows := list "Filesystem" "Block" }}
  {{- $volumeMode := include "base.string.normalize" (include "base.get" (list . "volumeMode")) | trim }}
  {{- if $volumeMode }}
    {{- $volumeMode = include "base.string.enum" (list $volumeMode $volumeModeAllows) }}
  {{- end }}
  {{- $csiRaw := include "base.get" (list . "csi") | trim }}
  {{- $iscsiRaw := include "base.get" (list . "iscsi") | trim }}
  {{- $nfsRaw := include "base.get" (list . "nfs") | trim }}
  {{- $mountOptionsEnabled := or (ne $csiRaw "") (ne $iscsiRaw "") (ne $nfsRaw "") }}
  {{- $localEnabled := or (eq $volumeMode "") (eq $volumeMode "Filesystem") }}

  {{- /* accessModes（string array, 必填）: 逐项校验 string 类型并归一化为官方枚举，按输入顺序输出；空数组中断。 */ -}}
  {{- $accessModesAllows := list "ReadWriteOnce" "ReadOnlyMany" "ReadWriteMany" "ReadWriteOncePod" }}
  {{- $_accessModes := include "base.get" (list . "accessModes" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_accessModes) "true" }}
    {{- fail "[core.persistentVolumeSpec] accessModes: must be array type" }}
  {{- end }}
  {{- $accessModes := list }}
  {{- range $_index, $_mode := $_accessModes }}
    {{- if not (kindIs "string" $_mode) }}
      {{- fail (printf "[core.persistentVolumeSpec] accessModes[%d]: must be string type" $_index) }}
    {{- end }}
    {{- $accessModes = mustAppend $accessModes (include "base.string.enum" (list (trim $_mode) $accessModesAllows)) }}
  {{- end }}
  {{- if not $accessModes }}
    {{- fail "[core.persistentVolumeSpec] accessModes: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "accessModes" $accessModes "base.slice") }}

  {{- /* capacity（object, 必填）: 只允许 storage 键；非 storage 键中断，storage 按存储类 Quantity 归一化后输出。 */ -}}
  {{- $capacity := include "base.get" (list . "capacity" (dict "required" true)) | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $capacity) "true" }}
    {{- fail "[core.persistentVolumeSpec] capacity: must be object type" }}
  {{- end }}
  {{- if not $capacity }}
    {{- fail "[core.persistentVolumeSpec] capacity: required field is missing or empty" }}
  {{- end }}
  {{- range $key, $_value := $capacity }}
    {{- if ne $key "storage" }}
      {{- fail (printf "[core.persistentVolumeSpec] capacity.%s: unsupported resource key, only 'storage' is allowed" $key) }}
    {{- end }}
  {{- end }}
  {{- if not (hasKey $capacity "storage") }}
    {{- fail "[core.persistentVolumeSpec] capacity.storage: required field is missing or empty" }}
  {{- end }}
  {{- $capacityNormalized := dict "storage" (include "base.quantity" (list (toString (index $capacity "storage")) "storage")) }}
  {{- include "base.field" (list "capacity" $capacityNormalized "base.map") }}

  {{- /* claimRef（ObjectReference 或 string, 可选）: map 直接使用；string 按 `[apiVersion][:kind][:namespace][/name][<comma|space>uid][<comma|space>resourceVersion][<comma|space>fieldPath]` 解析为字段 map；结果非空时委托 definitions.objectReference 渲染。 */ -}}
  {{- $_claimRefRaw := include "base.get" (list . "claimRef") | trim }}
  {{- $claimRef := dict }}
  {{- if $_claimRefRaw }}
    {{- $_claimRefParsed := $_claimRefRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_claimRefParsed) "true" }}
      {{- $_claimRefArray := $_claimRefRaw | fromYamlArray }}
      {{- if ne (include "base.isFromYamlArrayError" $_claimRefArray) "true" }}
        {{- fail "[core.persistentVolumeSpec] claimRef: must be object or string type, got 'slice'" }}
      {{- end }}
      {{- $_claimRefScalar := include "base.scalar" $_claimRefRaw | fromYaml }}
      {{- if ne $_claimRefScalar.kind "string" }}
        {{- fail (printf "[core.persistentVolumeSpec] claimRef: must be object or string type, got '%s'" $_claimRefScalar.kind) }}
      {{- end }}
      {{- $_claimRefText := trim $_claimRefScalar.value }}
      {{- $_claimRefSource := printf "x target(%s)" $_claimRefText }}
      {{- $const := include "base.env" "" | fromYaml }}
      {{- if not (mustRegexMatch $const.K8S.ENDPOINT_ADDRESS $_claimRefSource) }}
        {{- fail (printf "[core.persistentVolumeSpec] claimRef: '%s' does not match '[apiVersion][:kind][:namespace][/name][<comma|space>uid][<comma|space>resourceVersion][<comma|space>fieldPath]'" $_claimRefText) }}
      {{- end }}
      {{- range $_index, $_key := list "apiVersion" "kind" "namespace" "name" "uid" "resourceVersion" "fieldPath" }}
        {{- $_value := mustRegexReplaceAll $const.K8S.ENDPOINT_ADDRESS $_claimRefSource (printf "${%d}" (add $_index 4)) | trim }}
        {{- if $_value }}
          {{- $_ := set $claimRef $_key $_value }}
        {{- end }}
      {{- end }}
    {{- else }}
      {{- $claimRef = $_claimRefParsed }}
    {{- end }}
  {{- end }}
  {{- if $claimRef }}
    {{- $_claimRefRendered := include "definitions.objectReference" $claimRef | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_claimRefRendered) "true" }}
      {{- fail "[core.persistentVolumeSpec] claimRef: definitions.objectReference returned invalid YAML" }}
    {{- end }}
    {{- if $_claimRefRendered }}
      {{- include "base.field" (list "claimRef" $_claimRefRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* csi（CSIPersistentVolumeSource, 可选）: 只接受 map；string 中断并提示只支持原生 map。 */ -}}
  {{- if $csiRaw }}
    {{- $csiParsed := $csiRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $csiParsed) "true" }}
      {{- $_csiArray := $csiRaw | fromYamlArray }}
      {{- if ne (include "base.isFromYamlArrayError" $_csiArray) "true" }}
        {{- fail "[core.persistentVolumeSpec] csi: must be map type, got 'slice'" }}
      {{- end }}
      {{- $_csiScalar := include "base.scalar" $csiRaw | fromYaml }}
      {{- if eq $_csiScalar.kind "string" }}
        {{- fail "[core.persistentVolumeSpec] csi: string input is not supported, use native map format" }}
      {{- end }}
      {{- fail (printf "[core.persistentVolumeSpec] csi: must be map type, got '%s'" $_csiScalar.kind) }}
    {{- end }}
    {{- $_csiRendered := include "definitions.csiPersistentVolumeSource" $csiParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_csiRendered) "true" }}
      {{- fail "[core.persistentVolumeSpec] csi: definitions.csiPersistentVolumeSource returned invalid YAML" }}
    {{- end }}
    {{- if $_csiRendered }}
      {{- include "base.field" (list "csi" $_csiRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* fc（FCVolumeSource 或 string, 可选）: 恢复辅助模板返回的字段数据，非空时在 fc 位置渲染。 */ -}}
  {{- $fcRaw := include "base.get" (list . "fc") | trim }}
  {{- $_fcRendered := include "core.persistentVolumeSpec.source" (dict "raw" $fcRaw "source" "fc") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_fcRendered) "true" }}
    {{- fail "[core.persistentVolumeSpec] fc: core.persistentVolumeSpec.source returned invalid YAML" }}
  {{- end }}
  {{- if $_fcRendered }}
    {{- include "base.field" (list "fc" $_fcRendered "base.map") }}
  {{- end }}

  {{- /* hostPath（HostPathVolumeSource 或 string, 可选）: 恢复辅助模板返回的字段数据，非空时在 hostPath 位置渲染。 */ -}}
  {{- $hostPathRaw := include "base.get" (list . "hostPath") | trim }}
  {{- $_hostPathRendered := include "core.persistentVolumeSpec.source" (dict "raw" $hostPathRaw "source" "hostPath") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_hostPathRendered) "true" }}
    {{- fail "[core.persistentVolumeSpec] hostPath: core.persistentVolumeSpec.source returned invalid YAML" }}
  {{- end }}
  {{- if $_hostPathRendered }}
    {{- include "base.field" (list "hostPath" $_hostPathRendered "base.map") }}
  {{- end }}

  {{- /* iscsi（ISCSIPersistentVolumeSource 或 string, 可选）: 恢复辅助模板返回的字段数据，非空时在 iscsi 位置渲染。 */ -}}
  {{- $_iscsiRendered := include "core.persistentVolumeSpec.source" (dict "raw" $iscsiRaw "source" "iscsi") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_iscsiRendered) "true" }}
    {{- fail "[core.persistentVolumeSpec] iscsi: core.persistentVolumeSpec.source returned invalid YAML" }}
  {{- end }}
  {{- if $_iscsiRendered }}
    {{- include "base.field" (list "iscsi" $_iscsiRendered "base.map") }}
  {{- end }}

  {{- /* local（LocalVolumeSource 或 string, 可选）: 仅在有效 volumeMode 为 Filesystem 时恢复辅助模板返回的字段数据并在 local 位置渲染。 */ -}}
  {{- if $localEnabled }}
    {{- $localRaw := include "base.get" (list . "local") | trim }}
    {{- $_localRendered := include "core.persistentVolumeSpec.source" (dict "raw" $localRaw "source" "local") | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_localRendered) "true" }}
      {{- fail "[core.persistentVolumeSpec] local: core.persistentVolumeSpec.source returned invalid YAML" }}
    {{- end }}
    {{- if $_localRendered }}
      {{- include "base.field" (list "local" $_localRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* mountOptions（string array, 可选）: 逐项校验 string 并去除首尾空白，仅保留非空项；csi、iscsi 或 nfs 生效时才输出。 */ -}}
  {{- $_mountOptions := include "base.get" (list . "mountOptions") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_mountOptions) "true" }}
    {{- fail "[core.persistentVolumeSpec] mountOptions: must be array type" }}
  {{- end }}
  {{- $mountOptions := list }}
  {{- range $_index, $_option := $_mountOptions }}
    {{- if not (kindIs "string" $_option) }}
      {{- fail (printf "[core.persistentVolumeSpec] mountOptions[%d]: must be string type" $_index) }}
    {{- end }}
    {{- $_optionText := trim $_option }}
    {{- if $_optionText }}
      {{- $mountOptions = mustAppend $mountOptions $_optionText }}
    {{- end }}
  {{- end }}
  {{- if and $mountOptionsEnabled $mountOptions }}
    {{- include "base.field" (list "mountOptions" $mountOptions "base.slice") }}
  {{- end }}

  {{- /* nfs（NFSVolumeSource 或 string, 可选）: 恢复辅助模板返回的字段数据，非空时在 nfs 位置渲染。 */ -}}
  {{- $_nfsRendered := include "core.persistentVolumeSpec.source" (dict "raw" $nfsRaw "source" "nfs") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_nfsRendered) "true" }}
    {{- fail "[core.persistentVolumeSpec] nfs: core.persistentVolumeSpec.source returned invalid YAML" }}
  {{- end }}
  {{- if $_nfsRendered }}
    {{- include "base.field" (list "nfs" $_nfsRendered "base.map") }}
  {{- end }}

  {{- /* nodeAffinity（VolumeNodeAffinity, 可选）: 非空 map 委托 definitions.volumeNodeAffinity 渲染，结果为空时省略。 */ -}}
  {{- $nodeAffinity := include "base.get" (list . "nodeAffinity") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $nodeAffinity) "true" }}
    {{- fail "[core.persistentVolumeSpec] nodeAffinity: must be map type" }}
  {{- end }}
  {{- if $nodeAffinity }}
    {{- $_nodeAffinityRendered := include "definitions.volumeNodeAffinity" $nodeAffinity | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_nodeAffinityRendered) "true" }}
      {{- fail "[core.persistentVolumeSpec] nodeAffinity: definitions.volumeNodeAffinity returned invalid YAML" }}
    {{- end }}
    {{- if $_nodeAffinityRendered }}
      {{- include "base.field" (list "nodeAffinity" $_nodeAffinityRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* persistentVolumeReclaimPolicy（string, 可选）: 解码后 trim，非空时大小写不敏感归一化为官方枚举值并输出。 */ -}}
  {{- $reclaimPolicy := include "base.string.normalize" (include "base.get" (list . "persistentVolumeReclaimPolicy")) | trim }}
  {{- if $reclaimPolicy }}
    {{- $reclaimPolicyAllows := list "Delete" "Recycle" "Retain" }}
    {{- $reclaimPolicy = include "base.string.enum" (list $reclaimPolicy $reclaimPolicyAllows) }}
    {{- include "base.field" (list "persistentVolumeReclaimPolicy" $reclaimPolicy "base.string" $reclaimPolicyAllows) }}
  {{- end }}

  {{- /* storageClassName（string, 可选）: 解码后 trim，非空时以带引号标量输出。 */ -}}
  {{- $storageClassName := include "base.string.normalize" (include "base.get" (list . "storageClassName")) | trim }}
  {{- if $storageClassName }}
    {{- include "base.field" (list "storageClassName" (quote $storageClassName) "base.rawString") }}
  {{- end }}

  {{- /* volumeAttributesClassName（string, 可选）: 解码后 trim，非空时以带引号标量输出。 */ -}}
  {{- $volumeAttributesClassName := include "base.string.normalize" (include "base.get" (list . "volumeAttributesClassName")) | trim }}
  {{- if $volumeAttributesClassName }}
    {{- include "base.field" (list "volumeAttributesClassName" (quote $volumeAttributesClassName) "base.rawString") }}
  {{- end }}

  {{- /* volumeMode（string, 可选）: 前置取值已归一化为官方枚举，非空时输出。 */ -}}
  {{- if $volumeMode }}
    {{- include "base.field" (list "volumeMode" $volumeMode "base.string" $volumeModeAllows) }}
  {{- end }}
{{- end }}

{{- /*
  处理 PersistentVolumeSpec 的单个卷源字段数据。

  行为:
    - raw    (string): core.persistentVolumeSpec 经 base.get 取得并 trim 的原始文本；为空时返回空内容。
    - source (string): fc、hostPath、iscsi、nfs 或 local。
    - raw 先按 fromYaml 恢复 map；解析失败时用 fromYamlArray 排除数组，再由 base.scalar 解码标量并要求 string，随后按 source 解析为字段 map。
    - fc/hostPath/nfs/local 交对应 Definitions 模板；iscsi 交 definitions.iscsiPersistentVolumeSource；返回值仅保留子模板数据。

  边界:
    - 只处理 source 对应的单个卷源数据，不调用 base.field，不输出字段、父键、apiVersion 或 kind。
    - raw 为空时返回空内容；数组与非 string 标量中断；简写格式不匹配时中断。
    - 本模板自身产生的失败消息使用 [core.persistentVolumeSpec] 前缀并带 source 名；委托 base.*、definitions.* 时保留其自身前缀。

  入参: dict "raw" <string> "source" <string>。

  返回值: 卷源字段数据 YAML 文本；raw 为空或子模板无数据时为空字符串。

  示例:
    {{- include "core.persistentVolumeSpec.source" (dict "raw" "/mnt/disk ext4" "source" "local") }}
*/ -}}
{{- define "core.persistentVolumeSpec.source" -}}
  {{- $raw := index . "raw" }}
  {{- $source := index . "source" }}
  {{- if not $raw }}
    {{- "" }}
  {{- else }}
    {{- $value := $raw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $value) "true" }}
      {{- $_array := $raw | fromYamlArray }}
      {{- if ne (include "base.isFromYamlArrayError" $_array) "true" }}
        {{- fail (printf "[core.persistentVolumeSpec] %s: must be object or string type, got 'slice'" $source) }}
      {{- end }}
      {{- $_scalar := include "base.scalar" $raw | fromYaml }}
      {{- if ne $_scalar.kind "string" }}
        {{- fail (printf "[core.persistentVolumeSpec] %s: must be object or string type, got '%s'" $source $_scalar.kind) }}
      {{- end }}
      {{- $const := include "base.env" "" | fromYaml }}
      {{- $text := trim $_scalar.value }}

      {{- if eq $source "fc" }}
        {{- if not (mustRegexMatch $const.K8S.VOLUME.FC $text) }}
          {{- fail (printf "[core.persistentVolumeSpec] fc: '%s' does not match '[lun] <fsType> [readOnly] [targetWWNs (<value>, ...)] [wwids (<value>, ...)]'" $text) }}
        {{- end }}
        {{- $_lunRaw := mustRegexReplaceAll $const.K8S.VOLUME.FC $text "$1" | trim }}
        {{- $_fsTypeRaw := mustRegexReplaceAll $const.K8S.VOLUME.FC $text "$2" | trim }}
        {{- $_readOnlyRaw := mustRegexReplaceAll $const.K8S.VOLUME.FC $text "$3" | trim }}
        {{- $_targetKeyword := mustRegexReplaceAll $const.K8S.VOLUME.FC $text "$4" | trim }}
        {{- $_targetRaw := mustRegexReplaceAll $const.K8S.VOLUME.FC $text "$5" }}
        {{- $_wwidsKeyword := mustRegexReplaceAll $const.K8S.VOLUME.FC $text "$6" | trim }}
        {{- $_wwidsRaw := mustRegexReplaceAll $const.K8S.VOLUME.FC $text "$7" }}
        {{- $value = dict "fsType" (lower $_fsTypeRaw) }}
        {{- if $_lunRaw }}
          {{- $_lun := int (include "base.int.positive" $_lunRaw) }}
          {{- if $_targetKeyword }}
            {{- $_ := set $value "lun" $_lun }}
          {{- end }}
        {{- end }}
        {{- if $_readOnlyRaw }}
          {{- $_ := set $value "readOnly" (include "base.bool" $_readOnlyRaw) }}
        {{- end }}
        {{- if $_targetKeyword }}
          {{- $targets := list }}
          {{- range $_target := mustRegexSplit $const.SPLIT.COMMA (trim $_targetRaw) -1 }}
            {{- $_targetText := trim $_target }}
            {{- if $_targetText }}
              {{- $targets = mustAppend $targets $_targetText }}
            {{- end }}
          {{- end }}
          {{- if not $targets }}
            {{- fail "[core.persistentVolumeSpec] fc: targetWWNs must contain at least one element" }}
          {{- end }}
          {{- $_ := set $value "targetWWNs" $targets }}
        {{- end }}
        {{- if $_wwidsKeyword }}
          {{- $wwids := list }}
          {{- range $_wwid := mustRegexSplit $const.SPLIT.COMMA (trim $_wwidsRaw) -1 }}
            {{- $_wwidText := trim $_wwid }}
            {{- if $_wwidText }}
              {{- $wwids = mustAppend $wwids $_wwidText }}
            {{- end }}
          {{- end }}
          {{- if not $wwids }}
            {{- fail "[core.persistentVolumeSpec] fc: wwids must contain at least one element" }}
          {{- end }}
          {{- $_ := set $value "wwids" $wwids }}
        {{- end }}
        {{- if and (not $_targetKeyword) (not $_wwidsKeyword) }}
          {{- fail "[core.persistentVolumeSpec] fc: targetWWNs or wwids is required" }}
        {{- end }}

      {{- else if eq $source "hostPath" }}
        {{- if not (mustRegexMatch $const.K8S.VOLUME.HOST_PATH $text) }}
          {{- fail (printf "[core.persistentVolumeSpec] hostPath: '%s' does not match '<path> [type]'" $text) }}
        {{- end }}
        {{- $_path := mustRegexReplaceAll $const.K8S.VOLUME.HOST_PATH $text "$1" | trim }}
        {{- $_typeRaw := mustRegexReplaceAll $const.K8S.VOLUME.HOST_PATH $text "$2" | trim }}
        {{- $value = dict "path" $_path }}
        {{- if $_typeRaw }}
          {{- $_type := include "base.string.normalize" $_typeRaw | trim }}
          {{- if $_type }}
            {{- $types := dict "blockdevice" "BlockDevice" "chardevice" "CharDevice" "directory" "Directory" "directoryorcreate" "DirectoryOrCreate" "file" "File" "fileorcreate" "FileOrCreate" "socket" "Socket" }}
            {{- $_ := set $value "type" (get $types (lower $_type)) }}
          {{- end }}
        {{- end }}

      {{- else if eq $source "iscsi" }}
        {{- if not (mustRegexMatch $const.K8S.VOLUME.ISCSI $text) }}
          {{- fail (printf "[core.persistentVolumeSpec] iscsi: '%s' does not match '<iqn> <lun> <targetPortal> [fsType] [readOnly] [iscsiInterface] [initiatorName] [chap (<chapAuthDiscovery>, <chapAuthSession>)] [portals (<ip>, ...)] [<secretRef.name>]'" $text) }}
        {{- end }}
        {{- $_iqn := mustRegexReplaceAll $const.K8S.VOLUME.ISCSI $text "$1" | trim }}
        {{- $_lunRaw := mustRegexReplaceAll $const.K8S.VOLUME.ISCSI $text "$2" | trim }}
        {{- $_targetPortal := mustRegexReplaceAll $const.K8S.VOLUME.ISCSI $text "$3" | trim }}
        {{- $_fsTypeRaw := mustRegexReplaceAll $const.K8S.VOLUME.ISCSI $text "$4" | trim }}
        {{- $_readOnlyRaw := mustRegexReplaceAll $const.K8S.VOLUME.ISCSI $text "$5" | trim }}
        {{- $_iscsiInterfaceRaw := mustRegexReplaceAll $const.K8S.VOLUME.ISCSI $text "$6" | trim }}
        {{- $_initiatorNameRaw := mustRegexReplaceAll $const.K8S.VOLUME.ISCSI $text "$7" | trim }}
        {{- $_chapKeyword := mustRegexReplaceAll $const.K8S.VOLUME.ISCSI $text "$8" | trim }}
        {{- $_chapDiscoveryRaw := mustRegexReplaceAll $const.K8S.VOLUME.ISCSI $text "$9" | trim }}
        {{- $_chapSessionRaw := mustRegexReplaceAll $const.K8S.VOLUME.ISCSI $text "${10}" | trim }}
        {{- $_portalsKeyword := mustRegexReplaceAll $const.K8S.VOLUME.ISCSI $text "${11}" | trim }}
        {{- $_portalsRaw := mustRegexReplaceAll $const.K8S.VOLUME.ISCSI $text "${12}" }}
        {{- $_secretRefRaw := mustRegexReplaceAll $const.K8S.VOLUME.ISCSI $text "${13}" | trim }}
        {{- $value = dict "iqn" $_iqn "lun" $_lunRaw "targetPortal" $_targetPortal }}
        {{- if $_fsTypeRaw }}
          {{- $_ := set $value "fsType" $_fsTypeRaw }}
        {{- end }}
        {{- if $_readOnlyRaw }}
          {{- $_ := set $value "readOnly" $_readOnlyRaw }}
        {{- end }}
        {{- if $_iscsiInterfaceRaw }}
          {{- $_ := set $value "iscsiInterface" $_iscsiInterfaceRaw }}
        {{- end }}
        {{- if $_initiatorNameRaw }}
          {{- $_ := set $value "initiatorName" $_initiatorNameRaw }}
        {{- end }}
        {{- if $_chapKeyword }}
          {{- $_ := set $value "chapAuthDiscovery" $_chapDiscoveryRaw }}
          {{- $_ := set $value "chapAuthSession" $_chapSessionRaw }}
        {{- end }}
        {{- if $_portalsKeyword }}
          {{- $_ := set $value "portals" (trim $_portalsRaw) }}
        {{- end }}
        {{- if $_secretRefRaw }}
          {{- $_ := set $value "secretRef" (dict "name" $_secretRefRaw) }}
        {{- end }}

      {{- else if eq $source "nfs" }}
        {{- if not (mustRegexMatch $const.K8S.VOLUME.NFS $text) }}
          {{- fail (printf "[core.persistentVolumeSpec] nfs: '%s' does not match '<server> <path> [readOnly]'" $text) }}
        {{- end }}
        {{- $_server := mustRegexReplaceAll $const.K8S.VOLUME.NFS $text "$1" | trim }}
        {{- $_path := mustRegexReplaceAll $const.K8S.VOLUME.NFS $text "$2" | trim }}
        {{- $_readOnlyRaw := mustRegexReplaceAll $const.K8S.VOLUME.NFS $text "$3" | trim }}
        {{- $value = dict "server" (include "base.net" (list $_server "dns")) "path" $_path }}
        {{- if $_readOnlyRaw }}
          {{- $_ := set $value "readOnly" (include "base.bool" $_readOnlyRaw) }}
        {{- end }}

      {{- else if eq $source "local" }}
        {{- if not (mustRegexMatch $const.K8S.VOLUME.LOCAL $text) }}
          {{- fail (printf "[core.persistentVolumeSpec] local: '%s' does not match '<path> [fsType]'" $text) }}
        {{- end }}
        {{- $_path := mustRegexReplaceAll $const.K8S.VOLUME.LOCAL $text "$1" | trim }}
        {{- $_fsTypeRaw := mustRegexReplaceAll $const.K8S.VOLUME.LOCAL $text "$2" | trim }}
        {{- $value = dict "path" $_path }}
        {{- if $_fsTypeRaw }}
          {{- $_ := set $value "fsType" $_fsTypeRaw }}
        {{- end }}

      {{- else }}
        {{- fail (printf "[core.persistentVolumeSpec] %s: unsupported volume source" $source) }}
      {{- end }}
    {{- end }}

    {{- $define := "" }}
    {{- if eq $source "fc" }}
      {{- $define = "definitions.fcVolumeSource" }}
    {{- else if eq $source "hostPath" }}
      {{- $define = "definitions.hostPathVolumeSource" }}
    {{- else if eq $source "iscsi" }}
      {{- $define = "definitions.iscsiPersistentVolumeSource" }}
    {{- else if eq $source "nfs" }}
      {{- $define = "definitions.nfsVolumeSource" }}
    {{- else if eq $source "local" }}
      {{- $define = "definitions.localVolumeSource" }}
    {{- else }}
      {{- fail (printf "[core.persistentVolumeSpec] %s: unsupported volume source" $source) }}
    {{- end }}
    {{- $renderedRaw := include $define $value }}
    {{- $rendered := $renderedRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $rendered) "true" }}
      {{- fail (printf "[core.persistentVolumeSpec] %s: %s returned invalid YAML" $source $define) }}
    {{- end }}
    {{- if $rendered }}
      {{- $renderedRaw }}
    {{- end }}
  {{- end }}
{{- end }}
