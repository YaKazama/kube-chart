{{- /*
  渲染 Kubernetes DaemonSetUpdateStrategy 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - rollingUpdate (RollingUpdateDaemonSet, 可选): type 不为 OnDelete 时读取，非 map 中断；空内容省略该字段；非空 map 先校验 maxSurge 与 maxUnavailable 是否同时等价于 0，双零中断；校验通过后委托 apps.rollingUpdateDaemonSet 渲染，子模板返回空时不输出该字段。
    - type (string, 可选): 入参为空时不输出该字段，由 Kubernetes API 采用 RollingUpdate；非空时大小写不敏感匹配 OnDelete、RollingUpdate，归一化为官方值后输出，超出范围中断。

  边界:
    - 入参是父级已传递的策略 map，本模板不解析字符串简写，不为 *Alias 增加专有处理，不校验入参形态；只读取 rollingUpdate 的 maxSurge 与 maxUnavailable 判定双零，其余内部字段由 apps.rollingUpdateDaemonSet 负责。
    - type 为空时仅按隐式默认值 RollingUpdate 决定 rollingUpdate 是否渲染，不输出任何替代取值。
    - type 不是 string 时由 base.string.normalize 中断，失败消息使用其自身前缀。
    - type 为字面字符串 null 时不再视为未设置，而按枚举校验中断。
    - type 为 OnDelete 时不读取 rollingUpdate，入参内容与类型均不判定。
    - rollingUpdate 缺失、null、空字符串与空 map 归并为空内容，不渲染且不中断；标量、list 等其他形态中断。
    - 双零判据使用 base.get 的别名与空值语义，剥离外层引号后按字符折叠判定 0、00、0% 与 00%，不解析数字。
    - 子模板返回的无效 YAML 由本模板中断；非 map 由 base.map 中断。
    - 不输出 status 或其他字段。

  入参: 上下文 map，可包含以下字段:
    - rollingUpdate (RollingUpdateDaemonSet, 可选) 滚动更新参数
    - type          (string, 可选)                 更新策略类型

  返回值: 可嵌入 spec.updateStrategy 下的 DaemonSetUpdateStrategy YAML 字段片段。

  示例:
    {{- include "definitions.daemonSetUpdateStrategy" (dict "type" "OnDelete") }}
*/ -}}
{{- define "definitions.daemonSetUpdateStrategy" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* type（string, 可选）: 按 YAML 标量语义解码并大小写不敏感归一化为官方值；缺失、YAML null 与空字符串均归并为空，字面字符串 null 交由枚举校验拒绝。 */ -}}
  {{- $type := include "base.string.normalize" (include "base.get" (list . "type")) | trim }}
  {{- $allows := list "OnDelete" "RollingUpdate" }}
  {{- if $type }}
    {{- $type = include "base.string.enum" (list $type $allows) }}
  {{- end }}

  {{- /* rollingUpdate（RollingUpdateDaemonSet, 可选）: type 不为 OnDelete 时读取，非 map 中断，空内容省略；非空 map 先校验 maxSurge 与 maxUnavailable 是否同时等价于 0，双零中断，否则原样委托 apps.rollingUpdateDaemonSet。 */ -}}
  {{- if ne $type "OnDelete" }}
    {{- $rollingUpdate := include "base.get" (list . "rollingUpdate") | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $rollingUpdate) "true" }}
      {{- fail "[definitions.daemonSetUpdateStrategy] rollingUpdate: must be map type" }}
    {{- end }}

    {{- if $rollingUpdate }}
      {{- /* 双零校验: 与 apps.rollingUpdateDaemonSet 使用同一 base.get 与 YAML 引号剥离语义，按字符折叠判定 0、00、0% 与 00%。 */ -}}
      {{- $_maxSurge := "" }}
      {{- with include "base.get" (list $rollingUpdate "maxSurge") | trim }}
        {{- $_maxSurge = mustRegexReplaceAll $_const.SYS.YAML_QUOTED . "$1" | trim }}
      {{- end }}
      {{- $_maxUnavailable := "" }}
      {{- with include "base.get" (list $rollingUpdate "maxUnavailable") | trim }}
        {{- $_maxUnavailable = mustRegexReplaceAll $_const.SYS.YAML_QUOTED . "$1" | trim }}
      {{- end }}
      {{- if and $_maxSurge $_maxUnavailable (ne (trimSuffix "%" $_maxSurge) "") (eq (trimAll "0" (trimSuffix "%" $_maxSurge)) "") (ne (trimSuffix "%" $_maxUnavailable) "") (eq (trimAll "0" (trimSuffix "%" $_maxUnavailable)) "") }}
        {{- fail (printf "[definitions.daemonSetUpdateStrategy] rollingUpdate: maxSurge and maxUnavailable must not both be 0, got '%s' and '%s'" $_maxSurge $_maxUnavailable) }}
      {{- end }}

      {{- $_rollingUpdateRendered := include "apps.rollingUpdateDaemonSet" $rollingUpdate | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rollingUpdateRendered) "true" }}
        {{- fail "[definitions.daemonSetUpdateStrategy] rollingUpdate: apps.rollingUpdateDaemonSet returned invalid YAML" }}
      {{- end }}
      {{- if $_rollingUpdateRendered }}
        {{- include "base.field" (list "rollingUpdate" $_rollingUpdateRendered "base.map") }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* type（string, 可选）: 为空时不输出该字段，非空时按官方枚举校验后渲染。 */ -}}
  {{- if $type }}
    {{- include "base.field" (list "type" $type "" $allows) }}
  {{- end }}
{{- end }}
