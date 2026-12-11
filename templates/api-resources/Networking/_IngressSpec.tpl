{{- /*
  渲染 Kubernetes IngressSpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - defaultBackend (IngressBackend, 可选): 原生对象直接委托；字符串按 K8S.INGRESS_BACKEND 简写归一化后委托 definitions.ingressBackend。
    - ingressClassName (string, 可选): 缺失或 null 时不输出；显式空串由 base.get 中断；非空时以带引号标量输出。
    - rules (IngressRule array, 可选): 原生数组逐元素委托；对象形态按 host 键字典序把值字符串归一化为规则后委托 definitions.ingressRule。
    - tls (IngressTLS array, 可选): 为空时不输出；字符串元素按简写归一化，对象元素直接委托 definitions.ingressTLS。

  边界:
    - 只输出 defaultBackend、ingressClassName、rules、tls，不包含 spec 父键与 status。
    - defaultBackend 与 rules 至少提供一个，两者皆空时中断；rules 归一化后至少 1 条。
    - rules 与 tls 在输出前完成去重与去空。
    - 除四个字段及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - defaultBackend   (IngressBackend, 可选)             默认后端，对象或 `<resource|service> ...` 简写
    - ingressClassName (string, 可选)                     引用的 IngressClass 名称
    - rules            (IngressRule array|object, 可选)   主机与路径规则，对象形态为 `<host>: [简写, ...]`
    - tls              (IngressTLS array, 可选)           TLS 配置，元素可为对象或 `<secretName> <host> ...` 简写

  返回值: 可嵌入 Ingress 的 spec 下的 IngressSpec YAML 字段片段。

  示例:
    {{- include "networking.ingressSpec" (dict "defaultBackend" "service web 80") }}
*/ -}}
{{- define "networking.ingressSpec" -}}
  {{- $defaultBackendRaw := include "base.get" (list . "defaultBackend") | trim }}
  {{- $rulesRaw := include "base.get" (list . "rules") | trim }}
  {{- if and (not $defaultBackendRaw) (not $rulesRaw) }}
    {{- fail "[networking.ingressSpec] defaultBackend: required when rules is not set" }}
  {{- end }}

  {{- /* defaultBackend（IngressBackend, 可选）: 原生对象直接使用，字符串简写归一化后再委托渲染。 */ -}}
  {{- if $defaultBackendRaw }}
    {{- $defaultBackend := dict }}
    {{- $parsed := $defaultBackendRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $parsed) "true" }}
      {{- $shorthand := include "base.string.normalize" $defaultBackendRaw | trim }}
      {{- if not $shorthand }}
        {{- fail "[networking.ingressSpec] defaultBackend: required field is missing or empty" }}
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
          {{- if trim $_entry }}
            {{- $_parsed := include "networking.ingressSpec.rule" (dict "host" $_host "entry" $_entry) | fromYaml }}
            {{- if eq (include "base.isFromYamlError" $_parsed) "true" }}
              {{- fail (printf "[networking.ingressSpec] rules.%s: networking.ingressSpec.rule returned invalid YAML" $_host) }}
            {{- end }}
            {{- $paths = concat $paths (dig "http" "paths" (list) $_parsed) }}
          {{- end }}
        {{- end }}
        {{- if not $paths }}
          {{- fail (printf "[networking.ingressSpec] rules.%s: must contain at least 1 valid item" $_host) }}
        {{- end }}
        {{- $rules = mustAppend $rules (dict "host" (trim (toString $_host)) "http" (dict "paths" $paths)) }}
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
  把 IngressBackend 字符串简写归一化为原生对象。

  行为: 入参为已解码的简写文本；按 K8S.INGRESS_BACKEND 匹配，捕获组 1 与 2 必须为空（不允许前导 path 与 pathType）；`resource` 分支输出 `{resource: {name, kind[, apiGroup]}}`，`service` 分支输出 `{service: {name, port: {name|number}}}`；端口段为纯数字时写入 number，否则写入 name。

  入参: 已解码的简写 string，形如 `resource <name> <kind> [apiGroup]` 或 `service <name> <name|number>`。

  边界: 只做语法解析与分支归一化，不校验名称、端口与 apiGroup 的取值合法性；这些由下游结构模板收口。

  返回值: 可 fromYaml 解析的 YAML map 字符串；不匹配或带前导 path 时中断渲染。

  示例:
    {{- include "networking.ingressSpec.backend" "service web 80" }}       // service: {name: web, port: {number: "80"}}
    {{- include "networking.ingressSpec.backend" "resource cfg ConfigMap" }}
*/ -}}
{{- define "networking.ingressSpec.backend" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $value := trim (toString .) }}
  {{- if not $value }}
    {{- fail "[networking.ingressSpec.backend] value: must not be empty" }}
  {{- end }}
  {{- $pattern := $const.K8S.INGRESS_BACKEND }}
  {{- if not (mustRegexMatch $pattern $value) }}
    {{- fail (printf "[networking.ingressSpec.backend] value: does not match %s, got '%s'" $pattern $value) }}
  {{- end }}
  {{- if or (trim (mustRegexReplaceAll $pattern $value "$1")) (trim (mustRegexReplaceAll $pattern $value "$2")) }}
    {{- fail (printf "[networking.ingressSpec.backend] value: '%s' must not contain leading path or pathType" $value) }}
  {{- end }}

  {{- $result := dict }}
  {{- $resourceName := trim (mustRegexReplaceAll $pattern $value "$4") }}
  {{- if $resourceName }}
    {{- $reference := dict "name" $resourceName "kind" (trim (mustRegexReplaceAll $pattern $value "$5")) }}
    {{- $apiGroup := trim (mustRegexReplaceAll $pattern $value "$6") }}
    {{- if $apiGroup }}
      {{- $_ := set $reference "apiGroup" $apiGroup }}
    {{- end }}
    {{- $_ := set $result "resource" $reference }}

  {{- else }}
    {{- $port := trim (mustRegexReplaceAll $pattern $value "$9") }}
    {{- $portMap := dict }}
    {{- if mustRegexMatch $const.TYPES.POSITIVE_INT $port }}
      {{- $_ := set $portMap "number" $port }}
    {{- else }}
      {{- $_ := set $portMap "name" $port }}
    {{- end }}
    {{- $_ := set $result "service" (dict "name" (trim (mustRegexReplaceAll $pattern $value "$8")) "port" $portMap) }}
  {{- end }}
  {{- toYaml $result }}
{{- end }}


{{- /*
  把单条 IngressRule 简写归一化为原生对象。

  行为: 入参为 dict `{host, entry}`，entry 为已解码的 `<path> [pathType] <resource|service> ...` 文本；按 K8S.INGRESS_BACKEND 提取 path 与 pathType，省略 pathType 时取 Prefix；剥离前两段后把剩余文本交给 networking.ingressSpec.backend 解析后端；输出 `{host, http: {paths: [{path, pathType, backend}]}}`。

  入参: dict，键 host 为非空 string 主机名，键 entry 为非空 string 简写文本。

  边界: 只做语法解析、path 前导 `/` 校验与结构拼装，不校验 host 与后端字段的取值合法性；这些由 definitions.ingressRule 与下游结构模板收口；同一 host 的多条目聚合由 networking.ingressSpec 收口。

  返回值: 可 fromYaml 解析的 YAML map 字符串；path 缺失、不以 `/` 开头或后端不匹配时中断渲染。

  示例:
    {{- include "networking.ingressSpec.rule" (dict "host" "foo.com" "entry" "/api service web 80") }}
*/ -}}
{{- define "networking.ingressSpec.rule" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $host := trim (toString (index . "host")) }}
  {{- $value := trim (toString (index . "entry")) }}
  {{- if not $value }}
    {{- fail (printf "[networking.ingressSpec.rule] rules.%s: item must not be empty" $host) }}
  {{- end }}
  {{- $pattern := $const.K8S.INGRESS_BACKEND }}
  {{- if not (mustRegexMatch $pattern $value) }}
    {{- fail (printf "[networking.ingressSpec.rule] rules.%s: does not match %s, got '%s'" $host $pattern $value) }}
  {{- end }}
  {{- $path := trim (mustRegexReplaceAll $pattern $value "$1") }}
  {{- if not $path }}
    {{- fail (printf "[networking.ingressSpec.rule] rules.%s: path is required in '%s'" $host $value) }}
  {{- end }}
  {{- if not (hasPrefix "/" $path) }}
    {{- fail (printf "[networking.ingressSpec.rule] rules.%s: path '%s' must begin with '/'" $host $path) }}
  {{- end }}
  {{- $pathType := trim (mustRegexReplaceAll $pattern $value "$2") }}
  {{- $offset := 1 }}
  {{- if $pathType }}
    {{- $offset = 2 }}
  {{- else }}
    {{- $pathType = "Prefix" }}
  {{- end }}

  {{- $tokens := mustWithout (mustRegexSplit $const.SPLIT.SPACE_COMMA $value -1) "" }}
  {{- $backend := include "networking.ingressSpec.backend" (join "," (slice $tokens $offset)) | fromYaml }}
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
