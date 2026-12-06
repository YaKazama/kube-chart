{{- /*
  渲染 Kubernetes EndpointPort 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - appProtocol (string, 可选): 解码并 trim；非空时按 Kubernetes label 语法校验，以带引号标量输出。
    - name (string, 可选): 解码并 trim；非空时按 DNS_LABEL 校验，以带引号标量输出。
    - port (integer, 必填): 解码后经 base.port 校验 1-65535，以 integer 输出。
    - protocol (string, 可选): 解码并 trim；非空时大小写不敏感归一化为 SCTP/TCP/UDP 并输出官方拼写；缺失时不输出，由 API 默认 TCP 生效。

  边界:
    - 只输出上述字段，不包含父级键。
    - port 缺失、非整数或越界时中断。
    - protocol 非枚举、name 非 DNS_LABEL 或 appProtocol 非 label 语法时中断。
    - 除上述字段及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - appProtocol (string, 可选) 应用协议提示
    - name        (string, 可选) 端口名称，必须为 DNS_LABEL
    - port        (integer, 必填) 端口号
    - protocol    (string, 可选) 传输协议

  返回值: 可嵌入 ports 元素的 EndpointPort YAML 字段片段。

  示例:
    {{- include "definitions.endpointPort" (dict "port" 80 "protocol" "tcp" "name" "http" "appProtocol" "kubernetes.io/h2c") }}
*/ -}}
{{- define "definitions.endpointPort" -}}
  {{- /* appProtocol（string, 可选）: 取值、trim，按 Kubernetes label 语法校验后渲染。 */ -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $appProtocol := include "base.string.normalize" (include "base.get" (list . "appProtocol")) | trim }}
  {{- if $appProtocol }}
    {{- if not (mustRegexMatch $const.K8S.APP_PROTOCOL $appProtocol) }}
      {{- fail (printf "[definitions.endpointPort] appProtocol: '%s' does not match Kubernetes label syntax" $appProtocol) }}
    {{- end }}
    {{- if contains "/" $appProtocol }}
      {{- $prefix := mustFirst (splitList "/" $appProtocol) }}
      {{- if gt (len $prefix) 253 }}
        {{- fail (printf "[definitions.endpointPort] appProtocol: prefix '%s' exceeds 253 characters" $prefix) }}
      {{- end }}
    {{- end }}
    {{- include "base.field" (list "appProtocol" $appProtocol "quote") }}
  {{- end }}

  {{- /* name（string, 可选）: 取值、trim，按 DNS_LABEL 校验后渲染。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name")) | trim }}
  {{- if $name }}
    {{- $name = include "base.rfc" (list $name "1123") }}
    {{- include "base.field" (list "name" $name "quote") }}
  {{- end }}

  {{- /* port（integer, 必填）: 取值，经 base.port 校验 1-65535 后以 integer 渲染。 */ -}}
  {{- $_portRaw := include "base.get" (list . "port" (dict "required" true)) }}
  {{- $port := (include "base.scalar" $_portRaw | fromYaml).value | trim }}
  {{- if not $port }}
    {{- fail "[definitions.endpointPort] port: required field is missing or empty" }}
  {{- end }}
  {{- $port = include "base.port" $port }}
  {{- include "base.field" (list "port" $port "base.int") }}

  {{- /* protocol（string, 可选）: 取值、trim，按 SCTP/TCP/UDP 归一化后输出官方拼写。 */ -}}
  {{- $protocol := include "base.string.normalize" (include "base.get" (list . "protocol")) | trim }}
  {{- if $protocol }}
    {{- $allows := list "SCTP" "TCP" "UDP" }}
    {{- $protocol = include "base.string.enum" (list $protocol $allows) }}
    {{- include "base.field" (list "protocol" $protocol "base.string" $allows) }}
  {{- end }}
{{- end }}
