{{- /*
  渲染 Kubernetes ISCSIPersistentVolumeSource 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - chapAuthDiscovery (boolean, 可选): 解码后 trim；空值跳过，非空时按 boolean 校验并输出小写。
    - chapAuthSession   (boolean, 可选): 同上。
    - fsType            (string, 可选): 解码后 trim；空值跳过，非空时大小写不敏感匹配 ext4、xfs、ntfs 并输出官方小写。
    - initiatorName     (string, 可选): 解码后 trim；空值跳过，非空时以带引号标量输出。
    - iqn               (string, 必填): 解码后 trim 判空，以带引号标量输出。
    - iscsiInterface    (string, 可选): 解码后 trim；空值跳过，非空时以带引号标量输出。
    - lun               (integer, 必填): 非负整数，显式 0 输出。
    - portals           (string array, 可选): 清洗并归一化；非法元素丢弃，空列表不输出。
    - readOnly          (boolean, 可选): 解码后 trim；空值跳过，非空时按 boolean 校验并输出小写。
    - secretRef         (SecretReference, 可选): 非空 map 委托 definitions.secretReference 渲染。
    - targetPortal      (string, 必填): host:port 归一化，省略端口补全 :3260。

  边界:
    - 只输出当前层字段，不输出 iscsi 父键、apiVersion 或 kind；无有效内容时为空内容。
    - 入参是字段 map；除上述字段外的入参字段静默忽略；base.get 默认开启别名识别。
    - secretRef 只接受 map；非 map 或缺少 name 时中断；委托 definitions.secretReference 渲染。
    - portals 的非法元素不中断渲染，仅丢弃；targetPortal 非法时中断。
    - 本模板自身产生的失败消息使用 [definitions.iscsiPersistentVolumeSource] 前缀并带字段名；委托 base.*、definitions.secretReference 时保留其自身前缀。

  入参: ISCSIPersistentVolumeSource 字段 map，可包含以下字段:
    - chapAuthDiscovery (boolean, 可选)
    - chapAuthSession   (boolean, 可选)
    - fsType            (string, 可选)  ext4、xfs 或 ntfs
    - initiatorName     (string, 可选)
    - iqn               (string, 必填)
    - iscsiInterface    (string, 可选)
    - lun               (integer, 必填) 非负
    - portals           (string array, 可选)
    - readOnly          (boolean, 可选)
    - secretRef         (SecretReference, 可选)
    - targetPortal      (string, 必填)

  返回值: 可嵌入 PersistentVolumeSpec.iscsi 位置的 ISCSIPersistentVolumeSource YAML 字段片段。

  示例:
    {{- include "definitions.iscsiPersistentVolumeSource" (dict "iqn" "iqn.1994-05.com.example:disk" "lun" 0 "targetPortal" "10.0.2.15") }}
      // iqn: "iqn.1994-05.com.example:disk"
      // lun: 0
      // targetPortal: "10.0.2.15:3260"
*/ -}}
{{- define "definitions.iscsiPersistentVolumeSource" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* chapAuthDiscovery（boolean, 可选）: 空值跳过，非空时按 boolean 校验并输出小写。 */ -}}
  {{- $_chapDiscoveryRaw := include "base.scalar.bool" (list (include "base.get" (list . "chapAuthDiscovery") | trim) true) }}
  {{- if $_chapDiscoveryRaw }}
    {{- include "base.field" (list "chapAuthDiscovery" (include "base.bool" (lower $_chapDiscoveryRaw)) "base.bool") }}
  {{- end }}

  {{- /* chapAuthSession（boolean, 可选）: 同上。 */ -}}
  {{- $_chapSessionRaw := include "base.scalar.bool" (list (include "base.get" (list . "chapAuthSession") | trim) true) }}
  {{- if $_chapSessionRaw }}
    {{- include "base.field" (list "chapAuthSession" (include "base.bool" (lower $_chapSessionRaw)) "base.bool") }}
  {{- end }}

  {{- /* fsType（string, 可选）: 空值跳过，非空时大小写不敏感匹配 ext4、xfs、ntfs 并输出官方小写。 */ -}}
  {{- $fsType := include "base.string.normalize" (include "base.get" (list . "fsType")) | trim }}
  {{- if $fsType }}
    {{- $allows := list "ext4" "xfs" "ntfs" }}
    {{- $fsType = include "base.string.enum" (list $fsType $allows) }}
    {{- include "base.field" (list "fsType" $fsType "base.string" $allows) }}
  {{- end }}

  {{- /* initiatorName（string, 可选）: 空值跳过，非空时以带引号标量输出。 */ -}}
  {{- $initiatorName := include "base.string.normalize" (include "base.get" (list . "initiatorName")) | trim }}
  {{- if $initiatorName }}
    {{- include "base.field" (list "initiatorName" $initiatorName "quote") }}
  {{- end }}

  {{- /* iqn（string, 必填）: 解码后 trim 判空，以带引号标量输出。 */ -}}
  {{- $iqn := include "base.string.normalize" (include "base.get" (list . "iqn" (dict "required" true))) | trim }}
  {{- if not $iqn }}
    {{- fail "[definitions.iscsiPersistentVolumeSource] iqn: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "iqn" $iqn "quote") }}

  {{- /* iscsiInterface（string, 可选）: 空值跳过，非空时以带引号标量输出。 */ -}}
  {{- $iscsiInterface := include "base.string.normalize" (include "base.get" (list . "iscsiInterface")) | trim }}
  {{- if $iscsiInterface }}
    {{- include "base.field" (list "iscsiInterface" $iscsiInterface "quote") }}
  {{- end }}

  {{- /* lun（integer, 必填）: 非负整数，显式 0 输出。 */ -}}
  {{- $_lunRaw := include "base.scalar.int" (list (include "base.get" (list . "lun" (dict "required" true)) | trim) true) }}
  {{- if not $_lunRaw }}
    {{- fail "[definitions.iscsiPersistentVolumeSource] lun: required field is missing or empty" }}
  {{- end }}
  {{- $lun := include "base.int.positive" $_lunRaw }}
  {{- include "base.field" (list "lun" $lun "base.int") }}

  {{- /* portals（string array, 可选）: 清洗后逐项归一化，非法元素丢弃，空列表不输出。 */ -}}
  {{- $_portalsRaw := include "base.get" (list . "portals" (dict "type" "toStrings")) | trim }}
  {{- if $_portalsRaw }}
    {{- $_portalsParsed := $_portalsRaw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_portalsParsed) "true" }}
      {{- fail "[definitions.iscsiPersistentVolumeSource] portals: must be string array" }}
    {{- end }}
    {{- $portals := list }}
    {{- range $_portal := include "base.slice.cleanup" (list $_portalsParsed $const.SPLIT.COMMA) | fromYamlArray }}
      {{- $_normalized := include "base.net.hostPort" (list $_portal "3260" false) }}
      {{- if and (mustRegexMatch $const.K8S.VOLUME.ISCSI_PORTAL $_portal) $_normalized }}
        {{- $portals = mustAppend $portals $_normalized }}
      {{- end }}
    {{- end }}
    {{- if $portals }}
      {{- include "base.field" (list "portals" $portals "base.slice") }}
    {{- end }}
  {{- end }}

  {{- /* readOnly（boolean, 可选）: 空值跳过，非空时按 boolean 校验并输出小写。 */ -}}
  {{- $_readOnlyRaw := include "base.scalar.bool" (list (include "base.get" (list . "readOnly") | trim) true) }}
  {{- if $_readOnlyRaw }}
    {{- include "base.field" (list "readOnly" (include "base.bool" (lower $_readOnlyRaw)) "base.bool") }}
  {{- end }}

  {{- /* secretRef（SecretReference, 可选）: 非空 map 委托 definitions.secretReference 渲染。 */ -}}
  {{- $_secretRefRaw := include "base.get" (list . "secretRef") | trim }}
  {{- if $_secretRefRaw }}
    {{- $_secretRef := fromYaml $_secretRefRaw }}
    {{- if eq (include "base.isFromYamlError" $_secretRef) "true" }}
      {{- fail "[definitions.iscsiPersistentVolumeSource] secretRef: must be map type" }}
    {{- end }}
    {{- $_secretRefRendered := include "definitions.secretReference" $_secretRef | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_secretRefRendered) "true" }}
      {{- fail "[definitions.iscsiPersistentVolumeSource] secretRef: definitions.secretReference returned invalid YAML" }}
    {{- end }}
    {{- if $_secretRefRendered }}
      {{- include "base.field" (list "secretRef" $_secretRefRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* targetPortal（string, 必填）: host:port 归一化，省略端口补全 :3260。 */ -}}
  {{- $targetPortal := include "base.string.normalize" (include "base.get" (list . "targetPortal" (dict "required" true))) | trim }}
  {{- if not $targetPortal }}
    {{- fail "[definitions.iscsiPersistentVolumeSource] targetPortal: required field is missing or empty" }}
  {{- end }}
  {{- if not (mustRegexMatch $const.K8S.VOLUME.ISCSI_PORTAL $targetPortal) }}
    {{- fail (printf "[definitions.iscsiPersistentVolumeSource] targetPortal: '%s' is not a valid portal" $targetPortal) }}
  {{- end }}
  {{- include "base.field" (list "targetPortal" (include "base.net.hostPort" (list $targetPortal "3260" true)) "quote") }}
{{- end }}
