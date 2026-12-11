{{- /*
  渲染 Kubernetes ServiceBackendPort 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - name (string, 可选): 按 YAML 标量语义解码并 trim；非空时校验 15 字符上限、IANA_SVC_NAME 规则与至少一个字母，以带引号标量输出。
    - number (integer, 可选): 按 YAML 标量语义解码并 trim；非空时委托 base.port 校验 1-65535，以 integer 输出。

  边界:
    - 只输出 name 或 number 之一，不包含 port 父键、status 或其他字段。
    - name 与 number 互斥必填：同时非空或同时为空时中断；空值不按未提供处理。
    - name 非 string 标量由 base.string.normalize 中断；number 非标量由 base.scalar 中断、越界或非整数由 base.port 中断。
    - 除 name、number 及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - name   (string, 可选)   Service 的命名端口
    - number (integer, 可选)  Service 的端口号

  返回值: 可嵌入 IngressServiceBackend.port 的 YAML 字段片段。

  示例:
    {{- include "definitions.serviceBackendPort" (dict "name" "http") }}
    {{- include "definitions.serviceBackendPort" (dict "number" 80) }}
*/ -}}
{{- define "definitions.serviceBackendPort" -}}
  {{- /* name（string, 可选）: 解码并 trim 后判空，非空时校验长度与 IANA_SVC_NAME 规则。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name")) | trim }}

  {{- /* number（integer, 可选）: 解码并 trim 后判空，非空时交 base.port 校验范围。 */ -}}
  {{- $number := (include "base.scalar" (include "base.get" (list . "number")) | fromYaml).value | trim }}

  {{- if and $name $number }}
    {{- fail "[definitions.serviceBackendPort] name: mutually exclusive with number" }}
  {{- end }}
  {{- if not (or $name $number) }}
    {{- fail "[definitions.serviceBackendPort] name: required when number is not set" }}
  {{- end }}

  {{- if $name }}
    {{- $const := include "base.env" "" | fromYaml }}
    {{- if gt (len $name) 15 }}
      {{- fail (printf "[definitions.serviceBackendPort] name: '%s' exceeds 15 characters" $name) }}
    {{- end }}
    {{- if not (mustRegexMatch $const.K8S.IANA_SVC_NAME $name) }}
      {{- fail (printf "[definitions.serviceBackendPort] name: '%s' must contain only lower-case letters, digits and non-adjacent hyphens, without leading or trailing hyphens" $name) }}
    {{- end }}
    {{- if not (mustRegexMatch $const.K8S.IANA_SVC_NAME_LETTER $name) }}
      {{- fail (printf "[definitions.serviceBackendPort] name: '%s' must contain at least one letter" $name) }}
    {{- end }}
    {{- include "base.field" (list "name" $name "quote") }}

  {{- else }}
    {{- include "base.field" (list "number" (include "base.port" $number) "base.int") }}
  {{- end }}
{{- end }}
