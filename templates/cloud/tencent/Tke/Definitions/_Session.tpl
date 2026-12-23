{{- /*
  渲染腾讯云 TKE Session 字段片段。

  行为 (按 API 字段顺序):
    - enable (boolean, 必填): 显式 true/false 输出；缺失、null 或空白时中断。
    - sessionExpireTime (integer, 可选): 会话保持超时时间（秒），取值 30～3600，越界中断；缺失或 null 时省略。

  边界:
    - 只输出 enable 与 sessionExpireTime，不包含 session 父键。
    - 仅接受原生格式的 Session 对象 map；整数字段拒绝小数与非法类型。
    - 除 enable、sessionExpireTime 及其同级别名以外的入参字段静默忽略。

  入参: Session 对象 map，可包含 enable 与 sessionExpireTime。

  返回值: 可嵌入 L4Listener 或 DomainRule 的 Session YAML 字段片段；非法输入中断渲染。

  示例:
    {{- include "tencent.tke.definitions.session" (dict "enable" true "sessionExpireTime" 3600) }}
*/ -}}
{{- define "tencent.tke.definitions.session" -}}
  {{- /* enable（boolean，必填）: 是否开启会话保持；缺失、null 或空白时中断。 */ -}}
  {{- $enable := include "base.scalar.bool" (include "base.get" (list . "enable" (dict "required" true)) | trim) }}
  {{- if not $enable }}
    {{- fail "[tencent.tke.definitions.session] enable: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "enable" $enable "base.bool") }}

  {{- /* sessionExpireTime（integer，可选）: 会话保持超时时间（秒），30～3600 的整数。 */ -}}
  {{- $sessionExpireTime := include "base.scalar.int" (include "base.get" (list . "sessionExpireTime" (dict "allowEmpty" false))) }}
  {{- if ne $sessionExpireTime "" }}
    {{- include "base.field" (list "sessionExpireTime" (int (include "base.int.range" (list (int $sessionExpireTime) 30 3600))) "base.int") }}
  {{- end }}
{{- end }}
