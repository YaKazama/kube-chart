{{- /*
  校验数值是否满足下限或闭区间。

  行为:
    - 单值时原样返回；双值时校验不小于下限；三值时校验位于闭区间，min 或 max 可为 nil 省略对应边界。
    - 仅接受 int、int64、float64 组成的边界；非法输入立即中断渲染。

  入参: list [数值, 最小值, 最大值]；只传数值时不做范围校验，最大值可选；三值形式中最小值或最大值为 nil 时只校验另一侧。

  边界: 只执行数值区间校验，不转换类型、不定义业务字段范围；三值形式不允许同时省略 min 与 max。

  返回值: 校验通过的数值。

  示例:
    {{- include "base.int.range" (list 5) }}         // 5
    {{- include "base.int.range" (list 5 3) }}       // 5
    {{- include "base.int.range" (list 5 3 10) }}    // 5
    {{- include "base.int.range" (list 5 nil 10) }}  // 5
    {{- include "base.int.range" (list 5 nil 3) }}   // [base.int.range] num 5 not in (-∞, 3] (kind: int)
    {{- include "base.int.range" (list 5 10) }}      // [base.int.range] num 5 not in [10, +∞) (kind: int)
    {{- include "base.int.range" "abc" }}           // [base.int.range] parameter: must be slice type, got 'abc' (kind: string)
    {{- include "base.int.range" (list "abc" 3) }}  // [base.int.range] parameter 0 (num): expected number type, got 'abc' (kind: string)
*/ -}}
{{- define "base.int.range" -}}
  {{- /* 快速失败: 入参必须为 slice */ -}}
  {{- if not (kindIs "slice" .) }}
    {{- fail (printf "[base.int.range] parameter: must be slice type, got '%s'" (kindOf .)) }}
  {{- end }}

  {{- $len := len . }}
  {{- /* 快速失败: 长度必须为 1、2 或 3 */ -}}
  {{- if lt $len 1 }}
    {{- fail "[base.int.range] parameter: at least 1 element required, got 0" }}
  {{- end }}
  {{- if gt $len 3 }}
    {{- fail (printf "[base.int.range] parameter: at most 3 elements allowed (num, min, max), got '%d'" $len) }}
  {{- end }}

  {{- /* 快速失败: num 必须为数值类型 (int / int64 / float64), 使用 kindOf 一次获取, 避免重复反射 */ -}}
  {{- $num := index . 0 }}
  {{- $numType := kindOf $num }}
  {{- if not (or (eq $numType "int") (eq $numType "int64") (eq $numType "float64")) }}
    {{- fail (printf "[base.int.range] parameter 0 (num): expected number type, got '%v' (kind: %s)" $num $numType) }}
  {{- end }}

  {{- /* 单值场景: 原样返回, 无需额外校验 */ -}}
  {{- if eq $len 1 }}
    {{- $num }}

  {{- /* 双值场景: num 必须 >= min */ -}}
  {{- else if eq $len 2 }}
    {{- /* 快速失败: min 必须为数值类型 */ -}}
    {{- $min := index . 1 }}
    {{- $minType := kindOf $min }}
    {{- if not (or (eq $minType "int") (eq $minType "int64") (eq $minType "float64")) }}
      {{- fail (printf "[base.int.range] parameter 1 (min): expected number type, got '%v' (kind: %s)" $min $minType) }}
    {{- end }}
    {{- if ge $num $min }}
      {{- $num }}
    {{- else }}
      {{- fail (printf "[base.int.range] num %v not in [%v, +∞) (kind: %s)" $num $min $numType) }}
    {{- end }}

  {{- /* 三值场景: num 必须位于 [min, max] 闭区间；min 或 max 为 nil 时只校验另一侧 */ -}}
  {{- else if eq $len 3 }}
    {{- /* 快速失败: 非 nil 的 min 与 max 必须为数值类型，且至少提供一侧边界 */ -}}
    {{- $min := index . 1 }}
    {{- $max := index . 2 }}
    {{- $minType := kindOf $min }}
    {{- $maxType := kindOf $max }}
    {{- $hasMin := ne $minType "invalid" }}
    {{- $hasMax := ne $maxType "invalid" }}
    {{- if and $hasMin (not (or (eq $minType "int") (eq $minType "int64") (eq $minType "float64"))) }}
      {{- fail (printf "[base.int.range] parameter 1 (min): expected number type, got '%v' (kind: %s)" $min $minType) }}
    {{- end }}
    {{- if and $hasMax (not (or (eq $maxType "int") (eq $maxType "int64") (eq $maxType "float64"))) }}
      {{- fail (printf "[base.int.range] parameter 2 (max): expected number type, got '%v' (kind: %s)" $max $maxType) }}
    {{- end }}
    {{- if not (or $hasMin $hasMax) }}
      {{- fail "[base.int.range] parameter: at least one of min or max must be specified" }}
    {{- end }}
    {{- if and $hasMin $hasMax }}
      {{- if and (ge $num $min) (le $num $max) }}
        {{- $num }}
      {{- else }}
        {{- fail (printf "[base.int.range] num %v not in [%v, %v] (kind: %s)" $num $min $max $numType) }}
      {{- end }}
    {{- else if $hasMin }}
      {{- if ge $num $min }}
        {{- $num }}
      {{- else }}
        {{- fail (printf "[base.int.range] num %v not in [%v, +∞) (kind: %s)" $num $min $numType) }}
      {{- end }}
    {{- else }}
      {{- if le $num $max }}
        {{- $num }}
      {{- else }}
        {{- fail (printf "[base.int.range] num %v not in (-∞, %v] (kind: %s)" $num $max $numType) }}
      {{- end }}
    {{- end }}
  {{- end }}
{{- end }}


{{- /*
  校验 TCP 或 UDP 端口号是否位于 1–65535。

  行为: 接受 int/int64、无小数 float64 或纯无符号十进制整数字符串，经 base.int 归一化为整数后校验范围；小数 float64 与其他类型立即中断。

  入参: int、int64、无小数 float64 或纯无符号十进制整数字符串。

  边界: 只验证端口号数值，不区分协议、命名端口或端口冲突；不对小数做截断。

  返回值: 校验通过的 int。

  示例:
    {{- include "base.port" 8080 }}    // 8080
    {{- include "base.port" "8080" }} // 8080
    {{- include "base.port" 8080.0 }} // 8080
    {{- include "base.port" 8080.5 }} // [base.port] parameter: expected integer, got '8080.5' (kind: float64)
    {{- include "base.port" 0 }}       // [base.port] port 0 not in [1, 65535] (kind: int)
    {{- include "base.port" 99999 }}  // [base.port] port 99999 not in [1, 65535] (kind: int)
    {{- include "base.port" "abc" }}  // [base.port] parameter: expected integer string, got 'abc'
    {{- include "base.port" true }}   // [base.port] parameter: expected number or integer string, got 'true' (kind: bool)
*/ -}}
{{- define "base.port" -}}
  {{- /* 快速失败: 仅接受数值或字符串, 使用 kindOf 一次获取避免重复反射 */ -}}
  {{- $type := kindOf . }}
  {{- if not (or (eq $type "int") (eq $type "int64") (eq $type "float64") (eq $type "string")) }}
    {{- fail (printf "[base.port] parameter: expected number or integer string, got '%v' (kind: %s)" . $type) }}
  {{- end }}

  {{- /* 统一经 base.int 拒绝小数浮点并归一化整数或整数字符串 */ -}}
  {{- $val := int (include "base.int" .) }}
  {{- if and (ge $val 1) (le $val 65535) }}
    {{- $val }}
  {{- else }}
    {{- fail (printf "[base.port] port %v not in [1, 65535] (kind: %s)" $val $type) }}
  {{- end }}
{{- end }}


{{- /*
  校验并归一化 Unix 文件模式是否位于八进制 0000–0777（十进制 0–511）。

  行为: 数值先经 base.int 校验整数形态，再由 base.int.range 校验范围；字符串按 SYS.FILE_MODE 正则校验后，用 YAML 标量语义解析为十进制 int（八进制 0xxx 与十进制均按 YAML 1.1 规则解释）。

  入参: int、int64、无小数 float64，或八进制/十进制文件模式字符串。

  边界:
    - 只验证文件权限位，不处理 setuid、setgid、sticky bit 或文件系统语义。
    - 小数 float64 由 base.int 中断，不做截断。

  返回值: 十进制 int。

  示例:
    {{- include "base.fileMode" 493 }}      // 493
    {{- include "base.fileMode" "0755" }}  // 493
    {{- include "base.fileMode" "9" }}     // 9
    {{- include "base.fileMode" 1.5 }}     // [base.int] expected integer, got '1.5' (kind: float64)
    {{- include "base.fileMode" 999 }}     // [base.int.range] num 999 not in [0, 511] (kind: int)
    {{- include "base.fileMode" "9999" }}  // [base.fileMode] parameter: expected file mode string, got '9999' (kind: string)
    {{- include "base.fileMode" true }}    // [base.fileMode] parameter: expected number or file mode string, got 'true' (kind: bool)
*/ -}}
{{- define "base.fileMode" -}}
  {{- /* 快速失败: 仅接受数值或字符串 */ -}}
  {{- $type := kindOf . }}
  {{- if not (or (eq $type "int") (eq $type "int64") (eq $type "float64") (eq $type "string")) }}
    {{- fail (printf "[base.fileMode] parameter: expected number or file mode string, got '%v' (kind: %s)" . $type) }}
  {{- end }}

  {{- /* 数值分支: 先经 base.int 拒绝小数浮点，再委托 base.int.range 校验范围 */ -}}
  {{- if or (eq $type "int") (eq $type "int64") (eq $type "float64") }}
    {{- $val := int (include "base.int" .) }}
    {{- include "base.int.range" (list $val 0 511) }}

  {{- /* 字符串分支: 通过 SYS.FILE_MODE 正则校验格式, 再按 YAML 标量语义解析为十进制 int */ -}}
  {{- else }}
    {{- $const := include "base.env" "" | fromYaml }}
    {{- if not (mustRegexMatch $const.SYS.FILE_MODE .) }}
      {{- fail (printf "[base.fileMode] parameter: expected file mode string, got '%v' (kind: string)" .) }}
    {{- end }}
    {{- $_decoded := fromYaml (printf "v: %s" .) }}
    {{- int $_decoded.v }}
  {{- end }}
{{- end }}


{{- /*
  校验 IPv4 地址、IPv6 地址、域名或主机名候选地址。

  行为:
    - 默认使用 ip 模式；支持 ip（IPv4，可带 CIDR）、domain（仅域名）与 dns（严格 IPv4、IPv6 或域名）。
    - 使用 base.env 的网络正则；类型、模式或格式非法时立即中断渲染。

  入参: list [地址, 模式]；模式可选，默认为 ip。

  边界: ip 模式只接受 IPv4，domain 模式只接受域名，dns 模式不接受 CIDR；不支持 URL、端口或 DNS 解析。

  返回值: 校验通过的原字符串。

  示例:
    {{- include "base.net" (list "192.168.1.1" "ip") }}     // 192.168.1.1
    {{- include "base.net" (list "10.0.0.0/24" "ip") }}     // 10.0.0.0/24
    {{- include "base.net" (list "example.com" "domain") }} // example.com
    {{- include "base.net" (list "1.2.3.4" "dns") }}        // 1.2.3.4
    {{- include "base.net" (list "2001:db8::1" "dns") }}    // 2001:db8::1
    {{- include "base.net" (list "10.0.0.0/24" "dns") }}    // [base.net] dns mode: invalid value '10.0.0.0/24' (kind: string)
    {{- include "base.net" (list "1.2.3.4") }}              // 1.2.3.4 (默认 ip)
    {{- include "base.net" (list "bad" "ip") }}             // [base.net] ip mode: invalid value 'bad' (kind: string)
    {{- include "base.net" (list "1.2.3.4" "foo") }}        // [base.net] parameter 1 (mode): unknown mode 'foo' (kind: string)
    {{- include "base.net" (list nil "ip") }}               // [base.net] parameter 0 (value): expected string type, got '<nil>' (kind: nil)
    {{- include "base.net" "not-a-slice" }}                 // [base.net] parameter: must be slice type, got 'string'
*/ -}}
{{- define "base.net" -}}
  {{- /* 快速失败: 入参必须为 slice */ -}}
  {{- if not (kindIs "slice" .) }}
    {{- fail (printf "[base.net] parameter: must be slice type, got '%s'" (kindOf .)) }}
  {{- end }}

  {{- $len := len . }}
  {{- /* 快速失败: 长度必须为 1 或 2 */ -}}
  {{- if or (lt $len 1) (gt $len 2) }}
    {{- fail (printf "[base.net] parameter: must be list with 1 or 2 elements, got '%d'" $len) }}
  {{- end }}

  {{- /* 解析 value 与 mode (mode 默认 "ip") */ -}}
  {{- $value := index . 0 }}
  {{- $mode := "ip" }}
  {{- if ge $len 2 }}
    {{- $mode = default "ip" (index . 1) }}
  {{- end }}

  {{- /* 快速失败: value 必须为字符串 */ -}}
  {{- if not (kindIs "string" $value) }}
    {{- fail (printf "[base.net] parameter 0 (value): expected string type, got '%v' (kind: %s)" $value (kindOf $value)) }}
  {{- end }}

  {{- /* 快速失败: mode 必须为字符串 */ -}}
  {{- if not (kindIs "string" $mode) }}
    {{- fail (printf "[base.net] parameter 1 (mode): expected string type, got '%v' (kind: %s)" $mode (kindOf $mode)) }}
  {{- end }}

  {{- /* 按需加载正则常量, 仅注入本模板实际使用的键 */ -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* ip 模式: IPv4 + 可选 CIDR */ -}}
  {{- if eq $mode "ip" }}
    {{- if mustRegexMatch $const.NET.IP $value }}
      {{- $value }}
    {{- else }}
      {{- fail (printf "[base.net] ip mode: invalid value '%v' (kind: string)" $value) }}
    {{- end }}

  {{- /* domain 模式: 仅域名 */ -}}
  {{- else if eq $mode "domain" }}
    {{- if mustRegexMatch $const.NET.DOMAIN_NAME $value }}
      {{- $value }}
    {{- else }}
      {{- fail (printf "[base.net] domain mode: invalid value '%v' (kind: string)" $value) }}
    {{- end }}

  {{- /* dns 模式: 严格 IPv4、IPv6 或域名均可 */ -}}
  {{- else if eq $mode "dns" }}
    {{- if mustRegexMatch $const.NET.IPV4 $value }}
      {{- $value }}
    {{- else if mustRegexMatch $const.NET.IPV6 $value }}
      {{- $value }}
    {{- else if mustRegexMatch $const.NET.DOMAIN_NAME $value }}
      {{- $value }}
    {{- else }}
      {{- fail (printf "[base.net] dns mode: invalid value '%v' (kind: string)" $value) }}
    {{- end }}

  {{- /* 快速失败: 未知 mode */ -}}
  {{- else }}
    {{- fail (printf "[base.net] parameter 1 (mode): unknown mode '%v' (kind: string)" $mode) }}
  {{- end }}
{{- end }}


{{- /*
  归一化 IPv4/IPv6 host:port。

  行为:
    - 接受 IPv4、IPv4:port、IPv6、[IPv6] 与 [IPv6]:port。
    - 未提供端口时使用 defaultPort；defaultPort 为空或非法时视为非法。
    - IPv6 输出始终使用方括号。
    - strict=true 非法中断；strict=false 非法返回空字符串。

  入参: list [value, defaultPort, strict]；value 必填。

  边界: 只解析 IP 地址与端口，不解析域名、CIDR 或其他 host 形态。

  返回值: 归一化 host:port 字符串；非严格模式非法时为空字符串。

  示例:
    {{- include "base.net.hostPort" (list "10.0.2.15" "3260") }}        // 10.0.2.15:3260
    {{- include "base.net.hostPort" (list "2001:db8::1" "3260") }}      // [2001:db8::1]:3260
    {{- include "base.net.hostPort" (list "[2001:db8::1]:3260" "") }}   // [2001:db8::1]:3260
    {{- include "base.net.hostPort" (list "3260" "" false) }}           // (空)
*/ -}}
{{- define "base.net.hostPort" -}}
  {{- if not (kindIs "slice" .) }}
    {{- fail (printf "[base.net.hostPort] parameter: must be slice type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $len := len . }}
  {{- if or (lt $len 1) (gt $len 3) }}
    {{- fail (printf "[base.net.hostPort] parameter: count must be 1-3, format: '[value defaultPort strict]', got '%d'" $len) }}
  {{- end }}

  {{- $value := index . 0 }}
  {{- if not (kindIs "string" $value) }}
    {{- fail (printf "[base.net.hostPort] parameter 0 (value): expected string type, got '%v' (kind: %s)" $value (kindOf $value)) }}
  {{- end }}
  {{- $defaultPort := "" }}
  {{- if ge $len 2 }}
    {{- $defaultPort = index . 1 }}
    {{- if not (kindIs "string" $defaultPort) }}
      {{- fail (printf "[base.net.hostPort] parameter 1 (defaultPort): expected string type, got '%v' (kind: %s)" $defaultPort (kindOf $defaultPort)) }}
    {{- end }}
  {{- end }}
  {{- $strict := true }}
  {{- if ge $len 3 }}
    {{- $strict = index . 2 }}
    {{- if not (kindIs "bool" $strict) }}
      {{- fail (printf "[base.net.hostPort] parameter 2 (strict): expected bool type, got '%v' (kind: %s)" $strict (kindOf $strict)) }}
    {{- end }}
  {{- end }}

  {{- $const := include "base.env" "" | fromYaml }}
  {{- $text := trim $value }}
  {{- $host := "" }}
  {{- $port := "" }}
  {{- $isIPv6 := false }}
  {{- $valid := false }}

  {{- if hasPrefix "[" $text }}
    {{- $_parts := splitList "]" $text }}
    {{- if eq (len $_parts) 2 }}
      {{- $host = trimPrefix "[" (index $_parts 0) }}
      {{- $_rest := index $_parts 1 }}
      {{- if eq $_rest "" }}
        {{- $valid = mustRegexMatch $const.NET.IPV6 $host }}
        {{- $isIPv6 = $valid }}
      {{- else if hasPrefix ":" $_rest }}
        {{- $port = trim (trimPrefix ":" $_rest) }}
        {{- if and (mustRegexMatch $const.NET.IPV6 $host) (mustRegexMatch $const.TYPES.POSITIVE_INT $port) }}
          {{- $valid = true }}
          {{- $isIPv6 = true }}
        {{- end }}
      {{- end }}
    {{- end }}

  {{- else if mustRegexMatch $const.NET.IPV4 $text }}
    {{- $host = $text }}
    {{- $valid = true }}

  {{- else if mustRegexMatch $const.NET.IPV6 $text }}
    {{- $host = $text }}
    {{- $valid = true }}
    {{- $isIPv6 = true }}

  {{- else }}
    {{- $_parts := splitList ":" $text }}
    {{- if eq (len $_parts) 2 }}
      {{- $host = index $_parts 0 }}
      {{- $port = index $_parts 1 }}
      {{- if and (mustRegexMatch $const.NET.IPV4 $host) (mustRegexMatch $const.TYPES.POSITIVE_INT $port) }}
        {{- $valid = true }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- if $valid }}
    {{- if eq $port "" }}
      {{- $port = $defaultPort }}
    {{- end }}
    {{- if or (eq $port "") (not (mustRegexMatch $const.TYPES.POSITIVE_INT $port)) }}
      {{- $valid = false }}
    {{- end }}
  {{- end }}

  {{- if not $valid }}
    {{- if $strict }}
      {{- fail (printf "[base.net.hostPort] value: '%s' is not a valid IPv4/IPv6 host:port" $value) }}
    {{- else }}
      {{- "" }}
    {{- end }}
  {{- else if $isIPv6 }}
    {{- printf "[%s]:%s" $host $port }}
  {{- else }}
    {{- printf "%s:%s" $host $port }}
  {{- end }}
{{- end }}


{{- /*
  校验并归一化绝对、相对或 URI 路径。

  行为:
    - 通过 trim 与 clean 去除首尾空白并解析 .、.. 段。
    - abs 只接受绝对路径，rel 只接受相对路径，uri 可按需确保尾部斜杠。

  入参: list [路径, 模式, 保留尾部斜杠]；路径与模式必填，第三项仅用于 uri 模式。

  边界: 只进行字符串路径处理，不验证实际文件系统、URI scheme 或访问权限。

  返回值: 归一化后的路径字符串。

  示例:
    {{- include "base.path" (list "/var/log" "abs") }}        // /var/log
    {{- include "base.path" (list "/foo/../bar" "abs") }}     // /bar
    {{- include "base.path" (list "logs/app" "rel") }}        // logs/app
    {{- include "base.path" (list "logs/./app" "rel") }}      // logs/app
    {{- include "base.path" (list "/api" "uri") }}            // /api
    {{- include "base.path" (list "/api/" "uri") }}           // /api
    {{- include "base.path" (list "/api" "uri" true) }}       // /api/
    {{- include "base.path" (list "/api/" "uri" true) }}      // /api/
    {{- include "base.path" (list "rel/path" "abs") }}        // [base.path] abs mode: not an absolute path, got 'rel/path' (kind: string)
    {{- include "base.path" (list "/abs/path" "rel") }}       // [base.path] rel mode: not a relative path, got '/abs/path' (kind: string)
    {{- include "base.path" (list nil "abs") }}               // [base.path] parameter 0 (path): expected string type, got '<nil>' (kind: nil)
    {{- include "base.path" (list "/abs" "foo") }}            // [base.path] parameter 1 (mode): unknown mode 'foo' (kind: string)
    {{- include "base.path" "not-a-slice" }}                  // [base.path] parameter: must be slice type, got 'string'
*/ -}}
{{- define "base.path" -}}
  {{- /* 快速失败: 入参必须为 slice; 缓存 kindOf 结果以供错误消息复用, 避免重复反射 */ -}}
  {{- $rootType := kindOf . }}
  {{- if ne $rootType "slice" }}
    {{- fail (printf "[base.path] parameter: must be slice type, got '%s'" $rootType) }}
  {{- end }}

  {{- $len := len . }}
  {{- /* 快速失败: 长度必须为 2 或 3 */ -}}
  {{- if or (lt $len 2) (gt $len 3) }}
    {{- fail (printf "[base.path] parameter: must be list with 2 or 3 elements, got '%d'" $len) }}
  {{- end }}

  {{- /* 逐项提取并校验, 校验失败立即中止 (fail-fast), 后续参数不会被读取或检查 */ -}}
  {{- $path := index . 0 }}
  {{- $pathType := kindOf $path }}
  {{- if ne $pathType "string" }}
    {{- fail (printf "[base.path] parameter 0 (path): expected string type, got '%v' (kind: %s)" $path $pathType) }}
  {{- end }}

  {{- $mode := index . 1 }}
  {{- $modeType := kindOf $mode }}
  {{- if ne $modeType "string" }}
    {{- fail (printf "[base.path] parameter 1 (mode): expected string type, got '%v' (kind: %s)" $mode $modeType) }}
  {{- end }}

  {{- /* hasSuffix 可选, 默认 false; 仅在提供时校验类型 */ -}}
  {{- $hasSuffix := false }}
  {{- if ge $len 3 }}
    {{- $hasSuffix = index . 2 }}
  {{- end }}
  {{- $suffixType := kindOf $hasSuffix }}
  {{- if ne $suffixType "bool" }}
    {{- fail (printf "[base.path] parameter 2 (hasSuffix): expected bool type, got '%v' (kind: %s)" $hasSuffix $suffixType) }}
  {{- end }}

  {{- /* 归一化一次: trim 处理首尾空白, clean 解析 "." / ".." 段 */ -}}
  {{- $normalized := $path | trim | clean }}

  {{- /* 缓存 isAbs 结果, 供 abs / rel / uri 三个分支共享 (单次调用仅执行一个分支, 但布尔缓存保证 abs 判断与 rel 取反使用同一结果) */ -}}
  {{- $isAbs := isAbs $normalized }}

  {{- /* abs 模式: 必须为绝对路径 */ -}}
  {{- if eq $mode "abs" }}
    {{- if $isAbs }}
      {{- $normalized }}
    {{- else }}
      {{- fail (printf "[base.path] abs mode: not an absolute path, got '%v' (kind: %s)" $path $pathType) }}
    {{- end }}

  {{- /* rel 模式: 必须为相对路径 */ -}}
  {{- else if eq $mode "rel" }}
    {{- if not $isAbs }}
      {{- $normalized }}
    {{- else }}
      {{- fail (printf "[base.path] rel mode: not a relative path, got '%v' (kind: %s)" $path $pathType) }}
    {{- end }}

  {{- /* uri 模式: 必须为绝对路径, hasSuffix 控制尾部斜杠 */ -}}
  {{- else if eq $mode "uri" }}
    {{- if $isAbs }}
      {{- if and $hasSuffix (not (hasSuffix $normalized "/")) }}
        {{- printf "%s/" $normalized }}
      {{- else }}
        {{- $normalized }}
      {{- end }}
    {{- else }}
      {{- fail (printf "[base.path] uri mode: not an absolute path, got '%v' (kind: %s)" $path $pathType) }}
    {{- end }}

  {{- /* 快速失败: 未知 mode */ -}}
  {{- else }}
    {{- fail (printf "[base.path] parameter 1 (mode): unknown mode '%v' (kind: string)" $mode) }}
  {{- end }}
{{- end }}


{{- /*
  基于正则校验字符串，并返回 trim 后的值。

  行为: 先 trim，再使用调用方提供的非空正则匹配；任一校验失败立即中断渲染。

  入参: list [字符串, 正则]。

  边界: 不维护正则常量，也不解释正则对应的业务语义。

  返回值: trim 后且校验通过的字符串。

  示例:
    {{- include "base.string.verify" (list "abc123" "^[a-z]+\\d+$") }}  // abc123
    {{- include "base.string.verify" (list "  abc123  " "^[a-z]+\\d+$") }}  // abc123 (先 trim 再校验)
    {{- include "base.string.verify" (list "abc" "^[a-z]+\\d+$") }}     // [base.string.verify] parameter 0 (data): regex '^[a-z]+\d+$' does not match, got 'abc' (kind: string)
    {{- include "base.string.verify" (list "abc" "") }}                 // [base.string.verify] parameter 1 (regex): must not be empty
    {{- include "base.string.verify" (list 42 "x") }}                   // [base.string.verify] parameter 0 (data): expected string type, got '42' (kind: int)
    {{- include "base.string.verify" (list "abc" 42) }}                 // [base.string.verify] parameter 1 (regex): expected string type, got '42' (kind: int)
    {{- include "base.string.verify" (list "abc") }}                    // [base.string.verify] parameter: must be list with 2 elements, got '1'
    {{- include "base.string.verify" (list nil "x") }}                  // [base.string.verify] parameter 0 (data): expected string type, got '<nil>' (kind: invalid)
    {{- include "base.string.verify" "not-a-slice" }}                   // [base.string.verify] parameter: must be slice type, got 'string'
*/ -}}
{{- define "base.string.verify" -}}
  {{- /* 快速失败: 入参必须为 slice; 缓存 kindOf 结果以供错误消息复用, 避免重复反射 */ -}}
  {{- $rootType := kindOf . }}
  {{- if ne $rootType "slice" }}
    {{- fail (printf "[base.string.verify] parameter: must be slice type, got '%s'" $rootType) }}
  {{- end }}

  {{- $len := len . }}
  {{- /* 快速失败: 长度必须等于 2 */ -}}
  {{- if ne $len 2 }}
    {{- fail (printf "[base.string.verify] parameter: must be list with 2 elements, got '%d'" $len) }}
  {{- end }}

  {{- $data := index . 0 }}
  {{- $dataType := kindOf $data }}
  {{- if ne $dataType "string" }}
    {{- fail (printf "[base.string.verify] parameter 0 (data): expected string type, got '%v' (kind: %s)" $data $dataType) }}
  {{- end }}

  {{- $regex := index . 1 }}
  {{- $regexType := kindOf $regex }}
  {{- if ne $regexType "string" }}
    {{- fail (printf "[base.string.verify] parameter 1 (regex): expected string type, got '%v' (kind: %s)" $regex $regexType) }}
  {{- end }}

  {{- /* 快速失败: regex 不允许为空; 前置类型校验已保证 $regexType == "string", 错误消息无需重复打印类型 */ -}}
  {{- if eq $regex "" }}
    {{- fail "[base.string.verify] parameter 1 (regex): must not be empty" }}
  {{- end }}

  {{- /* 关键修复: 必须先 trim 后校验, 避免 data 包含首尾空白导致 mustRegexMatch 意外不匹配 */ -}}
  {{- $trimmed := trim $data }}
  {{- if mustRegexMatch $regex $trimmed }}
    {{- $trimmed }}
  {{- else }}
    {{- fail (printf "[base.string.verify] parameter 0 (data): regex '%s' does not match, got '%v' (kind: %s)" $regex $trimmed $dataType) }}
  {{- end }}
{{- end }}

{{- /*
  校验并归一化 CIDR 表示。

  行为:
    - 入参为 string；先去首尾空白，再按单个 / 拆分为地址段与前缀段，段数不为 2 时中断。
    - 地址段必须匹配 NET.IPV4 或 NET.IPV6，且不得包含 IPv6 zone 后缀 %。
    - 前缀段必须为无符号十进制整数，IPv4 上限 32、IPv6 上限 128，越界或非数字时中断。
    - 输出以十进制归一化前缀，前导零被折叠。

  边界:
    - 只校验形态与前缀范围，不做网络地址归零、不做包含关系判断、不做地址族混用判断。
    - 不接受裸 IP、多斜杠、带 zone 的 IPv6 或非 string 入参。

  入参: CIDR 字符串，形如 <address>/<prefix>。

  返回值: 去空白后的 <address>/<prefix> 字符串；非法入参中断渲染。

  示例:
    {{- include "base.net.cidr" "10.0.0.0/8" }}        // 10.0.0.0/8
    {{- include "base.net.cidr" "2001:db8::/64" }}     // 2001:db8::/64
    {{- include "base.net.cidr" "10.0.0.0/33" }}       // [base.net.cidr] cidr: prefix must be in [0, 32] for IPv4, got '33'
    {{- include "base.net.cidr" "10.0.0.1" }}          // [base.net.cidr] cidr: must contain exactly one '/' separator, got '10.0.0.1'
*/ -}}
{{- define "base.net.cidr" -}}
  {{- if not (kindIs "string" .) }}
    {{- fail (printf "[base.net.cidr] parameter: expected string type, got '%v' (kind: %s)" . (kindOf .)) }}
  {{- end }}

  {{- $const := include "base.env" "" | fromYaml }}
  {{- $value := trim . }}
  {{- $parts := splitList "/" $value }}
  {{- if ne (len $parts) 2 }}
    {{- fail (printf "[base.net.cidr] cidr: must contain exactly one '/' separator, got '%s'" $value) }}
  {{- end }}

  {{- $address := index $parts 0 }}
  {{- $prefix := index $parts 1 }}
  {{- if not (mustRegexMatch $const.TYPES.POSITIVE_INT $prefix) }}
    {{- fail (printf "[base.net.cidr] cidr: prefix must be an unsigned decimal integer, got '%s'" $prefix) }}
  {{- end }}

  {{- if contains "%" $address }}
    {{- fail (printf "[base.net.cidr] cidr: IPv6 zone suffix is not allowed, got '%s'" $address) }}
  {{- end }}

  {{- $limit := 0 }}
  {{- $family := "" }}
  {{- if mustRegexMatch $const.NET.IPV4 $address }}
    {{- $limit = 32 }}
    {{- $family = "IPv4" }}

  {{- else if mustRegexMatch $const.NET.IPV6 $address }}
    {{- $limit = 128 }}
    {{- $family = "IPv6" }}

  {{- end }}
  {{- if eq $family "" }}
    {{- fail (printf "[base.net.cidr] cidr: address must be a standard IPv4 or IPv6 address, got '%s'" $address) }}
  {{- end }}

  {{- $number := atoi $prefix }}
  {{- if gt $number $limit }}
    {{- fail (printf "[base.net.cidr] cidr: prefix must be in [0, %d] for %s, got '%s'" $limit $family $prefix) }}
  {{- end }}
  {{- printf "%s/%d" $address $number }}
{{- end }}


{{- /*
  判断 IPv4 CIDR 是否包含另一个 IPv4 CIDR。

  行为:
    - 入参为 list [cidr, value]，两项都必须通过 base.net.cidr 并解析为 IPv4 CIDR。
    - 把地址转换为 32 位整数后按 %032b 输出位串；value 前缀长度不小于 cidr 前缀长度，且两者前 cidr 位相同时返回 true。
    - 前缀为 /0 时前 0 位相等，结果恒为 true。

  边界:
    - 只处理 IPv4；任一项为 IPv6 或其他地址族时中断。
    - 回答子集关系，不判断地址族混用、不归零网络地址、不处理非 CIDR 输入。

  入参: list [cidr, value]，两项均为 IPv4 CIDR 字符串。

  返回值: 字符串 "true" 或 "false"；非法入参中断渲染。

  示例:
    {{- include "base.net.cidr.contains" (list "10.0.0.0/8" "10.1.0.0/16") }}   // true
    {{- include "base.net.cidr.contains" (list "10.0.0.0/8" "11.0.0.0/16") }}   // false
    {{- include "base.net.cidr.contains" (list "10.0.0.0/8" "10.0.0.0/4") }}     // false
    {{- include "base.net.cidr.contains" (list "2001:db8::/32" "2001:db8::/48") }} // [base.net.cidr.contains] cidr: must be IPv4 CIDR, got '2001:db8::/32'
*/ -}}
{{- define "base.net.cidr.contains" -}}
  {{- if not (kindIs "slice" .) }}
    {{- fail (printf "[base.net.cidr.contains] parameter: must be slice type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- if ne (len .) 2 }}
    {{- fail (printf "[base.net.cidr.contains] parameter: must contain 2 elements (cidr, value), got '%d'" (len .)) }}
  {{- end }}

  {{- $const := include "base.env" "" | fromYaml }}
  {{- $cidr := include "base.net.cidr" (index . 0) }}
  {{- $value := include "base.net.cidr" (index . 1) }}

  {{- $cidrParts := splitList "/" $cidr }}
  {{- $valueParts := splitList "/" $value }}
  {{- $cidrAddress := index $cidrParts 0 }}
  {{- $valueAddress := index $valueParts 0 }}
  {{- if not (mustRegexMatch $const.NET.IPV4 $cidrAddress) }}
    {{- fail (printf "[base.net.cidr.contains] cidr: must be IPv4 CIDR, got '%s'" $cidr) }}
  {{- end }}
  {{- if not (mustRegexMatch $const.NET.IPV4 $valueAddress) }}
    {{- fail (printf "[base.net.cidr.contains] value: must be IPv4 CIDR, got '%s'" $value) }}
  {{- end }}

  {{- $cidrPrefix := atoi (index $cidrParts 1) }}
  {{- $valuePrefix := atoi (index $valueParts 1) }}

  {{- /* 地址段转为 32 位位串: 四段八位组按 2^24、2^16、2^8、2^0 权重求和后以 %032b 展开，前缀位比较无需掩码运算。 */ -}}
  {{- $cidrOctets := splitList "." $cidrAddress }}
  {{- $valueOctets := splitList "." $valueAddress }}
  {{- $cidrBits := printf "%032b" (add (mul (atoi (index $cidrOctets 0)) 16777216) (mul (atoi (index $cidrOctets 1)) 65536) (mul (atoi (index $cidrOctets 2)) 256) (atoi (index $cidrOctets 3))) }}
  {{- $valueBits := printf "%032b" (add (mul (atoi (index $valueOctets 0)) 16777216) (mul (atoi (index $valueOctets 1)) 65536) (mul (atoi (index $valueOctets 2)) 256) (atoi (index $valueOctets 3))) }}

  {{- if and (ge $valuePrefix $cidrPrefix) (eq (substr 0 $cidrPrefix $cidrBits) (substr 0 $cidrPrefix $valueBits)) }}
    {{- "true" }}
  {{- else }}
    {{- "false" }}
  {{- end }}
{{- end }}
