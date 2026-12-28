{{- /*
  渲染 Kubernetes ServicePort 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - appProtocol (string, 可选): 按 Kubernetes label 语法校验，非空时以带引号标量输出。
    - name (string, 可选): 按 DNS_LABEL 校验，非空时以带引号标量输出。
    - nodePort (integer, 可选): 校验 1-65535，非空时以 integer 输出。
    - port (integer, 必填): 校验 1-65535，以 integer 输出。
    - protocol (string, 可选): 不区分大小写归一化为 SCTP、TCP、UDP 后以带引号标量输出。
    - targetPort (integer 或 string, 可选): 端口号校验 1-65535 以 integer 输出，端口名按 IANA_SVC_NAME 校验以带引号标量输出。

  边界:
    - 只输出当前层字段，不输出 ports 父键、apiVersion 或 kind。
    - 上下文为单个 string 或 ServicePort map；其他类型中断。
    - string 形如 <port>[:nodePort][=targetPort][/protocol][@appProtocol][#name]，分隔符 : = / @ # 两侧不允许空白；端口为 1-65535 且无前导零，协议匹配不区分大小写；targetPort 段为端口号或端口名。
    - map 的键为 port（必填）与 appProtocol、name、nodePort、protocol、targetPort（可选），未声明的键静默忽略；两种形态的校验与输出完全一致。
    - 整体不匹配、缺少 port、端口越界、targetPort 非法、appProtocol 前缀超过 253 字符、name 非 DNS_LABEL 或 protocol 非枚举时中断。

  入参: 单个 string 标量，或键为 ServicePort 字段的 map。

  返回值: 可嵌入 ports 元素的 ServicePort YAML 字段片段。

  示例:
    {{- include "definitions.servicePort" "80" }}
      // port: 80
    {{- include "definitions.servicePort" "80:30080=8080/tcp#http" }}
      // name: "http"
      // nodePort: 30080
      // port: 80
      // protocol: "TCP"
      // targetPort: 8080
    {{- include "definitions.servicePort" (dict "port" 80 "protocol" "udp") }}
      // port: 80
      // protocol: "UDP"
*/ -}}
{{- define "definitions.servicePort" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* 上下文分派: string 走位置解析，map 逐字段取值，归一为同一组字段后共用校验与渲染。 */ -}}
  {{- $appProtocol := "" }}
  {{- $name := "" }}
  {{- $nodePort := "" }}
  {{- $port := "" }}
  {{- $protocol := "" }}
  {{- $targetPort := "" }}
  {{- $_contextKind := kindOf . }}

  {{- if eq $_contextKind "string" }}
    {{- $_pattern := $const.K8S.SERVICE_PORT }}

    {{- /* 快速失败: 整体匹配成功后才能按捕获组位置提取 */ -}}
    {{- if not (mustRegexMatch $_pattern .) }}
      {{- fail (printf "[definitions.servicePort] input: '%s' does not match '<port>[:nodePort][=targetPort][/protocol][@appProtocol][#name]'" .) }}
    {{- end }}
    {{- $port = mustRegexReplaceAll $_pattern . "$1" | trim }}
    {{- $nodePort = mustRegexReplaceAll $_pattern . "$2" | trim }}
    {{- $targetPort = mustRegexReplaceAll $_pattern . "$3" | trim }}
    {{- $protocol = mustRegexReplaceAll $_pattern . "$4" | trim }}
    {{- $appProtocol = mustRegexReplaceAll $_pattern . "$5" | trim }}
    {{- $name = mustRegexReplaceAll $_pattern . "$6" | trim }}

  {{- else if eq $_contextKind "map" }}
    {{- /* 端口为整数或纯数字字符串: 按 YAML 标量语义归一化后 trim，保持 base.port 的纯数字入参契约。 */ -}}
    {{- $port = (include "base.scalar" (include "base.get" (list . "port" (dict "required" true))) | fromYaml).value | trim }}
    {{- $nodePort = (include "base.scalar" (include "base.get" (list . "nodePort" (dict "allowEmpty" false))) | fromYaml).value | trim }}

    {{- /* targetPort 可为整数、端口数字符串或端口名: 先排除 bool/map/list 等非法标量，再保留文本交由后续分派判断。 */ -}}
    {{- $_targetPortRaw := include "base.get" (list . "targetPort" (dict "allowEmpty" false)) }}
    {{- if $_targetPortRaw }}
      {{- $_targetPortScalar := include "base.scalar" $_targetPortRaw | fromYaml }}
      {{- if not (has $_targetPortScalar.kind (list "int" "float64" "string")) }}
        {{- fail (printf "[definitions.servicePort] targetPort: must be integer or string type, got '%s'" $_targetPortScalar.kind) }}
      {{- end }}
      {{- $targetPort = trim $_targetPortScalar.value }}
    {{- end }}

    {{- /* 字符串字段: 由 base.string.normalize 解码 YAML 标量后再 trim。 */ -}}
    {{- $appProtocol = include "base.string.normalize" (include "base.get" (list . "appProtocol")) | trim }}
    {{- $name = include "base.string.normalize" (include "base.get" (list . "name")) | trim }}
    {{- $protocol = include "base.string.normalize" (include "base.get" (list . "protocol")) | trim }}

  {{- else }}
    {{- fail (printf "[definitions.servicePort] input: must be string or object type, got '%s'" $_contextKind) }}
  {{- end }}

  {{- /* appProtocol（string, 可选）: 非空时按 Kubernetes label 语法校验，前缀不超过 253 字符，以带引号标量输出。 */ -}}
  {{- if $appProtocol }}
    {{- if not (mustRegexMatch $const.K8S.APP_PROTOCOL $appProtocol) }}
      {{- fail (printf "[definitions.servicePort] appProtocol: '%s' does not match Kubernetes label syntax" $appProtocol) }}
    {{- end }}
    {{- if contains "/" $appProtocol }}
      {{- $_prefix := mustFirst (splitList "/" $appProtocol) }}
      {{- if gt (len $_prefix) 253 }}
        {{- fail (printf "[definitions.servicePort] appProtocol: prefix '%s' exceeds 253 characters" $_prefix) }}
      {{- end }}
    {{- end }}
    {{- include "base.field" (list "appProtocol" $appProtocol "quote") }}
  {{- end }}

  {{- /* name（string, 可选）: 非空时按 DNS_LABEL 校验，以带引号标量输出。 */ -}}
  {{- if $name }}
    {{- $_name := include "base.rfc" (list $name "1123") }}
    {{- include "base.field" (list "name" $_name "quote") }}
  {{- end }}

  {{- /* nodePort（integer, 可选）: 缺失或 null 时不输出；显式空字符串与仅空白字符串中断；非空时委托 base.port 校验 1-65535 后以 integer 输出。 */ -}}
  {{- if $nodePort }}
    {{- include "base.field" (list "nodePort" (include "base.port" $nodePort) "base.int") }}
  {{- end }}

  {{- /* port（integer, 必填）: 缺失或为空时中断，委托 base.port 校验 1-65535 后以 integer 输出。 */ -}}
  {{- if not $port }}
    {{- fail "[definitions.servicePort] port: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "port" (include "base.port" $port) "base.int") }}

  {{- /* protocol（string, 可选）: 大小写不敏感归一化为 SCTP、TCP、UDP 后以带引号标量输出。 */ -}}
  {{- if $protocol }}
    {{- $_allows := list "SCTP" "TCP" "UDP" }}
    {{- $_protocol := include "base.string.enum" (list $protocol $_allows) }}
    {{- include "base.field" (list "protocol" $_protocol "base.string" $_allows) }}
  {{- end }}

  {{- /* targetPort（integer 或 string, 可选）: 端口数字委托 base.port 以 integer 输出，端口名按 IANA_SVC_NAME 校验以带引号标量输出。 */ -}}
  {{- if $targetPort }}
    {{- if mustRegexMatch $const.TYPES.POSITIVE_INT $targetPort }}
      {{- include "base.field" (list "targetPort" (include "base.port" $targetPort) "base.int") }}
    {{- else }}
      {{- if gt (len $targetPort) 15 }}
        {{- fail (printf "[definitions.servicePort] targetPort: name '%s' exceeds 15 characters" $targetPort) }}
      {{- end }}
      {{- if not (mustRegexMatch $const.K8S.IANA_SVC_NAME $targetPort) }}
        {{- fail (printf "[definitions.servicePort] targetPort: '%s' must contain only lower-case letters, digits and non-adjacent hyphens, without leading or trailing hyphens" $targetPort) }}
      {{- end }}
      {{- if not (mustRegexMatch $const.K8S.IANA_SVC_NAME_LETTER $targetPort) }}
        {{- fail (printf "[definitions.servicePort] targetPort: name '%s' must contain at least one letter" $targetPort) }}
      {{- end }}
      {{- include "base.field" (list "targetPort" $targetPort "quote") }}
    {{- end }}
  {{- end }}
{{- end }}
