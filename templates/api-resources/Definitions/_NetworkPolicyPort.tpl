{{- /*
  渲染 Kubernetes NetworkPolicyPort 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - endPort (integer, 可选): 按 YAML 标量语义解码后委托 base.port 校验 1-65535，以 integer 输出；缺失时由 port 的校验决定是否合法。
    - port (integer or string, 可选): 按 YAML 标量语义解码；纯数字形态归一化为 integer 并委托 base.port，其余形态按命名端口规则校验后以带引号标量输出。
    - protocol (string, 可选): 大小写不敏感归一化为 SCTP、TCP、UDP 后以带引号标量输出；缺失时不输出。

  边界:
    - 只输出 endPort、port、protocol，不包含 ports 父键。
    - 三字段全缺时中断，避免语义退化为「不约束端口」。
    - endPort 存在而 port 缺失、或 port 为命名端口时中断；endPort 小于 port 时中断。
    - 命名端口须符合 IANA_SVC_NAME、含至少一个字母且不超过 15 字符。
    - 除三字段及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - endPort  (integer, 可选)        端口范围上界
    - port     (integer or string, 可选) 端口号或命名端口
    - protocol (string, 可选)         SCTP、TCP、UDP，大小写不敏感

  返回值: 可嵌入 rules[].ports[]. 的 NetworkPolicyPort YAML 字段片段。

  示例:
    {{- include "definitions.networkPolicyPort" (dict "port" 80 "protocol" "tcp") }}
    {{- include "definitions.networkPolicyPort" (dict "port" "http") }}
*/ -}}
{{- define "definitions.networkPolicyPort" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* 取值: 三字段均按 YAML 标量语义解码后 trim；缺失与 null 解码为空字符串，供存在性判断使用。 */ -}}
  {{- $endPort := (include "base.scalar" (include "base.get" (list . "endPort")) | fromYaml).value | trim }}
  {{- $_port := include "base.scalar" (include "base.get" (list . "port")) | fromYaml }}
  {{- $protocol := include "base.string.normalize" (include "base.get" (list . "protocol")) | trim }}

  {{- if and (not $endPort) (eq $_port.kind "invalid") (not $protocol) }}
    {{- fail "[definitions.networkPolicyPort] port: at least one of endPort, port or protocol is required" }}
  {{- end }}

  {{- /* port: kind 为 int/float64 或解码值匹配 TYPES.POSITIVE_INT 时按数字端口处理，否则按命名端口处理。 */ -}}
  {{- $isNumber := or (eq $_port.kind "int") (eq $_port.kind "float64") (mustRegexMatch $const.TYPES.POSITIVE_INT $_port.value) }}
  {{- $port := "" }}
  {{- if eq $_port.kind "invalid" }}

  {{- else if $isNumber }}
    {{- $port = include "base.port" $_port.value }}

  {{- else }}
    {{- if gt (len $_port.value) 15 }}
      {{- fail (printf "[definitions.networkPolicyPort] port: named port '%s' exceeds 15 characters" $_port.value) }}
    {{- end }}
    {{- if not (mustRegexMatch $const.K8S.IANA_SVC_NAME $_port.value) }}
      {{- fail (printf "[definitions.networkPolicyPort] port: named port '%s' must contain only lower-case letters, digits and non-adjacent hyphens" $_port.value) }}
    {{- end }}
    {{- if not (mustRegexMatch $const.K8S.IANA_SVC_NAME_LETTER $_port.value) }}
      {{- fail (printf "[definitions.networkPolicyPort] port: named port '%s' must contain at least one letter" $_port.value) }}
    {{- end }}
    {{- $port = $_port.value }}
  {{- end }}

  {{- if $endPort }}
    {{- if not $isNumber }}
      {{- fail "[definitions.networkPolicyPort] endPort: must be omitted unless port is an integer" }}
    {{- end }}
    {{- if lt (atoi (include "base.port" $endPort)) (atoi $port) }}
      {{- fail (printf "[definitions.networkPolicyPort] endPort: %s must be greater than or equal to port %s" $endPort $port) }}
    {{- end }}
    {{- include "base.field" (list "endPort" (include "base.port" $endPort) "base.int") }}
  {{- end }}

  {{- /* port（integer or string, 可选）: 数字端口以 integer 输出，命名端口以带引号标量输出。 */ -}}
  {{- if $port }}
    {{- if $isNumber }}
      {{- include "base.field" (list "port" $port "base.int") }}
    {{- else }}
      {{- include "base.field" (list "port" $port "quote") }}
    {{- end }}
  {{- end }}

  {{- /* protocol（string, 可选）: 大小写不敏感归一化为 SCTP、TCP、UDP，缺失时不输出。 */ -}}
  {{- if $protocol }}
    {{- include "base.field" (list "protocol" (include "base.string.enum" (list $protocol (list "SCTP" "TCP" "UDP"))) "quote") }}
  {{- end }}
{{- end }}
