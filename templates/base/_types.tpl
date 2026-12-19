{{- /*
  字典类型校验：空字典合法且渲染为 "{}"。

  行为:
    - 字典类型: 单次遍历构建归一化副本，再使用 toYamlPretty 渲染
    - 非字典类型: 渲染中断

  入参: map。

  边界: 仅验证并序列化 map，不递归校验键和值的业务语义，不修改调用方输入。

  返回值: YAML 字符串；非字典输入时中断渲染。

  示例:
    {{- include "base.map" (dict "a" "1" "b" "2") }}  // a: "1"
                                                       // b: "2"
    {{- include "base.map" (dict) }}                  // {}
*/ -}}
{{- define "base.map" -}}
  {{- if kindIs "map" . }}
    {{- $ctx := dict "v" . }}
    {{- include "base.normalize.numbers" $ctx }}
    {{- toYamlPretty $ctx.v }}
  {{- else }}
    {{- /* 快速失败: 非字典类型立即中断，避免下游 range 失效或类型假设被破坏 */ -}}
    {{- fail (printf "[base.map] expected map, got '%v' (kind: %s)" . (kindOf .)) }}
  {{- end }}
{{- end }}


{{- /*
  布尔类型校验与归一化：接受原生布尔值或任意大小写 true/false 字符串。

  行为:
    - bool 类型: 归一化为小写 "true" / "false" 文本
    - 字符串: 转小写后仅接受 "true" / "false" 并输出该小写文本
    - 其他类型或非法字符串: 渲染中断

  入参: bool，或任意大小写 "true" / "false" 字符串（不包含首尾空白，空白处理由 base.scalar.bool 负责）。

  边界: 不接受 yes/no、0/1、数字等其他布尔表示；不执行 trim 或 YAML 解码。

  返回值: 小写布尔字符串（"true" 或 "false"）；非法输入时中断渲染。

  示例:
    {{- include "base.bool" true }}      // true
    {{- include "base.bool" "True" }}    // true
    {{- include "base.bool" "FALSE" }}   // false
    {{- include "base.bool" "yes" }}     // [base.bool] expected bool or true/false string, got 'yes' (kind: string)
*/ -}}
{{- define "base.bool" -}}
  {{- if kindIs "bool" . }}
    {{- ternary "true" "false" . }}
  {{- else if kindIs "string" . }}
    {{- $text := lower . }}
    {{- if or (eq $text "true") (eq $text "false") }}
      {{- $text }}
    {{- else }}
      {{- /* 快速失败: 非法布尔字符串，避免下游解析失败 */ -}}
      {{- fail (printf "[base.bool] expected bool or true/false string, got '%v' (kind: %s)" . (kindOf .)) }}
    {{- end }}
  {{- else }}
    {{- /* 快速失败: 既非 bool 又非字符串，避免下游解析失败 */ -}}
    {{- fail (printf "[base.bool] expected bool or true/false string, got '%v' (kind: %s)" . (kindOf .)) }}
  {{- end }}
{{- end }}


{{- /*
  整数类型校验：接受 int/int64、无小数 float64 或无符号十进制整数字符串。

  行为:
    - int / int64: 通过 printf "%d" 转为十进制
    - float64: 仅当无小数部分且在 int64 范围内时转为十进制整数；小数或越界 float64 中断，不做四舍五入
    - 字符串: 先 trim；去除后必须全部为十进制数字（不接受符号与小数点），在 int64 范围内按十进制归一化为 int 文本（前导零折叠）；trim 后为空中断
    - 其他类型: 渲染中断

  入参: int、int64、无小数 float64 或无符号十进制整数字符串。

  边界:
    - 字符串与 float64 超出范围时中断并给出允许范围；字符串仅接受非负值，范围为 [0, 9223372036854775807]，负数只支持原生数字。
    - 业务范围仍由调用方或 base.int.range 负责。
    - Helm 将 YAML 整数解码为 float64 时按无小数 float64 接受；小数输入不被截断或取整。

  返回值: 数字字符串；非法输入时中断渲染。

  示例:
    {{- include "base.int" 42 }}     // 42
    {{- include "base.int" 3.0 }}    // 3
    {{- include "base.int" 3.7 }}    // [base.int] expected integer, got '3.7' (kind: float64)
    {{- include "base.int" "100" }}  // 100
    {{- include "base.int" " 0012 " }} // 12
    {{- include "base.int" "+3" }}   // [base.int] expected integer string, got '+3'
    {{- include "base.int" "1.5" }}  // [base.int] expected integer string, got '1.5'
    {{- include "base.int" "9223372036854775808" }} // [base.int] expected integer in range [0, 9223372036854775807], got '9223372036854775808'
*/ -}}
{{- define "base.int" -}}
  {{- $type := kindOf . }}

  {{- if or (eq $type "int") (eq $type "int64") }}
    {{- /* 整数类型: 直接格式化输出 */ -}}
    {{- printf "%d" . }}
  {{- else if eq $type "float64" }}
    {{- /* 无小数 float64 视为整数；小数输入中断，避免四舍五入 */ -}}
    {{- if ne . (floor .) }}
      {{- fail (printf "[base.int] expected integer, got '%v' (kind: float64)" .) }}
    {{- end }}
    {{- if or (ge . 9223372036854775808.0) (lt . -9223372036854775808.0) }}
      {{- fail (printf "[base.int] expected integer in range [-9223372036854775808, 9223372036854775807], got '%v' (kind: float64)" .) }}
    {{- end }}
    {{- printf "%.0f" . }}
  {{- else if eq $type "string" }}
    {{- $const := include "base.env" "" | fromYaml }}
    {{- /* 字符串: 先 trim，仅接受无符号十进制数字，按 int64 上界校验后归一化，避免 Sprig int 的八进制解释与静默溢出 */ -}}
    {{- $value := trim . }}
    {{- if eq $value "" }}
      {{- fail (printf "[base.int] expected integer string, got '%v'" .) }}
    {{- end }}
    {{- if mustRegexMatch $const.TYPES.POSITIVE_INT $value }}
      {{- $digits := $value }}
      {{- if mustRegexMatch $const.TYPES.ZERO $value }}
        {{- $digits = mustRegexReplaceAll $const.TYPES.ZERO $value "$2" | trim }}
      {{- end }}
      {{- if eq $digits "" }}
        {{- $digits = "0" }}
      {{- end }}
      {{- $limit := "9223372036854775807" }}
      {{- if or (gt (len $digits) (len $limit)) (and (eq (len $digits) (len $limit)) (gt $digits $limit)) }}
        {{- fail (printf "[base.int] expected integer in range [0, 9223372036854775807], got '%v'" .) }}
      {{- end }}
      {{- printf "%d" (atoi $digits) }}
    {{- else }}
      {{- fail (printf "[base.int] expected integer string, got '%v'" .) }}
    {{- end }}
  {{- else }}
    {{- /* 快速失败: 未知类型直接中断 */ -}}
    {{- fail (printf "[base.int] expected int/int64, integer-valued float64, or integer string, got '%v' (kind: %s)" . $type) }}
  {{- end }}
{{- end }}


{{- /*
  有符号整数类型校验：接受 int/int64、无小数 float64 或带符号十进制整数字符串。

  行为:
    - int / int64: 通过 printf "%d" 转为十进制
    - float64: 仅当无小数部分且在 int64 范围内时转为十进制整数；小数或越界 float64 中断，不做四舍五入
    - 字符串: 先 trim；去除后必须匹配 TYPES.INT（[+-]?[0-9]+），按符号、前导零与 int64 闭区间归一化为十进制整数字符串；trim 后为空、仅符号或非数字字符串中断
    - 其他类型: 渲染中断

  入参: int、int64、无小数 float64 或带符号十进制整数字符串。

  边界:
    - 字符串复用 TYPES.INT 校验形态、TYPES.ZERO 折叠前导零；去除 `+`，`-0` 与 `+0` 归一化为 `0`。
    - 取值范围为 int64 闭区间 [-9223372036854775808, 9223372036854775807]；越界字符串与 float64 中断并给出允许范围。
    - 业务范围仍由调用方或 base.int.range 负责；字符串与 float64 越界时以 [base.signedInt] 前缀中断。

  返回值: 十进制整数文本；非法输入时中断渲染。

  示例:
    {{- include "base.signedInt" 42 }}      // 42
    {{- include "base.signedInt" -42 }}     // -42
    {{- include "base.signedInt" 3.0 }}     // 3
    {{- include "base.signedInt" "0012" }}  // 12
    {{- include "base.signedInt" "+3" }}    // 3
    {{- include "base.signedInt" "-007" }}  // -7
    {{- include "base.signedInt" "-0" }}    // 0
    {{- include "base.signedInt" "1.5" }}   // [base.signedInt] expected integer string, got '1.5'
    {{- include "base.signedInt" "9223372036854775808" }} // [base.signedInt] expected integer in range [-9223372036854775808, 9223372036854775807], got '9223372036854775808'
*/ -}}
{{- define "base.signedInt" -}}
  {{- $type := kindOf . }}

  {{- if or (eq $type "int") (eq $type "int64") }}
    {{- printf "%d" . }}
  {{- else if eq $type "float64" }}
    {{- if ne . (floor .) }}
      {{- fail (printf "[base.signedInt] expected integer, got '%v' (kind: float64)" .) }}
    {{- end }}
    {{- if or (ge . 9223372036854775808.0) (lt . -9223372036854775808.0) }}
      {{- fail (printf "[base.signedInt] expected integer in range [-9223372036854775808, 9223372036854775807], got '%v' (kind: float64)" .) }}
    {{- end }}
    {{- printf "%.0f" . }}
  {{- else if eq $type "string" }}
    {{- $const := include "base.env" "" | fromYaml }}
    {{- $value := trim . }}
    {{- if or (eq $value "") (not (mustRegexMatch $const.TYPES.INT $value)) }}
      {{- fail (printf "[base.signedInt] expected integer string, got '%v'" .) }}
    {{- end }}
    {{- $sign := "" }}
    {{- $digits := $value }}
    {{- if mustRegexMatch $const.TYPES.ZERO $value }}
      {{- $sign = mustRegexReplaceAll $const.TYPES.ZERO $value "$1" }}
      {{- $digits = mustRegexReplaceAll $const.TYPES.ZERO $value "$2" }}
    {{- else if hasPrefix "-" $value }}
      {{- $sign = "-" }}
      {{- $digits = trimPrefix "-" $value }}
    {{- else if hasPrefix "+" $value }}
      {{- $digits = trimPrefix "+" $value }}
    {{- end }}
    {{- if eq $sign "+" }}
      {{- $sign = "" }}
    {{- end }}
    {{- if eq $digits "" }}
      {{- $digits = "0" }}
      {{- $sign = "" }}
    {{- end }}
    {{- $limit := "9223372036854775807" }}
    {{- if eq $sign "-" }}
      {{- $limit = "9223372036854775808" }}
    {{- end }}
    {{- if or (gt (len $digits) (len $limit)) (and (eq (len $digits) (len $limit)) (gt $digits $limit)) }}
      {{- fail (printf "[base.signedInt] expected integer in range [-9223372036854775808, 9223372036854775807], got '%v'" .) }}
    {{- end }}
    {{- printf "%s%s" $sign $digits }}
  {{- else }}
    {{- fail (printf "[base.signedInt] expected int/int64, integer-valued float64, or signed integer string, got '%v' (kind: %s)" . $type) }}
  {{- end }}
{{- end }}


{{- /*
  正整数类型校验：接受非负 int/int64、无小数 float64 或正整数字符串。

  行为:
    - int / int64 / float64: 必须 >= 0；float64 必须无小数部分，小数输入中断
    - 字符串: 委托 base.int 完成 trim、无符号十进制与 int64 范围校验，再确认非负
    - 其他类型: 渲染中断

  入参: 非负 int、int64、无小数 float64 或无符号十进制整数字符串。

  边界: 只保证非负整数，不承担业务字段的上限校验；不对小数做截断；带符号字符串由 base.int 中断。

  返回值: int（十进制）；非法输入时中断渲染。

  示例:
    {{- include "base.int.positive" 42 }}    // 42
    {{- include "base.int.positive" 3.0 }}   // 3
    {{- include "base.int.positive" 3.7 }}   // [base.int.positive] expected non-negative integer, got '3.7' (kind: float64)
    {{- include "base.int.positive" "100" }} // 100
    {{- include "base.int.positive" "-1" }}  // [base.int] expected integer string, got '-1'
    {{- include "base.int.positive" -1 }}    // [base.int.positive] expected non-negative integer, got '-1' (kind: int)
    {{- include "base.int.positive" "abc" }} // [base.int] expected integer string, got 'abc'
*/ -}}
{{- define "base.int.positive" -}}
  {{- $type := kindOf . }}

  {{- if or (eq $type "int") (eq $type "int64") (eq $type "float64") }}
    {{- if and (eq $type "float64") (ne . (floor .)) }}
      {{- fail (printf "[base.int.positive] expected non-negative integer, got '%v' (kind: float64)" .) }}
    {{- end }}
    {{- if ge (int .) 0 }}
      {{- int . }}
    {{- else }}
      {{- fail (printf "[base.int.positive] expected non-negative integer, got '%v' (kind: %s)" . $type) }}
    {{- end }}
  {{- else if eq $type "string" }}
    {{- int (include "base.int" .) }}
  {{- else }}
    {{- fail (printf "[base.int.positive] expected non-negative int/int64, integer-valued float64, or positive integer string, got '%v' (kind: %s)" . $type) }}
  {{- end }}
{{- end }}


{{- /*
  字符串类型校验：先 trim、后正则匹配，trim 后为空则快速失败。

  行为:
    - 非字符串类型: 渲染中断
    - trim 后空字符串: 渲染中断（避免空值穿透）
    - 匹配 TYPES.ZERO（如 "0000"、"-007"）: 折叠为单一前导零
    - 匹配 TYPES.OCTAL_HEX（如 "0x1F"、"0o755"）: 原样返回
    - 其他字符串: trim 后原样返回

  入参: 非空 string。

  边界: 不按 Kubernetes 或业务字段规则限制字符串内容。

  返回值: 字符串；非法输入或 trim 后为空时中断渲染。

  示例:
    {{- include "base.string" "0000" }}   // 0
    {{- include "base.string" "-007" }}   // -07
    {{- include "base.string" "0x1F" }}   // 0x1F
    {{- include "base.string" "  abc " }} // abc
    {{- include "base.string" "  0000  " }} // 0 (关键修复: 先 trim 再校验零模式)
    {{- include "base.string" 42 }}       // [base.string] expected string, got '42' (kind: int)
    {{- include "base.string" "   " }}    // [base.string] expected non-empty string
*/ -}}
{{- define "base.string" -}}
  {{- /* 步骤1: 拦截非字符串类型 */ -}}
  {{- if not (kindIs "string" .) }}
    {{- fail (printf "[base.string] expected string, got '%v' (kind: %s)" . (kindOf .)) }}
  {{- end }}

  {{- /* 步骤2: 先 trim 消除首尾空白，避免空白干扰正则匹配与零折叠 */ -}}
  {{- $trimmed := trim . }}

  {{- /* 步骤3: trim 后空字符串快速失败（已确定为 string，错误信息省略 kind） */ -}}
  {{- if eq $trimmed "" }}
    {{- fail "[base.string] expected non-empty string" }}
  {{- end }}

  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* 步骤4: 零模式匹配（可选符号 + 一个或多个 0 + 可选尾随数字），折叠为单一前导零 */ -}}
  {{- if mustRegexMatch $const.TYPES.ZERO $trimmed }}
    {{- mustRegexReplaceAll $const.TYPES.ZERO $trimmed "${1}0$2" }}
  {{- /* 步骤5: 八进制/十六进制前缀直通（"0x..." / "0o..."） */ -}}
  {{- else if mustRegexMatch $const.TYPES.OCTAL_HEX $trimmed }}
    {{- $trimmed }}
  {{- /* 步骤6: 默认原样返回（已 trim） */ -}}
  {{- else }}
    {{- $trimmed }}
  {{- end }}
{{- end }}


{{- /*
  切片类型校验：空切片合法且渲染为 "[]"。

  行为:
    - 切片类型: 单次遍历构建归一化副本，再使用 toYamlPretty 渲染
    - 非切片类型: 渲染中断

  入参: slice。

  边界: 仅验证并序列化 slice，不递归校验元素的业务语义，不修改调用方输入。

  返回值: YAML 字符串；非切片输入时中断渲染。

  示例:
    {{- include "base.slice" (list "a" "b" "c") }}  // - a
                                                     // - b
                                                     // - c
    {{- include "base.slice" (list) }}              // []
*/ -}}
{{- define "base.slice" -}}
  {{- if kindIs "slice" . }}
    {{- $ctx := dict "v" . }}
    {{- include "base.normalize.numbers" $ctx }}
    {{- toYamlPretty $ctx.v }}
  {{- else }}
    {{- /* 快速失败: 非切片类型直接中断，避免下游 range 失效 */ -}}
    {{- fail (printf "[base.slice] expected slice, got '%v' (kind: %s)" . (kindOf .)) }}
  {{- end }}
{{- end }}
