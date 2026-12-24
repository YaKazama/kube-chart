{{- /*
  渲染 CiliumBGPNeighborGracefulRestart 字段片段。

  行为 (按 CRD schema 字段顺序):
    - enabled (boolean, 必填): 是否启用 graceful restart；显式 false 正常输出。
    - restartTimeSeconds (integer, 可选): 重启时间，范围 1–4095。

  边界:
    - 只输出 gracefulRestart 字段片段，不输出外层结构；未知字段忽略。
    - enabled 缺失或为空、restartTimeSeconds 越界时中断渲染。
    - 本模板失败消息使用 [cilium.definitions.bgpNeighborGracefulRestart] 前缀；委托 base.* 时保留其自身前缀。

  入参: CiliumBGPNeighborGracefulRestart map。

  返回值: CiliumBGPNeighborGracefulRestart 的 YAML 字段片段。

  示例:
    {{- include "cilium.definitions.bgpNeighborGracefulRestart" (dict "enabled" true "restartTimeSeconds" 120) }}
*/ -}}
{{- define "cilium.definitions.bgpNeighborGracefulRestart" -}}
  {{- /* enabled（boolean, 必填）: 是否启用 graceful restart。 */ -}}
  {{- $enabled := include "base.scalar.bool" (include "base.get" (list . "enabled" (dict "required" true)) | trim) }}
  {{- if not $enabled }}
    {{- fail "[cilium.definitions.bgpNeighborGracefulRestart] enabled: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "enabled" $enabled "base.bool") }}

  {{- /* restartTimeSeconds（integer, 可选）: 重启时间。 */ -}}
  {{- $restartTimeSeconds := include "base.scalar.int" (include "base.get" (list . "restartTimeSeconds" (dict "allowEmpty" false))) }}
  {{- if ne $restartTimeSeconds "" }}
    {{- include "base.field" (list "restartTimeSeconds" (int (include "base.int.range" (list (int $restartTimeSeconds) 1 4095))) "base.int") }}
  {{- end }}
{{- end }}
