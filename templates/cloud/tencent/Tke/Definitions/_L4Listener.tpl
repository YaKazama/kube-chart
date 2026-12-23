{{- /*
  渲染腾讯云 TKE L4 Listener 字段片段。

  行为 (按 API 字段顺序):
    - protocol (string, 必填): 四层监听协议，枚举 TCP、UDP、TCP_SSL、QUIC，大小写不敏感归一化为官方拼写；缺失或非法时中断。
    - port (integer, 必填): 监听端口，取值 1～65535，拒绝小数与非法类型。
    - listenerName (string, 可选): 监听器名称；缺失、null 或空白时省略，非空时输出去除首尾空白后的值。
    - snatEnable (boolean, 可选): 显式 true/false 输出，缺失、null、空字符串或空白时省略。
    - deregisterTargetRst (boolean, 可选): 显式 true/false 输出，缺失、null、空字符串或空白时省略。
    - session (Session, 可选): 原生对象，委托 tencent.tke.definitions.session 渲染；缺失或 null 时省略。
    - healthCheck (L4HealthCheck, 可选): 原生对象，委托 tencent.tke.definitions.l4HealthCheck 渲染；缺失或 null 时省略。
    - scheduler (string, 可选): 转发策略，枚举 WRR 或 LEAST_CONN，大小写不敏感归一化为官方拼写；缺失时省略。
    - proxyProtocol (ProxyProtocol, 可选): 原生对象，委托 tencent.tke.definitions.proxyProtocol 渲染；空输出时省略。
    - idleConnectTimeout (integer, 可选): 空闲连接超时（秒），取值 10～1980；protocol 不为 TCP 或 UDP 时提供则中断。

  边界:
    - 只输出当前层字段，不包含 l4Listeners 父键、apiVersion 或 kind。
    - 仅接受原生格式的 L4 Listener 对象 map 与原生对象子字段，拒绝字符串简写。
    - 除上述字段及其同级别名以外的入参字段静默忽略。

  入参: L4 Listener 对象 map，可包含 protocol、port、listenerName、snatEnable、deregisterTargetRst、session、healthCheck、scheduler、proxyProtocol 与 idleConnectTimeout。

  返回值: 可嵌入 LoadBalancer.l4Listeners 元素的 YAML 字段片段；非法输入中断渲染。

  示例:
    {{- include "tencent.tke.definitions.l4Listener" (dict "protocol" "TCP" "port" 80 "idleConnectTimeout" 900) }}
*/ -}}
{{- define "tencent.tke.definitions.l4Listener" -}}
  {{- /* protocol（string，必填）: 四层监听协议，枚举 TCP、UDP、TCP_SSL、QUIC。 */ -}}
  {{- $protocolAllows := list "TCP" "UDP" "TCP_SSL" "QUIC" }}
  {{- $protocol := include "base.string.normalize" (include "base.get" (list . "protocol" (dict "required" true))) | trim }}
  {{- if not $protocol }}
    {{- fail "[tencent.tke.definitions.l4Listener] protocol: required field is missing or empty" }}
  {{- end }}
  {{- $protocol = include "base.string.enum" (list $protocol $protocolAllows) }}
  {{- include "base.field" (list "protocol" $protocol "quote" $protocolAllows) }}

  {{- /* port（integer，必填）: 监听端口，1～65535。 */ -}}
  {{- $port := include "base.scalar.int" (include "base.get" (list . "port" (dict "required" true "allowEmpty" false))) }}
  {{- $portValue := include "base.port" $port }}
  {{- include "base.field" (list "port" $portValue "base.int") }}

  {{- /* listenerName（string，可选）: 自定义监听器名称，非空时输出。 */ -}}
  {{- $listenerName := include "base.string.normalize" (include "base.get" (list . "listenerName")) | trim }}
  {{- if $listenerName }}
    {{- include "base.field" (list "listenerName" $listenerName "quote") }}
  {{- end }}

  {{- /* snatEnable（boolean，可选）: 监听器透传客户端源 IP；显式 true/false 输出，缺失或空白时省略。 */ -}}
  {{- $snatEnable := include "base.scalar.bool" (include "base.get" (list . "snatEnable") | trim) }}
  {{- if $snatEnable }}
    {{- include "base.field" (list "snatEnable" $snatEnable "base.bool") }}
  {{- end }}

  {{- /* deregisterTargetRst（boolean，可选）: 双向 RST 开关；显式 true/false 输出，缺失或空白时省略。 */ -}}
  {{- $deregisterTargetRst := include "base.scalar.bool" (include "base.get" (list . "deregisterTargetRst") | trim) }}
  {{- if $deregisterTargetRst }}
    {{- include "base.field" (list "deregisterTargetRst" $deregisterTargetRst "base.bool") }}
  {{- end }}

  {{- /* session（Session，可选）: 原生对象，委托 tencent.tke.definitions.session 渲染。 */ -}}
  {{- $_sessionPresent := or (and (hasKey . "session") (ne (kindOf (get . "session")) "invalid")) (and (hasKey . "sessionAlias") (ne (kindOf (get . "sessionAlias")) "invalid")) }}
  {{- if $_sessionPresent }}
    {{- $_sessionRaw := include "base.get" (list . "session") }}
    {{- $session := dict }}
    {{- if ne (trim $_sessionRaw) "" }}
      {{- $_sessionParsed := $_sessionRaw | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_sessionParsed) "true" }}
        {{- fail "[tencent.tke.definitions.l4Listener] session: must be object type" }}
      {{- end }}
      {{- $session = $_sessionParsed }}
    {{- else }}
      {{- $_sessionIsMap := or (and (hasKey . "session") (kindIs "map" (get . "session"))) (and (hasKey . "sessionAlias") (kindIs "map" (get . "sessionAlias"))) }}
      {{- if not $_sessionIsMap }}
        {{- fail "[tencent.tke.definitions.l4Listener] session: must be object type" }}
      {{- end }}
    {{- end }}
    {{- $_sessionRendered := include "tencent.tke.definitions.session" $session | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_sessionRendered) "true" }}
      {{- fail "[tencent.tke.definitions.l4Listener] session: tencent.tke.definitions.session returned invalid YAML" }}
    {{- end }}
    {{- if not $_sessionRendered }}
      {{- fail "[tencent.tke.definitions.l4Listener] session: tencent.tke.definitions.session returned empty output" }}
    {{- end }}
    {{- include "base.field" (list "session" $_sessionRendered "base.map") }}
  {{- end }}

  {{- /* healthCheck（L4HealthCheck，可选）: 原生对象，委托 tencent.tke.definitions.l4HealthCheck 渲染。 */ -}}
  {{- $_healthCheckPresent := or (and (hasKey . "healthCheck") (ne (kindOf (get . "healthCheck")) "invalid")) (and (hasKey . "healthCheckAlias") (ne (kindOf (get . "healthCheckAlias")) "invalid")) }}
  {{- if $_healthCheckPresent }}
    {{- $_healthCheckRaw := include "base.get" (list . "healthCheck") }}
    {{- $healthCheck := dict }}
    {{- if ne (trim $_healthCheckRaw) "" }}
      {{- $_healthCheckParsed := $_healthCheckRaw | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_healthCheckParsed) "true" }}
        {{- fail "[tencent.tke.definitions.l4Listener] healthCheck: must be object type" }}
      {{- end }}
      {{- $healthCheck = $_healthCheckParsed }}
    {{- else }}
      {{- $_healthCheckIsMap := or (and (hasKey . "healthCheck") (kindIs "map" (get . "healthCheck"))) (and (hasKey . "healthCheckAlias") (kindIs "map" (get . "healthCheckAlias"))) }}
      {{- if not $_healthCheckIsMap }}
        {{- fail "[tencent.tke.definitions.l4Listener] healthCheck: must be object type" }}
      {{- end }}
    {{- end }}
    {{- $_healthCheckRendered := include "tencent.tke.definitions.l4HealthCheck" $healthCheck | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_healthCheckRendered) "true" }}
      {{- fail "[tencent.tke.definitions.l4Listener] healthCheck: tencent.tke.definitions.l4HealthCheck returned invalid YAML" }}
    {{- end }}
    {{- if not $_healthCheckRendered }}
      {{- fail "[tencent.tke.definitions.l4Listener] healthCheck: tencent.tke.definitions.l4HealthCheck returned empty output" }}
    {{- end }}
    {{- include "base.field" (list "healthCheck" $_healthCheckRendered "base.map") }}
  {{- end }}

  {{- /* scheduler（string，可选）: 转发策略，枚举 WRR 或 LEAST_CONN，大小写不敏感归一化。 */ -}}
  {{- $schedulerAllows := list "WRR" "LEAST_CONN" }}
  {{- $scheduler := include "base.string.normalize" (include "base.get" (list . "scheduler")) | trim }}
  {{- if $scheduler }}
    {{- $scheduler = include "base.string.enum" (list $scheduler $schedulerAllows) }}
    {{- include "base.field" (list "scheduler" $scheduler "quote" $schedulerAllows) }}
  {{- end }}

  {{- /* proxyProtocol（ProxyProtocol，可选）: 原生对象，委托 tencent.tke.definitions.proxyProtocol 渲染；空输出时省略。 */ -}}
  {{- $_proxyProtocolPresent := or (and (hasKey . "proxyProtocol") (ne (kindOf (get . "proxyProtocol")) "invalid")) (and (hasKey . "proxyProtocolAlias") (ne (kindOf (get . "proxyProtocolAlias")) "invalid")) }}
  {{- if $_proxyProtocolPresent }}
    {{- $_proxyProtocolRaw := include "base.get" (list . "proxyProtocol") }}
    {{- $proxyProtocol := dict }}
    {{- if ne (trim $_proxyProtocolRaw) "" }}
      {{- $_proxyProtocolParsed := $_proxyProtocolRaw | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_proxyProtocolParsed) "true" }}
        {{- fail "[tencent.tke.definitions.l4Listener] proxyProtocol: must be object type" }}
      {{- end }}
      {{- $proxyProtocol = $_proxyProtocolParsed }}
    {{- else }}
      {{- $_proxyProtocolIsMap := or (and (hasKey . "proxyProtocol") (kindIs "map" (get . "proxyProtocol"))) (and (hasKey . "proxyProtocolAlias") (kindIs "map" (get . "proxyProtocolAlias"))) }}
      {{- if not $_proxyProtocolIsMap }}
        {{- fail "[tencent.tke.definitions.l4Listener] proxyProtocol: must be object type" }}
      {{- end }}
    {{- end }}
    {{- $_proxyProtocolRendered := include "tencent.tke.definitions.proxyProtocol" $proxyProtocol | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_proxyProtocolRendered) "true" }}
      {{- fail "[tencent.tke.definitions.l4Listener] proxyProtocol: tencent.tke.definitions.proxyProtocol returned invalid YAML" }}
    {{- end }}
    {{- if $_proxyProtocolRendered }}
      {{- include "base.field" (list "proxyProtocol" $_proxyProtocolRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* idleConnectTimeout（integer，可选）: 空闲连接超时（秒），取值 10～1980，仅 TCP 或 UDP 协议允许。 */ -}}
  {{- $idleConnectTimeout := include "base.scalar.int" (include "base.get" (list . "idleConnectTimeout" (dict "allowEmpty" false))) }}
  {{- if ne $idleConnectTimeout "" }}
    {{- if not (has $protocol (list "TCP" "UDP")) }}
      {{- fail (printf "[tencent.tke.definitions.l4Listener] idleConnectTimeout: only supported when protocol is TCP or UDP, got '%s'" $protocol) }}
    {{- end }}
    {{- include "base.field" (list "idleConnectTimeout" (int (include "base.int.range" (list (int $idleConnectTimeout) 10 1980))) "base.int") }}
  {{- end }}
{{- end }}
