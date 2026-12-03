{{- /*
  解码单个 YAML 标量并输出类型与文本表示。

  行为:
    - 入参必须是 string；空输入、null 与 ~ 输出 kind: invalid 与空 value。
    - 使用 fromYaml (printf "v: %s" .) 解码，保留原生 string、bool、int、int64、float64 类型边界。
    - string 输出解码后的字面值；bool 输出 true/false；int/int64 输出十进制整数。
    - float64 在整数值且位于 int64 范围时输出十进制整数，否则输出 printf "%v"。
    - map、list 与无法解析为单个标量的文本中断渲染。

  边界: 只做标量解码与类型分类；不执行目标类型校验、空值跳过或字段渲染。

  返回值: 可由 fromYaml 恢复的 map，含 kind 与 value；非法输入中断渲染。

  示例:
    {{- (include "base.scalar" "\"a\\nb\"" | fromYaml).value }}
*/ -}}
{{- define "base.scalar" -}}
  {{- if not (kindIs "string" .) }}
    {{- fail (printf "[base.scalar] parameter: must be string type, got '%v' (kind: %s)" . (kindOf .)) }}
  {{- end }}
  {{- if eq (trim .) "" }}
    {{- toYaml (dict "kind" "invalid" "value" "") }}
  {{- else }}
    {{- $_decoded := fromYaml (printf "v: %s" .) }}
    {{- if eq (include "base.isFromYamlError" $_decoded) "true" }}
      {{- fail (printf "[base.scalar] parameter: not a valid YAML scalar, got '%s'" .) }}
    {{- end }}
    {{- $_value := $_decoded.v }}
    {{- $_kind := kindOf $_value }}
    {{- if eq $_kind "invalid" }}
      {{- toYaml (dict "kind" "invalid" "value" "") }}
    {{- else if eq $_kind "string" }}
      {{- toYaml (dict "kind" "string" "value" $_value) }}
    {{- else if eq $_kind "bool" }}
      {{- toYaml (dict "kind" "bool" "value" (printf "%v" $_value)) }}
    {{- else if or (eq $_kind "int") (eq $_kind "int64") }}
      {{- toYaml (dict "kind" "int" "value" (printf "%d" $_value)) }}
    {{- else if eq $_kind "float64" }}
      {{- $text := printf "%v" $_value }}
      {{- if and (eq $_value (floor $_value)) (ge $_value -9223372036854775808.0) (lt $_value 9223372036854775808.0) }}
        {{- $text = printf "%.0f" $_value }}
      {{- end }}
      {{- toYaml (dict "kind" "float64" "value" $text) }}
    {{- else }}
      {{- fail (printf "[base.scalar] parameter: expected scalar, got '%s'" $_kind) }}
    {{- end }}
  {{- end }}
{{- end }}


{{- /*
  按 YAML 标量语义归一化布尔字段。

  行为:
    - 接受 raw string 或 list [raw, insensitive]；insensitive 缺省 false。
    - kind 为 invalid 时输出空字符串；bool 输出原值；string 经 trim 后按 insensitive 选择 lower，再交 base.bool。
    - 其他 kind 交 base.bool 产生其自身失败。
    - insensitive 必须为 bool。

  边界: 只做解码与大小写策略；布尔合法值判定由 base.bool 负责。

  返回值: true/false 文本或空字符串；非法输入中断渲染。

  示例:
    {{- include "base.scalar.bool" "true" }}
    {{- include "base.scalar.bool" (list "\"True\"" true) }}
*/ -}}
{{- define "base.scalar.bool" -}}
  {{- $raw := . }}
  {{- $insensitive := false }}
  {{- if kindIs "slice" . }}
    {{- if ne (len .) 2 }}
      {{- fail (printf "[base.scalar.bool] parameter: expected list length 2, got '%d'" (len .)) }}
    {{- end }}
    {{- $raw = index . 0 }}
    {{- $insensitive = index . 1 }}
  {{- end }}
  {{- if not (kindIs "string" $raw) }}
    {{- fail (printf "[base.scalar.bool] raw: must be string type, got '%v' (kind: %s)" $raw (kindOf $raw)) }}
  {{- end }}
  {{- if not (kindIs "bool" $insensitive) }}
    {{- fail (printf "[base.scalar.bool] insensitive: must be bool type, got '%v' (kind: %s)" $insensitive (kindOf $insensitive)) }}
  {{- end }}
  {{- $_scalar := include "base.scalar" $raw | fromYaml }}
  {{- if eq $_scalar.kind "invalid" }}
    {{- "" }}
  {{- else if eq $_scalar.kind "bool" }}
    {{- $_scalar.value }}
  {{- else if eq $_scalar.kind "string" }}
    {{- $text := trim $_scalar.value }}
    {{- if $insensitive }}
      {{- $text = lower $text }}
    {{- end }}
    {{- include "base.bool" $text }}
  {{- else }}
    {{- include "base.bool" $_scalar.value }}
  {{- end }}
{{- end }}


{{- /*
  按 YAML 标量语义归一化整数字段。

  行为:
    - 接受 raw string 或 list [raw, allowQuoted]；allowQuoted 缺省 true。
    - kind 为 invalid 时输出空字符串；int/int64 经 atoi 还原整数、float64 经 float64 还原数值后交 base.int；string 且允许时交 base.int (trim value)，不允许时交 base.int (trim raw) 以保留其失败边界；其他 kind 交 base.int。
    - allowQuoted 必须为 bool。

  边界: 只做解码与带引号策略；原生负值保持可用；无符号十进制整数形态、int64 范围与字段范围由 base.int/base.int.range 负责。

  返回值: 十进制整数文本或空字符串；非法输入中断渲染。

  示例:
    {{- include "base.scalar.int" "42" }}
    {{- include "base.scalar.int" "-1" }}   // -1
    {{- include "base.scalar.int" (list "\"42\"" false) }}
    {{- include "base.scalar.int" (list "\"-1\"" true) }} // [base.int] expected integer string, got '-1'
*/ -}}
{{- define "base.scalar.int" -}}
  {{- $raw := . }}
  {{- $allowQuoted := true }}
  {{- if kindIs "slice" . }}
    {{- if ne (len .) 2 }}
      {{- fail (printf "[base.scalar.int] parameter: expected list length 2, got '%d'" (len .)) }}
    {{- end }}
    {{- $raw = index . 0 }}
    {{- $allowQuoted = index . 1 }}
  {{- end }}
  {{- if not (kindIs "string" $raw) }}
    {{- fail (printf "[base.scalar.int] raw: must be string type, got '%v' (kind: %s)" $raw (kindOf $raw)) }}
  {{- end }}
  {{- if not (kindIs "bool" $allowQuoted) }}
    {{- fail (printf "[base.scalar.int] allowQuoted: must be bool type, got '%v' (kind: %s)" $allowQuoted (kindOf $allowQuoted)) }}
  {{- end }}
  {{- $_scalar := include "base.scalar" $raw | fromYaml }}
  {{- if eq $_scalar.kind "invalid" }}
    {{- "" }}
  {{- else if eq $_scalar.kind "string" }}
    {{- if $allowQuoted }}
      {{- include "base.int" (trim $_scalar.value) }}
    {{- else }}
      {{- include "base.int" (trim $raw) }}
    {{- end }}
  {{- else if eq $_scalar.kind "int" }}
    {{- include "base.int" (atoi $_scalar.value) }}
  {{- else if eq $_scalar.kind "float64" }}
    {{- include "base.int" (float64 $_scalar.value) }}
  {{- else }}
    {{- include "base.int" $_scalar.value }}
  {{- end }}
{{- end }}


{{- /*
  按 YAML 标量语义归一化 IntOrString 字段。

  行为:
    - 接受 raw string；kind 为 invalid 时输出空字符串。
    - string、int、float64 与其他标量输出解码后的文本并 trim；map 与 list 由 base.scalar 中断。

  边界: 只做解码与 trim；IntOrString 形态判定由调用方保留，避免改变既有失败来源。

  返回值: 整数或百分比文本；非标量输入中断渲染。

  示例:
    {{- include "base.scalar.rollingUpdate" "\"30%\"" }}
*/ -}}
{{- define "base.scalar.rollingUpdate" -}}
  {{- if not (kindIs "string" .) }}
    {{- fail (printf "[base.scalar.rollingUpdate] parameter: must be string type, got '%v' (kind: %s)" . (kindOf .)) }}
  {{- end }}
  {{- $_scalar := include "base.scalar" . | fromYaml }}
  {{- if eq $_scalar.kind "invalid" }}
    {{- "" }}
  {{- else }}
    {{- trim $_scalar.value }}
  {{- end }}
{{- end }}


{{- /*
  递归归一化结构中整数值 float64 的序列化形态。

  行为:
    - 入参必须是含 v 键的 dict；在单次遍历中构建归一化副本并写回 v，不修改输入 map 或 slice。
    - map 逐键递归构建新 map；slice 逐项递归构建新 slice；整数值 float64 在 int64 范围内替换为 int64。
    - 非整数 float64、int、int64、bool、string 与其他类型保持不变。

  边界: 只做数值类型归一化；不校验字段语义、不修改输入结构、不负责渲染。

  返回值: 无直接文本返回；调用方读取入参 dict 的 v。

  示例:
    {{- $ctx := dict "v" $value }}
    {{- include "base.normalize.numbers" $ctx }}
    {{- toYamlPretty $ctx.v }}
*/ -}}
{{- define "base.normalize.numbers" -}}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[base.normalize.numbers] parameter: must be dict type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- if not (hasKey . "v") }}
    {{- fail "[base.normalize.numbers] parameter: missing 'v' key" }}
  {{- end }}
  {{- $value := .v }}
  {{- if kindIs "map" $value }}
    {{- $normalized := dict }}
    {{- range $key, $item := $value }}
      {{- if or (kindIs "map" $item) (kindIs "slice" $item) }}
        {{- $child := dict "v" $item }}
        {{- include "base.normalize.numbers" $child }}
        {{- $_ := set $normalized $key $child.v }}
      {{- else if and (kindIs "float64" $item) (eq $item (floor $item)) (ge $item -9223372036854775808.0) (lt $item 9223372036854775808.0) }}
        {{- $_ := set $normalized $key (int64 $item) }}
      {{- else }}
        {{- $_ := set $normalized $key $item }}
      {{- end }}
    {{- end }}
    {{- $_ := set . "v" $normalized }}
  {{- else if kindIs "slice" $value }}
    {{- $normalized := list }}
    {{- range $item := $value }}
      {{- if or (kindIs "map" $item) (kindIs "slice" $item) }}
        {{- $child := dict "v" $item }}
        {{- include "base.normalize.numbers" $child }}
        {{- $normalized = append $normalized $child.v }}
      {{- else if and (kindIs "float64" $item) (eq $item (floor $item)) (ge $item -9223372036854775808.0) (lt $item 9223372036854775808.0) }}
        {{- $normalized = append $normalized (int64 $item) }}
      {{- else }}
        {{- $normalized = append $normalized $item }}
      {{- end }}
    {{- end }}
    {{- $_ := set . "v" $normalized }}
  {{- else if and (kindIs "float64" $value) (eq $value (floor $value)) (ge $value -9223372036854775808.0) (lt $value 9223372036854775808.0) }}
    {{- $_ := set . "v" (int64 $value) }}
  {{- end }}
{{- end }}
