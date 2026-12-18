{{- /*
  渲染 Kubernetes IngressSpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - defaultBackend (IngressBackend, 可选): 原生对象或由 networking.ingressSpec.backend 归一化的简写，委托 definitions.ingressBackend 渲染。
    - ingressClassName (string, 可选): 缺失或 null 时不输出；显式空串由 base.get 中断；非空时以带引号标量输出。
    - rules (IngressRule array, 可选): 原生数组逐元素委托；对象形态按 host 键字典序把值字符串归一化为规则后委托 definitions.ingressRule。
    - tls (IngressTLS array, 可选): 为空时不输出；字符串元素按简写归一化，对象元素直接委托 definitions.ingressTLS。

  边界:
    - 只输出 defaultBackend、ingressClassName、rules、tls，不包含 spec 父键与 status。
    - defaultBackend 与 rules 至少提供一个，两者皆空时中断；rules 归一化后至少 1 条。
    - rules 与 tls 在输出前完成去重与去空。
    - 除四个字段及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - defaultBackend   (IngressBackend, 可选)             默认后端，对象或与规则箭头右侧相同的后端简写
    - ingressClassName (string, 可选)                     引用的 IngressClass 名称
    - rules            (IngressRule array|object, 可选)   主机与路径规则，对象形态为 `<host>: [简写, ...]`
    - tls              (IngressTLS array, 可选)           TLS 配置，元素可为对象或 `<secretName> <host> ...` 简写

  返回值: 可嵌入 Ingress 的 spec 下的 IngressSpec YAML 字段片段。

  示例:
    {{- include "networking.ingressSpec" (dict "defaultBackend" "web:80") }}
*/ -}}
{{- define "networking.ingressSpec" -}}
  {{- $defaultBackendRaw := include "base.get" (list . "defaultBackend") }}
  {{- $rulesRaw := include "base.get" (list . "rules") | trim }}
  {{- if and (not $defaultBackendRaw) (not $rulesRaw) }}
    {{- fail "[networking.ingressSpec] defaultBackend: required when rules is not set" }}
  {{- end }}

  {{- /* defaultBackend（IngressBackend, 可选）: 原生对象直接使用，字符串简写归一化后再委托渲染。 */ -}}
  {{- if $defaultBackendRaw }}
    {{- $defaultBackend := dict }}
    {{- $parsed := $defaultBackendRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $parsed) "true" }}
      {{- $shorthand := include "base.string.normalize" $defaultBackendRaw }}
      {{- if contains "->" $shorthand }}
        {{- fail "[networking.ingressSpec] defaultBackend: must not contain '->'" }}
      {{- end }}
      {{- $defaultBackend = include "networking.ingressSpec.backend" $shorthand | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $defaultBackend) "true" }}
        {{- fail "[networking.ingressSpec] defaultBackend: networking.ingressSpec.backend returned invalid YAML" }}
      {{- end }}

    {{- else if not $parsed }}
      {{- fail "[networking.ingressSpec] defaultBackend: must not be empty" }}

    {{- else }}
      {{- $defaultBackend = $parsed }}
    {{- end }}

    {{- $defaultBackendRendered := include "definitions.ingressBackend" $defaultBackend | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $defaultBackendRendered) "true" }}
      {{- fail "[networking.ingressSpec] defaultBackend: definitions.ingressBackend returned invalid YAML" }}
    {{- end }}
    {{- if not $defaultBackendRendered }}
      {{- fail "[networking.ingressSpec] defaultBackend: definitions.ingressBackend returned empty output" }}
    {{- end }}
    {{- include "base.field" (list "defaultBackend" $defaultBackendRendered "base.map") }}
  {{- end }}

  {{- /* ingressClassName（string, 可选）: 缺失或 null 不输出；显式空串由 base.get 中断；非空以带引号标量输出。 */ -}}
  {{- $ingressClassNameRaw := include "base.get" (list . "ingressClassName" (dict "allowEmpty" false)) | trim }}
  {{- if $ingressClassNameRaw }}
    {{- $ingressClassName := include "base.string.normalize" $ingressClassNameRaw | trim }}
    {{- if not $ingressClassName }}
      {{- fail "[networking.ingressSpec] ingressClassName: must not be empty" }}
    {{- end }}
    {{- include "base.field" (list "ingressClassName" $ingressClassName "quote") }}
  {{- end }}

  {{- /* rules（IngressRule array, 可选）: 判别原生数组与对象简写形态，归一化为规则列表后逐条委托渲染。 */ -}}
  {{- if $rulesRaw }}
    {{- $rules := list }}
    {{- $asMap := $rulesRaw | fromYaml }}
    {{- if ne (include "base.isFromYamlError" $asMap) "true" }}
      {{- if not $asMap }}
        {{- fail "[networking.ingressSpec] rules: must contain at least 1 rule" }}
      {{- end }}
      {{- range $_host, $_entries := $asMap }}
        {{- if not (kindIs "slice" $_entries) }}
          {{- fail (printf "[networking.ingressSpec] rules.%s: must be array type, got '%s'" $_host (kindOf $_entries)) }}
        {{- end }}
        {{- if not $_entries }}
          {{- fail (printf "[networking.ingressSpec] rules.%s: must contain at least 1 item" $_host) }}
        {{- end }}
        {{- $paths := list }}
        {{- range $_entry := $_entries }}
          {{- if not (kindIs "string" $_entry) }}
            {{- fail (printf "[networking.ingressSpec] rules.%s: each item must be string type, got '%s'" $_host (kindOf $_entry)) }}
          {{- end }}
          {{- $_parsed := include "networking.ingressSpec.rule" (dict "host" $_host "entry" $_entry) | fromYaml }}
          {{- if eq (include "base.isFromYamlError" $_parsed) "true" }}
            {{- fail (printf "[networking.ingressSpec] rules.%s: networking.ingressSpec.rule returned invalid YAML" $_host) }}
          {{- end }}
          {{- $paths = concat $paths $_parsed.http.paths }}
        {{- end }}
        {{- $rules = mustAppend $rules (dict "host" $_host "http" (dict "paths" $paths)) }}
      {{- end }}

    {{- else }}
      {{- $asArray := $rulesRaw | fromYamlArray }}
      {{- if eq (include "base.isFromYamlArrayError" $asArray) "true" }}
        {{- fail "[networking.ingressSpec] rules: must be array or object type" }}
      {{- end }}
      {{- if not $asArray }}
        {{- fail "[networking.ingressSpec] rules: must contain at least 1 rule" }}
      {{- end }}
      {{- range $_rule := $asArray }}
        {{- if not (and (kindIs "map" $_rule) $_rule) }}
          {{- fail (printf "[networking.ingressSpec] rules: each item must be non-empty object type, got '%s'" (kindOf $_rule)) }}
        {{- end }}
        {{- $rules = mustAppend $rules $_rule }}
      {{- end }}
    {{- end }}

    {{- $rulesRendered := list }}
    {{- range $_rule := $rules }}
      {{- $_rendered := include "definitions.ingressRule" $_rule | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail "[networking.ingressSpec] rules: definitions.ingressRule returned invalid YAML" }}
      {{- end }}
      {{- $rulesRendered = mustAppend $rulesRendered $_rendered }}
    {{- end }}
    {{- $rulesRendered = mustWithout (mustUniq $rulesRendered) (dict) }}
    {{- if not $rulesRendered }}
      {{- fail "[networking.ingressSpec] rules: must contain at least 1 rule" }}
    {{- end }}
    {{- include "base.field" (list "rules" $rulesRendered "base.slice") }}
  {{- end }}

  {{- /* tls（IngressTLS array, 可选）: 为空不输出；字符串元素走简写归一化，对象元素直接委托渲染。 */ -}}
  {{- $tlsRaw := include "base.get" (list . "tls") | trim }}
  {{- if $tlsRaw }}
    {{- $tls := $tlsRaw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $tls) "true" }}
      {{- fail "[networking.ingressSpec] tls: must be array type" }}
    {{- end }}
    {{- if $tls }}
      {{- $tlsRendered := list }}
      {{- range $_item := $tls }}
        {{- $_entry := dict }}
        {{- if kindIs "string" $_item }}
          {{- $_entry = include "networking.ingressSpec.tls" $_item | fromYaml }}
          {{- if eq (include "base.isFromYamlError" $_entry) "true" }}
            {{- fail "[networking.ingressSpec] tls: networking.ingressSpec.tls returned invalid YAML" }}
          {{- end }}
        {{- else if and (kindIs "map" $_item) $_item }}
          {{- $_entry = $_item }}
        {{- else }}
          {{- fail (printf "[networking.ingressSpec] tls: each item must be string or non-empty object type, got '%s'" (kindOf $_item)) }}
        {{- end }}
        {{- $_rendered := include "definitions.ingressTLS" $_entry | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
          {{- fail "[networking.ingressSpec] tls: definitions.ingressTLS returned invalid YAML" }}
        {{- end }}
        {{- $tlsRendered = mustAppend $tlsRendered $_rendered }}
      {{- end }}
      {{- $tlsRendered = mustWithout (mustUniq $tlsRendered) (dict) }}
      {{- if $tlsRendered }}
        {{- include "base.field" (list "tls" $tlsRendered "base.slice") }}
      {{- end }}
    {{- end }}
  {{- end }}
{{- end }}


{{- /*
  将默认后端与路径规则共用的简写归一化为 IngressBackend 对象。

  行为: 保留 kind，省略空 apiGroup，将提供的 apiGroup、资源名、服务名和端口名转小写。
    纯数字端口写入 port.number，其他端口写入 port.name。

  入参: 已解码的字符串 `[apiGroup]/<kind>/<name>` 或 `<name>:<name|number>`。

  边界: 不符合简写格式时中断渲染。字段合法性由 definitions.ingressBackend 及其下游模板校验。

  返回值: 仅含 resource 或 service 的 YAML map 字符串。

  示例:
    {{- include "networking.ingressSpec.backend" "WEB:80" }}
    {{- include "networking.ingressSpec.backend" "/ConfigMap/CFG" }}
*/ -}}
{{- define "networking.ingressSpec.backend" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $value := trim . }}
  {{- $pattern := $const.K8S.INGRESS_BACKEND }}
  {{- if not (mustRegexMatch $pattern $value) }}
    {{- fail (printf "[networking.ingressSpec.backend] value: expected [apiGroup]/kind/name or service:port, got '%s'" $value) }}
  {{- end }}

  {{- $kind := trim (mustRegexReplaceAll $pattern $value "$2") }}
  {{- if $kind }}
    {{- $resource := dict "kind" $kind "name" (lower (trim (mustRegexReplaceAll $pattern $value "$3"))) }}
    {{- with trim (mustRegexReplaceAll $pattern $value "$1") }}
      {{- $_ := set $resource "apiGroup" (lower .) }}
    {{- end }}
    {{- toYaml (dict "resource" $resource) }}
  {{- else }}
    {{- $name := lower (trim (mustRegexReplaceAll $pattern $value "$4")) }}
    {{- $port := trim (mustRegexReplaceAll $pattern $value "$5") }}
    {{- $portMap := dict }}
    {{- if mustRegexMatch $const.TYPES.POSITIVE_INT $port }}
      {{- $_ := set $portMap "number" $port }}
    {{- else }}
      {{- $_ := set $portMap "name" (lower $port) }}
    {{- end }}
    {{- toYaml (dict "service" (dict "name" $name "port" $portMap)) }}
  {{- end }}
{{- end }}


{{- /*
  把单条 IngressRule 简写归一化为原生对象。

  行为: 保留 host 和 path 的原始拼写，pathType 使用官方枚举拼写，省略时取 Prefix。
    箭头右侧的后端简写委托 networking.ingressSpec.backend 归一化。

  入参: dict，host 为主机名，entry 为已解码的字符串 `[pathType:]<path> -> <backend>`。

  边界: 路径规则或后端简写无效时中断渲染。networking.ingressSpec 聚合同一 host 的路径，definitions.ingressRule 及其下游模板校验主机和后端。

  返回值: 可由 fromYaml 解析的 YAML map 字符串 `{host, http: {paths: [{path, pathType, backend}]}}`。

  示例:
    {{- include "networking.ingressSpec.rule" (dict "host" "example.com" "entry" "eXaCt:/API -> EXAMPLE.COM/HTTPBackend/MAIN") }}
*/ -}}
{{- define "networking.ingressSpec.rule" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $host := .host }}
  {{- $value := trim .entry }}
  {{- if not $value }}
    {{- fail (printf "[networking.ingressSpec.rule] rules.%s: item must not be empty" $host) }}
  {{- end }}
  {{- $pattern := $const.K8S.INGRESS_RULE }}
  {{- if not (mustRegexMatch $pattern $value) }}
    {{- fail (printf "[networking.ingressSpec.rule] rules.%s: does not match %s, got '%s'" $host $pattern $value) }}
  {{- end }}
  {{- $path := trim (mustRegexReplaceAll $pattern $value "$2") }}
  {{- $pathTypeAllows := list "Exact" "Prefix" "ImplementationSpecific" }}
  {{- $pathType := trim (mustRegexReplaceAll $pattern $value "$1") }}
  {{- if $pathType }}
    {{- $pathType = include "base.string.enum" (list $pathType $pathTypeAllows) }}
  {{- else }}
    {{- $pathType = "Prefix" }}
  {{- end }}

  {{- $backend := include "networking.ingressSpec.backend" (trim (mustRegexReplaceAll $pattern $value "$3")) | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $backend) "true" }}
    {{- fail (printf "[networking.ingressSpec.rule] rules.%s: networking.ingressSpec.backend returned invalid YAML" $host) }}
  {{- end }}
  {{- $element := dict "backend" $backend "path" $path "pathType" $pathType }}
  {{- toYaml (dict "host" $host "http" (dict "paths" (list $element))) }}
{{- end }}


{{- /*
  把 IngressTLS 字符串简写归一化为原生对象。

  行为: 入参为已解码的简写文本；经 base.slice.cleanup 以 SPLIT.SPACE_COMMA 拆段、折叠分隔符并去重去空，第 1 段为 secretName，其余段为 hosts；不足 2 段时中断。

  入参: 已解码的简写 string，形如 `<secretName> <host> [<host> ...]`。

  边界: 只做拆段与结构拼装，不校验 secretName 与 hosts 的取值合法性；这些由 definitions.ingressTLS 收口。

  返回值: 可 fromYaml 解析的 YAML map 字符串；缺少 hosts 时中断渲染。

  示例:
    {{- include "networking.ingressSpec.tls" "my-secret, *.foo.com, bar.com" }}
*/ -}}
{{- define "networking.ingressSpec.tls" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $value := trim (toString .) }}
  {{- if not $value }}
    {{- fail "[networking.ingressSpec.tls] value: must not be empty" }}
  {{- end }}
  {{- $segments := include "base.slice.cleanup" (list $value $const.SPLIT.SPACE_COMMA) | fromYamlArray }}
  {{- if lt (len $segments) 2 }}
    {{- fail (printf "[networking.ingressSpec.tls] value: '%s' must contain secretName and at least 1 host" $value) }}
  {{- end }}
  {{- toYaml (dict "hosts" (mustRest $segments) "secretName" (index $segments 0)) }}
{{- end }}
