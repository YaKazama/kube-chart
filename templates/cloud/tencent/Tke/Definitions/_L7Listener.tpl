{{- /*
  渲染腾讯云 TKE L7 Listener 字段片段。

  行为 (按 API 字段顺序):
    - protocol (string, 必填): 七层监听协议，枚举 HTTP 或 HTTPS，大小写不敏感归一化为官方拼写；缺失或非法时中断。
    - port (integer, 必填): 监听端口，取值 1～65535，拒绝小数与非法类型。
    - listenerName (string, 可选): 监听器名称；缺失、null 或空白时省略，非空时输出去除首尾空白后的值。
    - defaultServer (string, 可选): 默认域名；缺失、null 或空白时省略，非空时输出去除首尾空白后的值。
    - keepaliveEnable (integer, 可选): 是否开启长连接；缺失或 null 时省略。
    - snatEnable (boolean, 可选): 显式 true/false 输出，缺失、null、空字符串或空白时省略；keepaliveEnable 为 1 时不得为 false，否则中断。
    - domains (Domain array, 必填): 非空原生对象数组，逐项委托 tencent.tke.definitions.domain 渲染并保持输入顺序；缺失、null、空数组或非对象元素时中断。

  边界:
    - 只输出当前层字段，不包含 l7Listeners 父键、apiVersion 或 kind。
    - 仅接受原生格式的 L7 Listener 对象 map 与原生对象数组，拒绝字符串简写。
    - 除上述字段及其同级别名以外的入参字段静默忽略。

  入参: L7 Listener 对象 map，可包含 protocol、port、listenerName、defaultServer、keepaliveEnable、snatEnable 与 domains。

  返回值: 可嵌入 LoadBalancer.l7Listeners 元素的 YAML 字段片段；非法输入中断渲染。

  示例:
    {{- include "tencent.tke.definitions.l7Listener" (dict "protocol" "HTTPS" "port" 443 "domains" (list (dict "domain" "example.com" "rules" (list (dict "url" "/"))))) }}
*/ -}}
{{- define "tencent.tke.definitions.l7Listener" -}}
  {{- /* protocol（string，必填）: 七层监听协议，枚举 HTTP 或 HTTPS。 */ -}}
  {{- $protocolAllows := list "HTTP" "HTTPS" }}
  {{- $protocol := include "base.string.normalize" (include "base.get" (list . "protocol" (dict "required" true))) | trim }}
  {{- if not $protocol }}
    {{- fail "[tencent.tke.definitions.l7Listener] protocol: required field is missing or empty" }}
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

  {{- /* defaultServer（string，可选）: 默认域名，非空时输出。 */ -}}
  {{- $defaultServer := include "base.string.normalize" (include "base.get" (list . "defaultServer")) | trim }}
  {{- if $defaultServer }}
    {{- include "base.field" (list "defaultServer" $defaultServer "quote") }}
  {{- end }}

  {{- /* keepaliveEnable（integer，可选）: 是否开启长连接；缺失或 null 时省略。 */ -}}
  {{- $keepaliveEnable := include "base.scalar.int" (include "base.get" (list . "keepaliveEnable" (dict "allowEmpty" false))) }}
  {{- if ne $keepaliveEnable "" }}
    {{- include "base.field" (list "keepaliveEnable" $keepaliveEnable "base.int") }}
  {{- end }}

  {{- /* snatEnable（boolean，可选）: 监听器透传客户端源 IP；keepaliveEnable 为 1 时不得为 false。 */ -}}
  {{- $snatEnable := include "base.scalar.bool" (include "base.get" (list . "snatEnable") | trim) }}
  {{- if and (eq $keepaliveEnable "1") (eq $snatEnable "false") }}
    {{- fail "[tencent.tke.definitions.l7Listener] snatEnable: must not be false when keepaliveEnable is 1" }}
  {{- end }}
  {{- if $snatEnable }}
    {{- include "base.field" (list "snatEnable" $snatEnable "base.bool") }}
  {{- end }}

  {{- /* domains（Domain array，必填）: 非空原生对象数组，逐项委托 tencent.tke.definitions.domain 渲染并保持输入顺序。 */ -}}
  {{- $_domainsParsed := include "base.get" (list . "domains" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_domainsParsed) "true" }}
    {{- fail "[tencent.tke.definitions.l7Listener] domains: must be array type" }}
  {{- end }}
  {{- $domains := list }}
  {{- range $_i, $_item := $_domainsParsed }}
    {{- if not (and (kindIs "map" $_item) $_item) }}
      {{- fail (printf "[tencent.tke.definitions.l7Listener] domains[%d]: each item must be non-empty object type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}
    {{- $_rendered := include "tencent.tke.definitions.domain" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[tencent.tke.definitions.l7Listener] domains[%d]: tencent.tke.definitions.domain returned invalid YAML" $_i) }}
    {{- end }}
    {{- if not $_rendered }}
      {{- fail (printf "[tencent.tke.definitions.l7Listener] domains[%d]: tencent.tke.definitions.domain returned empty output" $_i) }}
    {{- end }}
    {{- $domains = mustAppend $domains $_rendered }}
  {{- end }}
  {{- include "base.field" (list "domains" $domains "base.slice") }}
{{- end }}
