{{- /*
  渲染 Kubernetes LocalVolumeSource 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - fsType (string, 可选): 按 YAML 标量语义解码并 trim；空值跳过，非空时大小写不敏感匹配 ext4、xfs、ntfs 并输出官方小写。
    - path   (string, 必填): 按 YAML 标量语义解码并 trim 后判空，经绝对路径归一化并以带引号标量输出。

  边界:
    - 只输出当前层字段，不输出 local 父键、apiVersion 或 kind。
    - 入参必须是 LocalVolumeSource 字段 map；`<path> <fsType>` 字符串简写由调用方 core.persistentVolumeSpec 解析后传入。
    - map 只读取 fsType 与 path，未声明的键静默忽略；base.get 默认开启别名识别，因此 fsTypeAlias、pathAlias 隐式生效。
    - path 的绝对路径归一化由 base.path 中断；fsType 先经 base.string.enum 大小写不敏感归一化，再由 base.field 按官方值校验。
    - 本模板自身产生的失败消息使用 [definitions.localVolumeSource] 前缀并带字段名；委托 base.* 时保留其自身前缀。

  入参: LocalVolumeSource 字段 map，可包含以下字段:
    - fsType (string, 可选) 文件系统类型，取值为 ext4、xfs、ntfs
    - path   (string, 必填) 节点上的绝对路径

  返回值: 可嵌入 PersistentVolumeSpec.local 位置的 LocalVolumeSource YAML 字段片段。

  示例:
    {{- include "definitions.localVolumeSource" (dict "path" "/mnt/disk" "fsType" "ext4") }}
      // fsType: ext4
      // path: "/mnt/disk"
*/ -}}
{{- define "definitions.localVolumeSource" -}}
  {{- /* fsType（string, 可选）: 解码后 trim；空值跳过，非空时大小写不敏感匹配 ext4、xfs、ntfs 并输出官方拼写。 */ -}}
  {{- $fsType := include "base.string.normalize" (include "base.get" (list . "fsType")) | trim }}
  {{- if $fsType }}
    {{- $allows := list "ext4" "xfs" "ntfs" }}
    {{- $fsType = include "base.string.enum" (list $fsType $allows) }}
    {{- include "base.field" (list "fsType" $fsType "base.string" $allows) }}
  {{- end }}

  {{- /* path（string, 必填）: 解码后 trim 判空，经 abs 模式归一化后以带引号标量输出。 */ -}}
  {{- $path := include "base.string.normalize" (include "base.get" (list . "path" (dict "required" true))) | trim }}
  {{- if not $path }}
    {{- fail "[definitions.localVolumeSource] path: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "path" (include "base.path" (list $path "abs")) "quote") }}
{{- end }}
