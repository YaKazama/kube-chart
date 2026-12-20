{{- /*
  渲染 gateway.networking.k8s.io/v1 的 HTTPHeaderFilter 字段片段。

  行为 (按 API 字段顺序):
    - set (HTTPHeader array，可选): 1～16 项；每项委托 gateway-api.definitions.httpHeader 校验并渲染；拒绝空白字符串、空对象与 null；空结果省略。
    - add (HTTPHeader array，可选): 1～16 项；每项委托 gateway-api.definitions.httpHeader 校验并渲染；拒绝空白字符串、空对象与 null；空结果省略。
    - remove (string array，可选): 1～16 项，每项为合法 header 名称；拒绝空白字符串、空对象与 null；空结果省略。
    - 同一 HTTPHeaderFilter 内同一 header 名称（大小写不敏感）只允许出现在一个动作中一次，重复或跨动作冲突时中断。

  边界: 只接收已归一化的 HTTPHeaderFilter 对象 map；数组元素为空白字符串、空对象或 null 时中断；非数组、元素类型或字段格式非法时中断。
  入参: HTTPHeaderFilter 对象 map，可包含 set、add 与 remove。
  返回值: 不含父键的 HTTPHeaderFilter YAML 字段片段；全部字段为空时返回空内容。

  示例:
    {{- include "gateway-api.definitions.httpHeaderFilter" (dict "set" (list (dict "name" "X-Foo" "value" "bar"))) }}
*/ -}}
{{- define "gateway-api.definitions.httpHeaderFilter" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $seen := dict }}

  {{- /* set（HTTPHeader array，可选）: 对象数组拒绝空白字符串、空对象与 null，去重后最多 16 项，校验名称唯一后渲染。 */ -}}
  {{- $_setParsed := include "base.get" (list . "set") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_setParsed) "true" }}
    {{- fail (printf "[gateway-api.definitions.httpHeaderFilter] set: %s" (mustFirst $_setParsed)) }}
  {{- end }}
  {{- $set := list }}
  {{- range $_i, $_item := $_setParsed }}
    {{- if kindIs "string" $_item }}
      {{- fail (printf "[gateway-api.definitions.httpHeaderFilter] set[%d]: expected object type, got 'string'" $_i) }}
    {{- else if kindIs "map" $_item }}
      {{- if not $_item }}
        {{- fail (printf "[gateway-api.definitions.httpHeaderFilter] set[%d]: object must not be empty" $_i) }}
      {{- end }}
    {{- else if kindIs "invalid" $_item }}
      {{- fail (printf "[gateway-api.definitions.httpHeaderFilter] set[%d]: expected object type, got 'null'" $_i) }}
    {{- else }}
      {{- fail (printf "[gateway-api.definitions.httpHeaderFilter] set[%d]: expected object type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}
    {{- $_header := include "gateway-api.definitions.httpHeader" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_header) "true" }}
      {{- fail (printf "[gateway-api.definitions.httpHeaderFilter] set[%d]: gateway-api.definitions.httpHeader returned invalid YAML" $_i) }}
    {{- end }}
    {{- if $_header }}
      {{- $_name := lower $_header.name }}
      {{- if hasKey $seen $_name }}
        {{- fail (printf "[gateway-api.definitions.httpHeaderFilter] set[%d]: duplicate header name '%s'" $_i $_name) }}
      {{- end }}
      {{- $_ := set $seen $_name "set" }}
      {{- $set = mustAppend $set $_header }}
    {{- end }}
  {{- end }}
  {{- $set = mustUniq $set }}
  {{- if gt (len $set) 16 }}
    {{- fail "[gateway-api.definitions.httpHeaderFilter] set: expected at most 16 entries" }}
  {{- end }}
  {{- if $set }}
    {{- include "base.field" (list "set" $set "base.slice") }}
  {{- end }}

  {{- /* add（HTTPHeader array，可选）: 对象数组拒绝空白字符串、空对象与 null，去重后最多 16 项，校验名称唯一后渲染。 */ -}}
  {{- $_addParsed := include "base.get" (list . "add") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_addParsed) "true" }}
    {{- fail (printf "[gateway-api.definitions.httpHeaderFilter] add: %s" (mustFirst $_addParsed)) }}
  {{- end }}
  {{- $add := list }}
  {{- range $_i, $_item := $_addParsed }}
    {{- if kindIs "string" $_item }}
      {{- fail (printf "[gateway-api.definitions.httpHeaderFilter] add[%d]: expected object type, got 'string'" $_i) }}
    {{- else if kindIs "map" $_item }}
      {{- if not $_item }}
        {{- fail (printf "[gateway-api.definitions.httpHeaderFilter] add[%d]: object must not be empty" $_i) }}
      {{- end }}
    {{- else if kindIs "invalid" $_item }}
      {{- fail (printf "[gateway-api.definitions.httpHeaderFilter] add[%d]: expected object type, got 'null'" $_i) }}
    {{- else }}
      {{- fail (printf "[gateway-api.definitions.httpHeaderFilter] add[%d]: expected object type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}
    {{- $_header := include "gateway-api.definitions.httpHeader" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_header) "true" }}
      {{- fail (printf "[gateway-api.definitions.httpHeaderFilter] add[%d]: gateway-api.definitions.httpHeader returned invalid YAML" $_i) }}
    {{- end }}
    {{- if $_header }}
      {{- $_name := lower $_header.name }}
      {{- if hasKey $seen $_name }}
        {{- fail (printf "[gateway-api.definitions.httpHeaderFilter] add[%d]: duplicate header name '%s'" $_i $_name) }}
      {{- end }}
      {{- $_ := set $seen $_name "add" }}
      {{- $add = mustAppend $add $_header }}
    {{- end }}
  {{- end }}
  {{- $add = mustUniq $add }}
  {{- if gt (len $add) 16 }}
    {{- fail "[gateway-api.definitions.httpHeaderFilter] add: expected at most 16 entries" }}
  {{- end }}
  {{- if $add }}
    {{- include "base.field" (list "add" $add "base.slice") }}
  {{- end }}

  {{- /* remove（string array，可选）: 字符串数组拒绝空白字符串、空对象与 null，去重后最多 16 项，每项为合法 header 名称并校验名称唯一。 */ -}}
  {{- $_removeParsed := include "base.get" (list . "remove") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_removeParsed) "true" }}
    {{- fail (printf "[gateway-api.definitions.httpHeaderFilter] remove: %s" (mustFirst $_removeParsed)) }}
  {{- end }}
  {{- $remove := list }}
  {{- range $_i, $_item := $_removeParsed }}
    {{- $name := "" }}
    {{- if kindIs "string" $_item }}
      {{- $name = trim $_item }}
      {{- if not $name }}
        {{- fail (printf "[gateway-api.definitions.httpHeaderFilter] remove[%d]: must not be empty" $_i) }}
      {{- end }}
    {{- else if kindIs "map" $_item }}
      {{- fail (printf "[gateway-api.definitions.httpHeaderFilter] remove[%d]: expected string type, got 'map'" $_i) }}
    {{- else if kindIs "invalid" $_item }}
      {{- fail (printf "[gateway-api.definitions.httpHeaderFilter] remove[%d]: expected string type, got 'null'" $_i) }}
    {{- else }}
      {{- fail (printf "[gateway-api.definitions.httpHeaderFilter] remove[%d]: expected string type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}
    {{- if or (gt (len (splitList "" $name)) 256) (not (mustRegexMatch $const.GATEWAY.GRPC_ROUTE.HEADER_NAME $name)) }}
      {{- fail (printf "[gateway-api.definitions.httpHeaderFilter] remove[%d]: expected a valid header name of 1 to 256 characters" $_i) }}
    {{- end }}
    {{- $_key := lower $name }}
    {{- if hasKey $seen $_key }}
      {{- fail (printf "[gateway-api.definitions.httpHeaderFilter] remove[%d]: duplicate header name '%s'" $_i $_key) }}
    {{- end }}
    {{- $_ := set $seen $_key "remove" }}
    {{- $remove = mustAppend $remove $name }}
  {{- end }}
  {{- $remove = mustUniq $remove }}
  {{- if gt (len $remove) 16 }}
    {{- fail "[gateway-api.definitions.httpHeaderFilter] remove: expected at most 16 entries" }}
  {{- end }}
  {{- if $remove }}
    {{- include "base.field" (list "remove" $remove "base.slice") }}
  {{- end }}
{{- end }}


{{- /*
  把 HTTPHeaderFilter 动作简写归一化为对象 map。

  行为:
    - 动作只接受 set、add 或 remove，输入不区分大小写并归一化为小写。
    - 括号内条目仅以空白分隔；set/add 条目使用 GATEWAY.GRPC_ROUTE.HEADER_PAIR 匹配 <name=value>。
    - remove 条目为 header 名称，允许写作 name 或 [name]；去除成对方括号后写入列表。
    - 不校验名称、值格式与数量上限，由 gateway-api.definitions.httpHeaderFilter 负责。

  边界: 动作、条目或括号格式非法，或括号内为空时中断。

  入参: dict，包含字段路径 key、动作 action 与括号内条目原文 value。
  返回值: 只包含目标动作字段的 HTTPHeaderFilter 对象 map YAML 字符串。

  示例:
    {{- include "gateway-api.definitions.httpHeaderFilter.normalize" (dict "key" "filters[0]" "action" "set" "value" "X-Foo=bar [X-Remove]") }}
*/ -}}
{{- define "gateway-api.definitions.httpHeaderFilter.normalize" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $key := .key }}
  {{- $action := include "base.string.enum" (list (trim .action) (list "set" "add" "remove")) }}
  {{- $content := trim .value }}
  {{- if not $content }}
    {{- fail (printf "[gateway-api.definitions.httpHeaderFilter] %s: expected at least one header entry" $key) }}
  {{- end }}
  {{- $entries := mustWithout (mustRegexSplit $const.SPLIT.SPACE $content -1) "" }}
  {{- $result := dict }}
  {{- if or (eq $action "set") (eq $action "add") }}
    {{- $headers := list }}
    {{- $pattern := $const.GATEWAY.GRPC_ROUTE.HEADER_PAIR }}
    {{- range $_i, $_entry := $entries }}
      {{- if not (mustRegexMatch $pattern $_entry) }}
        {{- fail (printf "[gateway-api.definitions.httpHeaderFilter] %s[%d]: invalid header entry %q. Expected <name=value>" $key $_i $_entry) }}
      {{- end }}
      {{- $_name := mustRegexReplaceAll $pattern $_entry "$1" | trim }}
      {{- $_value := mustRegexReplaceAll $pattern $_entry "$2" | trim }}
      {{- $headers = mustAppend $headers (dict "name" $_name "value" $_value) }}
    {{- end }}
    {{- $_ := set $result $action $headers }}
  {{- else }}
    {{- $headers := list }}
    {{- range $_i, $_entry := $entries }}
      {{- $name := trim $_entry }}
      {{- $open := hasPrefix "[" $name }}
      {{- $close := hasSuffix "]" $name }}
      {{- if and $open $close }}
        {{- $name = trim (trimSuffix "]" (trimPrefix "[" $name)) }}
      {{- else if or $open $close }}
        {{- fail (printf "[gateway-api.definitions.httpHeaderFilter] %s[%d]: invalid remove header name %q" $key $_i $_entry) }}
      {{- end }}
      {{- if not $name }}
        {{- fail (printf "[gateway-api.definitions.httpHeaderFilter] %s[%d]: remove header name must not be empty" $key $_i) }}
      {{- end }}
      {{- $headers = mustAppend $headers $name }}
    {{- end }}
    {{- $_ := set $result "remove" $headers }}
  {{- end }}
  {{- toYaml $result }}
{{- end }}
