{{- /*
  渲染 Kubernetes RollingUpdateStatefulSetStrategy 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - maxUnavailable (IntOrString, 可选): 按 0% 至 100% 的百分比或非负整数校验，等价于 0 的取值中断；缺失或为空时省略该字段。
    - partition (integer, 可选): 接受整数或整数字符串，缺失或为空时不输出，显式 0 输出，限制在 [0, 2147483647]。

  边界:
    - 入参是父级已清洗的 rollingUpdate map，本模板不解析 updateStrategy 字符串简写，不补充 API 默认值。
    - maxUnavailable 只复用 APPS.ROLLING_UPDATE.MAX_UNAVAILABLE 校验形态，整数上限与百分比换算关系不校验。
    - 零值判据剥离外层引号与百分号后按字符折叠判定 0、00、0% 与 00%。
    - 只输出 maxUnavailable 与 partition，不输出 status 或其他字段。

  入参: 上下文 map，可包含以下字段:
    - maxUnavailable (IntOrString, 可选) 更新期间不可用的最大数量
    - partition      (integer, 可选)     更新分区的起始序号

  返回值: 可嵌入 updateStrategy.rollingUpdate 下的字段片段。

  示例:
    {{- include "definitions.rollingUpdateStatefulSetStrategy" (dict "maxUnavailable" "25%" "partition" 2) }}
*/ -}}
{{- define "definitions.rollingUpdateStatefulSetStrategy" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* maxUnavailable（IntOrString）: 剥离 YAML 标量引号后按数字或 0%-100% 百分比校验，并拒绝等价于 0 的取值。 */ -}}
  {{- $maxUnavailable := "" }}
  {{- with include "base.get" (list . "maxUnavailable") | trim }}
    {{- $maxUnavailable = mustRegexReplaceAll $_const.SYS.YAML_QUOTED . "$1" | trim }}
    {{- if not (mustRegexMatch $_const.APPS.ROLLING_UPDATE.MAX_UNAVAILABLE $maxUnavailable) }}
      {{- fail (printf "[definitions.rollingUpdateStatefulSetStrategy] maxUnavailable: does not match %s, got '%s'" $_const.APPS.ROLLING_UPDATE.MAX_UNAVAILABLE $maxUnavailable) }}
    {{- end }}
    {{- if and (ne (trimSuffix "%" $maxUnavailable) "") (eq (trimAll "0" (trimSuffix "%" $maxUnavailable)) "") }}
      {{- fail (printf "[definitions.rollingUpdateStatefulSetStrategy] maxUnavailable: must not be 0, got '%s'" $maxUnavailable) }}
    {{- end }}
  {{- end }}

  {{- /* partition（integer）: 剥离 YAML 标量引号后按 [0, 2147483647] 校验；缺失或为空时不输出，显式 0 输出。 */ -}}
  {{- $_partitionRaw := include "base.get" (list . "partition") | trim }}
  {{- if $_partitionRaw }}
    {{- $_partitionText := mustRegexReplaceAll $_const.SYS.YAML_QUOTED $_partitionRaw "$1" | trim }}
    {{- include "base.field" (list "partition" (int (include "base.int.range" (list (int (include "base.int" $_partitionText)) 0 2147483647))) "base.int") }}
  {{- end }}

  {{- with $maxUnavailable }}
    {{- include "base.field" (list "maxUnavailable" . "base.rollingUpdate") }}
  {{- end }}
{{- end }}
