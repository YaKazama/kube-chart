{{- /*
  解析并校验 Kubernetes 资源名称。

  行为:
    - 接受单一上下文，或 list [context, mode]。
    - context 为字典时，按 fullname > name 的优先级取值；两者均缺失或为空时立即失败，不生成默认值。
      取值经 base.string.normalize 按 YAML 标量语义解码，避免把 base.get 输出的引号带入名称。
    - 名称解析结果按模式标准化：默认模式转小写、去除空白、去除尾部连字符；`rbac` 仅去空白保留大小写；`clustertrustbundle` 保持原值；`ip` 去除首尾空白并转小写。
    - context 为字符串时，按同样规则标准化后直接校验。
    - mode 选择校验规则:
        "name"       RFC1035 Label（默认），最多 63 字符
        "rbac"       允许大小写字母、数字、点、下划线、中划线、冒号，最多 253 字符
        "clustertrustbundle" 冒号分隔的 RFC1123 子域名序列，最多 253 字符
        "apiservice" 至少包含一个点号；核心组形态为 "v1."，扩展组为 "<version>.<group>"，
                     每个点分段最多 63 字符且首尾为字母或数字，总长不超过 253
        "ip"         标准 IPv4 或标准 IPv6 字面量；拒绝含 "%" 的 zone 后缀，不设长度上限
        "label"      标签值规则，≤ 63 字符且首尾为字母或数字，中间允许 "-"、"_"、"."；
                     不匹配时返回空串，不中断渲染
    - 未知 mode 立即失败。
    - 除 label 外，不符合规则时立即失败。

  入参: map 或 string；也可传 list [上下文, 模式]，模式为 name、rbac、clustertrustbundle、apiservice、ip 或 label。

  边界: 仅生成和校验名称；不处理对象间的名称唯一性或引用关系。输出始终确定，名称缺失时中断渲染；
  label 模式在名称不满足标签值规则时返回空串，由调用方决定省略。

  返回值: 校验通过的标准化名称字符串；label 模式在不匹配时返回空串；其余非法入参中断渲染。

  示例:
    {{- include "base.name" (dict "fullname" "My-App") }}                       // my-app
    {{- include "base.name" (list (dict "name" "role:admin") "rbac") }}          // role:admin
    {{- include "base.name" (list (dict "name" "example.com:team:signer:abc") "clustertrustbundle") }} // example.com:team:signer:abc
    {{- include "base.name" (list "v1beta1.metrics.k8s.io" "apiservice") }}      // v1beta1.metrics.k8s.io
    {{- include "base.name" (list "v1." "label") }}                              // 空串：v1. 不是合法标签值
    {{- include "base.name" (list "2001:DB8::1" "ip") }}                        // 2001:db8::1
    {{- include "base.name" (dict "name" "bad_name") }}                         // [base.name] 'bad_name' does not match RFC1035 (...)
    {{- include "base.name" (dict) }}                                           // [base.name] name/fullname: required field is missing or empty
*/ -}}
{{- define "base.name" -}}
  {{- /* 区分单一入参与 list [context, mode] */ -}}
  {{- $ctx := . }}
  {{- $mode := "name" }}
  {{- if kindIs "slice" . }}
    {{- $ctx = index . 0 }}
    {{- if ge (len .) 2 }}
      {{- $mode = index . 1 }}
    {{- end }}
  {{- end }}

  {{- /* mode 类型校验: 仅接受 string 类型, 其他类型立即失败 */ -}}
  {{- if ne (kindOf $mode) "string" }}
    {{- fail (printf "[base.name] parameter 1 (mode): expected string type, got '%v' (kind: %s)" $mode (kindOf $mode)) }}
  {{- end }}

  {{- /* 解析原始名称; 先按 YAML 标量语义解码 base.get 的输出, 再统一标准化 (小写 + 去空白 + 去尾连字符), rbac 模式仅去空白保留大小写, ip 模式保留内部空白 */ -}}
  {{- $name := "" }}
  {{- $ctxType := kindOf $ctx }}
  {{- if eq $ctxType "map" }}
    {{- /* 纯空白视为缺失：trim 只参与空值判定与 name 回退，最终输出仍由 nospace 统一去空白。 */ -}}
    {{- $_fullname := include "base.string.normalize" (include "base.get" (list $ctx "fullname" (dict "type" "toString"))) | trim }}
    {{- $_name := include "base.string.normalize" (include "base.get" (list $ctx "name" (dict "type" "toString"))) | trim }}
    {{- $raw := coalesce $_fullname $_name }}
    {{- if not $raw }}
      {{- fail "[base.name] name/fullname: required field is missing or empty" }}
    {{- end }}
    {{- if eq $mode "rbac" }}
      {{- $name = $raw | nospace }}
    {{- else if eq $mode "clustertrustbundle" }}
      {{- $name = $raw }}
    {{- else if eq $mode "ip" }}
      {{- $name = $raw | trim | lower }}
    {{- else }}
      {{- $name = $raw | lower | nospace | trimSuffix "-" }}
    {{- end }}
  {{- else if eq $ctxType "string" }}
    {{- if eq $mode "rbac" }}
      {{- $name = $ctx | nospace }}
    {{- else if eq $mode "clustertrustbundle" }}
      {{- $name = $ctx | trim }}
    {{- else if eq $mode "ip" }}
      {{- $name = $ctx | trim | lower }}
    {{- else }}
      {{- $name = $ctx | lower | nospace | trimSuffix "-" }}
    {{- end }}
  {{- else }}
    {{- fail (printf "[base.name] unsupported context type, got '%v' (kind: %s)" $ctx $ctxType) }}
  {{- end }}

  {{- /* 加载 base.env 中的正则常量 */ -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* 根据 mode 选择校验规则与长度限制 */ -}}
  {{- $regex := "" }}
  {{- $modeLabel := "" }}
  {{- $maxLen := 0 }}
  {{- if eq $mode "name" }}
    {{- $regex = $const.RFC.RFC1035 }}
    {{- $modeLabel = "RFC1035" }}
    {{- $maxLen = 63 }}
  {{- else if eq $mode "rbac" }}
    {{- $regex = $const.RFC.RFC1035_RBAC }}
    {{- $modeLabel = "RFC1035_RBAC" }}
    {{- $maxLen = 253 }}
  {{- else if eq $mode "apiservice" }}
    {{- $regex = $const.RFC.APISERVICE }}
    {{- $modeLabel = "APISERVICE" }}
    {{- $maxLen = 253 }}
  {{- else if eq $mode "clustertrustbundle" }}
    {{- $regex = $const.RFC.CLUSTER_TRUST_BUNDLE }}
    {{- $modeLabel = "ClusterTrustBundle" }}
    {{- $maxLen = 253 }}
  {{- else if eq $mode "ip" }}
    {{- if contains "%" $name }}
      {{- fail (printf "[base.name] '%s' contains a zone suffix, expected a plain IPv4 or IPv6 address" $name) }}
    {{- end }}
    {{- if not (or (mustRegexMatch $const.NET.IPV4 $name) (mustRegexMatch $const.NET.IPV6 $name)) }}
      {{- fail (printf "[base.name] '%s' does not match IPV4 or IPV6 (%s | %s)" $name $const.NET.IPV4 $const.NET.IPV6) }}
    {{- end }}
  {{- else if eq $mode "label" }}
    {{- $regex = $const.RFC.LABEL_VALUE }}
    {{- $modeLabel = "LABEL_VALUE" }}
  {{- else }}
    {{- fail (printf "[base.name] unknown mode '%s', expected one of: name, rbac, clustertrustbundle, apiservice, ip, label" $mode) }}
  {{- end }}

  {{- /* 正则校验；ip 模式已在选择分支内完成校验；label 模式以空串表示不匹配，供调用方省略标签，其余模式中断 */ -}}
  {{- if and (ne $mode "ip") (not (mustRegexMatch $regex $name)) }}
    {{- if eq $mode "label" }}
      {{- $name = "" }}
    {{- else }}
      {{- fail (printf "[base.name] '%s' does not match %s (%s)" $name $modeLabel $regex) }}
    {{- end }}
  {{- end }}

  {{- /* 长度校验: name 最多 63，rbac/apiservice/clustertrustbundle 最多 253 */ -}}
  {{- if and (gt $maxLen 0) (gt (len $name) $maxLen) }}
    {{- fail (printf "[base.name] '%s' exceeds %d characters" $name $maxLen) }}
  {{- end }}

  {{- $name }}
{{- end }}

{{- /*
  解析并校验 Kubernetes namespace。

  行为:
    - 接受字符串或字典上下文。
    - 字符串时直接作为 namespace 值，标准化后（转小写、去空白、去尾连字符）校验。
    - 字典时按 namespace > "default" 优先级取值；取值经 base.string.normalize 按 YAML 标量语义解码，再标准化校验。
    - 必须符合 RFC1123 DNS Label 规范（最多 63 字符）。
    - 不符合规则或类型非法时立即失败。

  入参: 包含 namespace 的 map，或直接使用的 string。

  边界: 仅标准化和校验 namespace；不验证命名空间是否实际存在。

  返回值: 校验通过的标准化 namespace 字符串；非法入参中断渲染。

  示例:
    {{- include "base.namespace" "My-NS" }}                    // my-ns
    {{- include "base.namespace" (dict "namespace" "Prod ") }} // prod
    {{- include "base.namespace" . }}                          // 从上下文取值
    {{- include "base.namespace" "bad_ns" }}                   // [base.namespace] namespace: 'bad_ns' does not match RFC1123 (...)
*/ -}}
{{- define "base.namespace" -}}
{{- $const := include "base.env" "" | fromYaml }}
  {{- $namespace := "default" }}
  {{- $ctxType := kindOf . }}
  {{- if eq $ctxType "string" }}
    {{- $namespace = . | lower | nospace | trimSuffix "-" }}
  {{- else if eq $ctxType "map" }}
    {{- $_ns := include "base.string.normalize" (include "base.get" (list . "namespace")) }}
    {{- $namespace = coalesce $_ns "default" | lower | nospace | trimSuffix "-" }}
  {{- else }}
    {{- fail (printf "[base.namespace] context: expected map or string type, got '%v' (kind: %s)" . $ctxType) }}
  {{- end }}

  {{- /* 加载正则常量并校验 */ -}}
  {{- if not (mustRegexMatch $const.RFC.RFC1123 $namespace) }}
    {{- fail (printf "[base.namespace] namespace: '%s' does not match RFC1123 (%s)" $namespace $const.RFC.RFC1123) }}
  {{- end }}

  {{- /* 长度校验: RFC1123 label 最多 63 字符 */ -}}
  {{- if gt (len $namespace) 63 }}
    {{- fail (printf "[base.namespace] namespace: '%s' exceeds 63 characters" $namespace) }}
  {{- end }}

  {{- $namespace }}
{{- end }}


{{- /*
  按 RFC 规则校验字符串。

  行为:
    - 接受字符串或 list [value, mode]。
    - 字符串时使用默认 mode = "1035" (RFC1035 Label)。
    - list 时按 mode 选择校验规则:
        "1035"    RFC1035 Label，最多 63 字符
        "1123"    RFC1123 Label (DNS Label)，最多 63 字符
        "1123sub" RFC1123 Subdomain (DNS Subdomain)，最多 253 字符，允许点分段
        "rbac"    RBAC Subject 风格 (RFC1035_RBAC)，最多 253 字符
    - 未知 mode 或非字符串入参立即失败。
    - 不符合规则时立即失败。

  入参: string；也可传 list [值, 模式]，模式为 1035、1123、1123sub 或 rbac。

  边界: 只校验本模板支持的 RFC 模式，不规范化输入内容。

  返回值: 校验通过的字符串；非法入参中断渲染。

  示例:
    {{- include "base.rfc" "my-app" }}                                       // my-app
    {{- include "base.rfc" (list "v1beta1.metrics.k8s.io" "1123sub") }}      // v1beta1.metrics.k8s.io
    {{- include "base.rfc" (list "app.config" "1123sub") }}                  // app.config
    {{- include "base.rfc" (list "role:admin" "rbac") }}                     // role:admin
    {{- include "base.rfc" "bad_name" }}                                     // [base.rfc] value: 'bad_name' does not match RFC1035 (...)
*/ -}}
{{- define "base.rfc" -}}
{{- $const := include "base.env" "" | fromYaml }}
  {{- $value := . }}
  {{- $mode := "1035" }}
  {{- if kindIs "slice" . }}
    {{- if eq (len .) 0 }}
      {{- fail "[base.rfc] parameter: empty list is not allowed" }}
    {{- end }}
    {{- $value = index . 0 }}
    {{- if ge (len .) 2 }}
      {{- $mode = index . 1 }}
    {{- end }}
  {{- end }}

  {{- /* 入参类型校验 */ -}}
  {{- if not (kindIs "string" $value) }}
    {{- fail (printf "[base.rfc] value: expected string type, got '%v' (kind: %s)" $value (kindOf $value)) }}
  {{- end }}
  {{- if not (kindIs "string" $mode) }}
    {{- fail (printf "[base.rfc] mode: expected string type, got '%v' (kind: %s)" $mode (kindOf $mode)) }}
  {{- end }}

  {{- /* 加载正则常量并按 mode 选择校验规则与长度限制 */ -}}
  {{- $regex := "" }}
  {{- $modeLabel := "" }}
  {{- $maxLen := 0 }}
  {{- if eq $mode "1035" }}
    {{- $regex = $const.RFC.RFC1035 }}
    {{- $modeLabel = "RFC1035" }}
    {{- $maxLen = 63 }}
  {{- else if eq $mode "1123" }}
    {{- $regex = $const.RFC.RFC1123 }}
    {{- $modeLabel = "RFC1123" }}
    {{- $maxLen = 63 }}
  {{- else if eq $mode "1123sub" }}
    {{- $regex = $const.RFC.RFC1123_SUBDOMAIN }}
    {{- $modeLabel = "RFC1123 Subdomain" }}
    {{- $maxLen = 253 }}
  {{- else if eq $mode "rbac" }}
    {{- $regex = $const.RFC.RFC1035_RBAC }}
    {{- $modeLabel = "RFC1035_RBAC" }}
    {{- $maxLen = 253 }}
  {{- else }}
    {{- fail (printf "[base.rfc] mode: unknown mode '%s', expected one of: 1035, 1123, 1123sub, rbac" $mode) }}
  {{- end }}

  {{- /* 空字符串拦截 */ -}}
  {{- if eq $value "" }}
    {{- fail (printf "[base.rfc] value: empty string is not allowed for %s" $modeLabel) }}
  {{- end }}

  {{- /* 正则校验 */ -}}
  {{- if not (mustRegexMatch $regex $value) }}
    {{- fail (printf "[base.rfc] value: '%s' does not match %s (%s)" $value $modeLabel $regex) }}
  {{- end }}

  {{- /* 长度校验 */ -}}
  {{- if gt (len $value) $maxLen }}
    {{- fail (printf "[base.rfc] value: '%s' exceeds %d characters" $value $maxLen) }}
  {{- end }}

  {{- $value }}
{{- end }}


{{- /*
  校验 Kubernetes 标签键语法并返回原值。

  行为: 入参为 list [标签键, 调用方模板名, 调用方字段路径]；先 trim，再按单个斜杠拆分为可选的 prefix 段与必填的 name 段；标签键不是 string、段数超过 2、name 段不满足 KEY_NAME_FOR_APPS、prefix 段不满足 KEY_PREFIX_FOR_APPS 或 prefix 段超过 253 字符时立即中断渲染。

  入参: list [标签键, 调用方模板名, 调用方字段路径]；标签键为 string，可带首尾空白与可选 `<prefix>/` 前缀；后两项为非空 string。

  边界: 只校验语法，不判断标签键是否存在于对象，也不解析标签值；失败消息统一使用调用方模板名与字段路径，不保留本模板或 base.string.verify 的消息前缀。

  返回值: trim 后且校验通过的标签键字符串。

  示例:
    {{- include "base.labelKey" (list "app.kubernetes.io/name" "definitions.foo" "key") }}  // app.kubernetes.io/name
    {{- include "base.labelKey" (list "zone" "definitions.foo" "key") }}                  // zone
    {{- include "base.labelKey" (list "a/b/c" "definitions.foo" "key") }}                 // [definitions.foo] key: 'a/b/c' allows at most one '/' separator
    {{- include "base.labelKey" (list "-zone" "definitions.foo" "key") }}                 // [definitions.foo] key: '-zone' does not match label key name syntax
    {{- include "base.labelKey" (list 42 "definitions.foo" "key") }}                      // [base.labelKey] parameter 0 (key): expected string type, got '42' (kind: int)
*/ -}}
{{- define "base.labelKey" -}}
{{- $const := include "base.env" "" | fromYaml }}
  {{- /* 快速失败: 入参必须为长度 3 的 slice，模板名与字段路径必须为非空 string */ -}}
  {{- if not (and (kindIs "slice" .) (eq (len .) 3)) }}
    {{- fail (printf "[base.labelKey] parameter: expected list with 3 elements (key, template, path), got '%v' (kind: %s)" . (kindOf .)) }}
  {{- end }}

  {{- $key := index . 0 }}
  {{- $template := index . 1 }}
  {{- $path := index . 2 }}
  {{- range $_i, $_v := list $template $path }}
    {{- if not (and (kindIs "string" $_v) $_v) }}
      {{- fail (printf "[base.labelKey] parameter %d: expected non-empty string, got '%v' (kind: %s)" (add1 $_i) $_v (kindOf $_v)) }}
    {{- end }}
  {{- end }}

  {{- if not (kindIs "string" $key) }}
    {{- fail (printf "[base.labelKey] parameter 0 (key): expected string type, got '%v' (kind: %s)" $key (kindOf $key)) }}
  {{- end }}

  {{- $value := trim $key }}

  {{- /* 按单个斜杠拆分; 段数超过 2 立即中断 */ -}}
  {{- $segments := splitList "/" $value }}
  {{- if gt (len $segments) 2 }}
    {{- fail (printf "[%s] %s: '%s' allows at most one '/' separator" $template $path $value) }}
  {{- end }}

  {{- /* name 段校验: 首尾字母或数字，中间允许 -、_、.，1-63 字符 */ -}}
  {{- if not (mustRegexMatch $const.K8S.SELECTOR.KEY_NAME_FOR_APPS (mustLast $segments)) }}
    {{- fail (printf "[%s] %s: '%s' does not match label key name syntax" $template $path $value) }}
  {{- end }}

  {{- /* prefix 段校验: 点分隔小写 DNS 标签，总长不超过 253 字符 */ -}}
  {{- if eq (len $segments) 2 }}
    {{- $prefix := mustFirst $segments }}
    {{- if not (mustRegexMatch $const.K8S.SELECTOR.KEY_PREFIX_FOR_APPS $prefix) }}
      {{- fail (printf "[%s] %s: '%s' does not match label key prefix syntax" $template $path $value) }}
    {{- end }}
    {{- if gt (len $prefix) 253 }}
      {{- fail (printf "[%s] %s: prefix '%s' exceeds 253 characters" $template $path $prefix) }}
    {{- end }}
  {{- end }}

  {{- $value }}
{{- end }}


{{- /*
  生成符合 RFC1035 的 chart 名称。

  行为:
    - 优先使用 .Chart.Name 和 .Chart.Version 拼接，格式为 "name-version"。
    - 将 "+" 替换为 "_"，截断至 63 字符，移除所有尾部连字符。
    - 若 .Chart 信息缺失，生成 "chart-" 前缀 + 8 位随机小写字母。

  入参: Helm 上下文；读取 .Chart.Name 与 .Chart.Version。

  边界: 只生成标签使用的 chart 名称；Chart 元数据缺失时使用随机后备名称。

  返回值: 符合 RFC1035 的 chart 名称字符串（最多 63 字符）

  示例:
    {{- include "base.chart" . }}  // my-app-1.0.0 或 chart-a1b2c3d4
*/ -}}
{{- define "base.chart" -}}
  {{- if and .Chart .Chart.Name .Chart.Version }}
    {{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
  {{- else }}
    {{- printf "chart-%s" (randAlpha 8 | lower) }}
  {{- end }}
{{- end }}


{{- /*
  生成 Helm 标准标签（YAML 格式字符串，可通过 fromYaml 解析为字典）。参考 https://helm.sh/docs/chart_best_practices/labels/#standard-labels

  行为:
    - 输出 helm.sh/chart 与 app.kubernetes.io/managed-by 两个标准标签。
    - helm.sh/chart: 调用 base.chart 生成。
    - app.kubernetes.io/managed-by: 优先使用 .Release.Service，缺失时用 "Helm" 兜底。
    - 所有值均加双引号，确保 fromYaml 解析为字符串类型。

  入参: Helm 上下文；读取 .Chart 与 .Release。

  边界: 只输出本模板定义的 Helm 标准标签，不合并用户自定义标签。

  返回值: YAML 格式的标签字符串，每行一个键值对

  示例:
    {{- include "base.helmLabels" . | fromYaml }}  // map[helm.sh/chart:my-app-1.0.0 ...]
*/ -}}
{{- define "base.helmLabels" -}}
  {{- nindent 0 "" -}}helm.sh/chart: {{ include "base.chart" . | quote }}
  {{- nindent 0 "" -}}app.kubernetes.io/managed-by: {{ .Release.Service | default "Helm" | quote }}
{{- end }}


{{- /*
  统一处理 Kubernetes labels（YAML 格式字符串，可通过 fromYaml 解析为字典）。参考 https://kubernetes.io/zh-cn/docs/concepts/overview/working-with-objects/common-labels/

  行为:
    - 支持三种模式，按优先级互斥:
      1. justNameLabel=true: 跳过自定义标签与标准标签合并
      2. labels 存在: 合并用户自定义 labels，若 helmLabels=true 则追加标准标签
      3. 兜底: 若以上均不满足，进入默认 name 标签派生
    - 默认 name 标签派生在最终标签集合为空时执行一次：委托 base.name 的 label 模式取得标签值；
      该模式在名称不满足标签值规则时返回空串，此时省略 name 标签，不中断渲染、不截断、不改写。
    - 最终标签集合非空时不派生 name 标签，因此仅启用 helmLabels 时只有标准标签。
    - helmLabels 与 justNameLabel 接受 bool 或任意大小写字符串 true/false，空值与仅空白视为未设置，归一化为小写后按 "true" 判定启用。

  入参: 包含 justNameLabel、labels、helmLabels、name 的 map 上下文。

  边界:
    - 只构建标签 Map；不渲染 metadata 外层字段，也不修改输入上下文。
    - labels 必须是 map，解析失败或不是 map 时中断；helmLabels、justNameLabel 非 bool 且非合法布尔字符串时由 base.bool 中断，空值与仅空白按未设置处理。
    - 名称取值优先级、标准化与标签值判定全部由 base.name 承担，本模板不复制。

  返回值: toYamlPretty 格式化后的标签 YAML 字符串；默认 name 标签被省略且无其他标签时返回空字符串

  示例:
    {{- include "base.labels" (dict "justNameLabel" true) }}  // name: my-app
    {{- include "base.labels" (dict "labels" (dict "app" "test")) }}  // app: test
    {{- include "base.labels" (dict "name" "v1.") }}  // 空字符串：v1. 不满足标签值
*/ -}}
{{- define "base.labels" -}}

  {{- /* 布尔字段经 base.get 得到 YAML 标量文本，交 base.scalar.bool 处理空白与大小写并由 base.bool 终检归一化为小写；标签 map 使用 fromYaml 恢复并做错误保护，不使用 YAML 文本比较判断空值。 */ -}}
  {{- $isHelmLabels := eq (include "base.scalar.bool" (include "base.get" (list . "helmLabels") | trim)) "true" }}
  {{- $isJustNameLabel := eq (include "base.scalar.bool" (include "base.get" (list . "justNameLabel") | trim)) "true" }}

  {{- $labels := dict }}
  {{- if not $isJustNameLabel }}
    {{- $customLabels := dict }}
    {{- $_clRaw := include "base.get" (list . "labels") | trim }}
    {{- if $_clRaw }}
      {{- $_clParsed := $_clRaw | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_clParsed) "true" }}
        {{- fail "[base.labels] labels: must be map type" }}
      {{- end }}
      {{- $customLabels = $_clParsed }}
    {{- end }}
    {{- $labels = mustMergeOverwrite (mustDeepCopy $labels) (mustDeepCopy $customLabels) }}
    {{- if $isHelmLabels }}
      {{- $_helmLabelsParsed := include "base.helmLabels" . | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_helmLabelsParsed) "true" }}
        {{- fail "[base.labels] helmLabels: invalid YAML output from base.helmLabels" }}
      {{- end }}
      {{- /* 自定义标签优先于 Helm 标准标签。 */ -}}
      {{- $labels = mustMergeOverwrite (mustDeepCopy $_helmLabelsParsed) (mustDeepCopy $labels) }}
    {{- end }}
  {{- end }}

  {{- /* 默认 name 标签：最终集合为空时派生一次。base.name 的 label 模式在名称不满足标签值规则时返回空串，据此省略该标签，不中断渲染。 */ -}}
  {{- if empty $labels }}
    {{- $_labelValue := include "base.name" (list . "label") }}
    {{- if $_labelValue }}
      {{- $_ := set $labels "name" $_labelValue }}
    {{- end }}
  {{- end }}

  {{- /* 输出最终的 YAML 字符串 */ -}}
  {{- with $labels }}
    {{- toYamlPretty . }}
  {{- end }}
{{- end }}


{{- /*
  按类别校验并归一化 Quantity。

  行为:
    - 入参必须为 `list [value, category]`；category 为 cpu、memory、storage、extended 或 generic。
    - cpu 委托 base.quantity.cpu；memory 委托 base.quantity.memory；storage 委托 base.quantity.storage；extended 委托 base.quantity.extended；generic 委托 base.quantity.generic。
    - 参数不是长度 2 的 list、category 不是 string 或不在允许集合时中断渲染。

  边界: 只做类别分派；值格式、单位与范围由子能力负责。

  返回值: 子能力归一化结果；非法输入中断渲染。

  示例:
    {{- include "base.quantity" (list "500m" "cpu") }}    // 500m
    {{- include "base.quantity" (list "1Gi" "memory") }}   // 1Gi
    {{- include "base.quantity" (list "1Gi" "storage") }}  // 1Gi
    {{- include "base.quantity" (list 1 "extended") }}     // 1
    {{- include "base.quantity" (list "1e3" "generic") }}  // 1e3
*/ -}}
{{- define "base.quantity" -}}
  {{- if or (not (kindIs "slice" .)) (ne (len .) 2) }}
    {{- fail (printf "[base.quantity] parameter: must be slice with 2 elements [value, category], got '%v'" .) }}
  {{- end }}
  {{- $value := index . 0 }}
  {{- $category := index . 1 }}
  {{- if not (kindIs "string" $category) }}
    {{- fail (printf "[base.quantity] category: must be string type, got '%s'" (kindOf $category)) }}
  {{- end }}
  {{- if eq $category "cpu" }}
    {{- include "base.quantity.cpu" $value }}
  {{- else if eq $category "memory" }}
    {{- include "base.quantity.memory" $value }}
  {{- else if eq $category "storage" }}
    {{- include "base.quantity.storage" $value }}
  {{- else if eq $category "extended" }}
    {{- include "base.quantity.extended" $value }}
  {{- else if eq $category "generic" }}
    {{- include "base.quantity.generic" $value }}
  {{- else }}
    {{- fail (printf "[base.quantity] category: must be one of cpu, memory, storage, extended, generic, got '%s'" $category) }}
  {{- end }}
{{- end }}


{{- /*
  校验并归一化 CPU Quantity。

  行为:
    - 接受非负原生整数、无小数 float64、纯数字字符串或 <integer>m 字符串。
    - 整数部分去除首尾空白并剔除前导零；m 后缀保留。
    - 负值、小数、指数、符号、其他单位与其他类型中断渲染。

  边界: 只做 CPU 类 Quantity 的格式与整数归一化；字段范围与零值省略由调用方负责。

  返回值: 归一化后的 CPU Quantity 字符串；非法输入中断渲染。

  示例:
    {{- include "base.quantity.cpu" 1 }}        // 1
    {{- include "base.quantity.cpu" "0500m" }}  // 500m
    {{- include "base.quantity.cpu" "1.5" }}    // [base.quantity.cpu] value: '1.5' must be a non-negative integer or an integer with 'm' suffix
*/ -}}
{{- define "base.quantity.cpu" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $type := kindOf . }}
  {{- if or (eq $type "int") (eq $type "int64") }}
    {{- $number := printf "%d" . }}
    {{- if hasPrefix "-" $number }}
      {{- fail (printf "[base.quantity.cpu] value: '%v' must be a non-negative integer or an integer with 'm' suffix" .) }}
    {{- end }}
    {{- $number }}
  {{- else if eq $type "float64" }}
    {{- if eq . 0.0 }}
      {{- "0" }}
    {{- else if ne . (floor .) }}
      {{- fail (printf "[base.quantity.cpu] value: '%v' must be a non-negative integer or an integer with 'm' suffix" .) }}
    {{- else if lt . 0.0 }}
      {{- fail (printf "[base.quantity.cpu] value: '%v' must be a non-negative integer or an integer with 'm' suffix" .) }}
    {{- else if or (ge . 9223372036854775808.0) (lt . -9223372036854775808.0) }}
      {{- include "base.int" . }}
    {{- else }}
      {{- printf "%.0f" . }}
    {{- end }}
  {{- else if eq $type "string" }}
    {{- $value := trim . }}
    {{- if not (mustRegexMatch $const.K8S.QUANTITY_CPU $value) }}
      {{- fail (printf "[base.quantity.cpu] value: '%v' must be a non-negative integer or an integer with 'm' suffix" .) }}
    {{- end }}
    {{- $number := mustRegexReplaceAll $const.K8S.QUANTITY_CPU $value "$1" }}
    {{- $suffix := mustRegexReplaceAll $const.K8S.QUANTITY_CPU $value "$2" }}
    {{- printf "%s%s" (include "base.int" $number) $suffix }}
  {{- else }}
    {{- fail (printf "[base.quantity.cpu] value: '%v' must be a non-negative integer or an integer with 'm' suffix" .) }}
  {{- end }}
{{- end }}


{{- /*
  校验并归一化内存类 Quantity。

  行为:
    - 接受字符串 <integer><unit>；单位限 Ki、Mi、Gi、Ti、Pi、Ei、k、M、G、T、P、E。
    - 原生 0 / 0.0 与全零字符串作为零值例外返回 "0"。
    - 整数部分去除首尾空白并剔除前导零；单位原样保留。
    - 裸非零整数、小数、指数、符号、m、其他单位与其他类型中断渲染。

  边界: 只做内存类 Quantity 的格式、单位集合、非负整数与零值例外；字段范围与零值省略由调用方负责。

  返回值: 归一化后的内存类 Quantity 字符串；非法输入中断渲染。

  示例:
    {{- include "base.quantity.memory" "1Gi" }}   // 1Gi
    {{- include "base.quantity.memory" "01Gi" }}  // 1Gi
    {{- include "base.quantity.memory" "0" }}     // 0
    {{- include "base.quantity.memory" "1" }}     // 反例: [base.quantity.memory] value '1' must be <integer><unit>; units: Ki, Mi, Gi, Ti, Pi, Ei, k, M, G, T, P, E
    {{- /* CPU 裸整数由 base.quantity.cpu 处理，本模板仅接受带单位的内存类 Quantity。 */ -}}
*/ -}}
{{- define "base.quantity.memory" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $type := kindOf . }}
  {{- if eq $type "string" }}
    {{- $value := trim . }}
    {{- $zeroCheck := $value }}
    {{- if ne $value "" }}
      {{- $zeroCheck = trimAll "0" $value }}
    {{- end }}
    {{- if and (ne $value "") (eq $zeroCheck "") }}
      {{- "0" }}
    {{- else if mustRegexMatch $const.K8S.QUANTITY_MEMORY $value }}
      {{- $number := mustRegexReplaceAll $const.K8S.QUANTITY_MEMORY $value "$1" }}
      {{- $unit := mustRegexReplaceAll $const.K8S.QUANTITY_MEMORY $value "$2" }}
      {{- printf "%s%s" (include "base.int" $number) $unit }}
    {{- else }}
      {{- fail (printf "[base.quantity.memory] value '%v' must be <integer><unit>; units: Ki, Mi, Gi, Ti, Pi, Ei, k, M, G, T, P, E" .) }}
    {{- end }}
  {{- else if or (eq $type "int") (eq $type "int64") }}
    {{- if eq (int .) 0 }}
      {{- "0" }}
    {{- else }}
      {{- fail (printf "[base.quantity.memory] value '%v' must be <integer><unit>; units: Ki, Mi, Gi, Ti, Pi, Ei, k, M, G, T, P, E" .) }}
    {{- end }}
  {{- else if eq $type "float64" }}
    {{- if eq . 0.0 }}
      {{- "0" }}
    {{- else }}
      {{- fail (printf "[base.quantity.memory] value '%v' must be <integer><unit>; units: Ki, Mi, Gi, Ti, Pi, Ei, k, M, G, T, P, E" .) }}
    {{- end }}
  {{- else }}
    {{- fail (printf "[base.quantity.memory] value '%v' must be <integer><unit>; units: Ki, Mi, Gi, Ti, Pi, Ei, k, M, G, T, P, E" .) }}
  {{- end }}
{{- end }}


{{- /*
  校验并归一化存储类 Quantity。

  行为: 接受与内存类相同的 <integer><unit> 格式；单位限 Ki、Mi、Gi、Ti、Pi、Ei、k、M、G、T、P、E。
  边界: 复用 base.quantity.memory 的解析、前导零与零值例外；只提供存储类别入口，不改变格式或失败边界。
  返回值: 归一化后的存储类 Quantity 字符串；非法输入中断渲染。

  示例:
    {{- include "base.quantity.storage" "1Gi" }}  // 1Gi
    {{- include "base.quantity.storage" "01Gi" }} // 1Gi
*/ -}}
{{- define "base.quantity.storage" -}}
  {{- include "base.quantity.memory" . }}
{{- end }}


{{- /*
  校验并归一化扩展资源 Quantity。

  行为: 接受非负原生整数、无小数 float64 或纯数字字符串；负值、单位、小数、指数、符号与其他类型中断渲染。

  边界: 委托 base.int.positive；不处理单位或字段范围。

  返回值: 非负 int；非法输入中断渲染。

  示例:
    {{- include "base.quantity.extended" 1 }}    // 1
    {{- include "base.quantity.extended" "01" }} // 1
*/ -}}
{{- define "base.quantity.extended" -}}
  {{- include "base.int.positive" . }}
{{- end }}


{{- /*
  校验通用 Kubernetes Quantity 并保留原文本。

  行为: 接受 YAML 标量文本 string，经 base.scalar 分类并去除首尾空白，要求匹配 K8S.QUANTITY_GENERIC。

  边界: 非 string、invalid、bool、空文本或不匹配时中断；不做 canonical form、单位换算或前导零折叠。

  入参: YAML 标量文本 string。

  返回值: 去除首尾空白后的 Quantity 原文本。

  示例:
    {{- include "base.quantity.generic" "500m" }} // 500m
*/ -}}
{{- define "base.quantity.generic" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- if not (kindIs "string" .) }}
    {{- fail (printf "[base.quantity.generic] value: must be string type, got '%v' (kind: %s)" . (kindOf .)) }}
  {{- end }}
  {{- $_scalar := include "base.scalar" . | fromYaml }}
  {{- if eq $_scalar.kind "invalid" }}
    {{- fail (printf "[base.quantity.generic] value: '%s' is not a valid quantity" .) }}
  {{- end }}
  {{- if eq $_scalar.kind "bool" }}
    {{- fail (printf "[base.quantity.generic] value: '%s' must not be boolean" .) }}
  {{- end }}
  {{- $text := . }}
  {{- if eq $_scalar.kind "string" }}
    {{- $text = $_scalar.value }}
  {{- end }}
  {{- $text = trim $text }}
  {{- if or (eq $text "") (not (mustRegexMatch $const.K8S.QUANTITY_GENERIC $text)) }}
    {{- fail (printf "[base.quantity.generic] value: '%s' is not a valid quantity" .) }}
  {{- end }}
  {{- $text }}
{{- end }}


{{- /*
  比较两个存储类 Quantity 的数值大小。

  行为:
    - 入参为两个存储类 Quantity 值；先按 base.quantity.storage 校验并归一化。
    - 裸 0 按 0 处理；其他值解析 <integer><unit>，按 binarySI/decimalSI 换算为 float64 比较。
    - 首个 Quantity 大于或等于第二个时返回 true，其他返回 false。

  边界:
    - 参数不是长度 2 的 list 或元素不是 string 时立即中断。
    - 任一项不是合法存储类 Quantity 时由 base.quantity.storage 中断并保留其自身前缀。
    - 不支持 m、指数与符号；使用 float64 比较，极端大值可能受精度限制；不判断单位语义或资源类型。

  入参: list [left 存储类 Quantity, right 存储类 Quantity]。存储类 Quantity 值以字符串传入。

  返回值: "true" 或 "false"。

  示例:
    {{- include "base.quantity.ge" (list "1Gi" "1024Mi") }}  // true
    {{- include "base.quantity.ge" (list "0" "1Gi") }}       // false
*/ -}}
{{- define "base.quantity.ge" -}}
{{- $const := include "base.env" "" | fromYaml }}
  {{- if or (not (kindIs "slice" .)) (ne (len .) 2) }}
    {{- fail (printf "[base.quantity.ge] parameter: must be slice with 2 elements, got '%v'" .) }}
  {{- end }}
  {{- $left := index . 0 }}
  {{- $right := index . 1 }}
  {{- if not (kindIs "string" $left) }}
    {{- fail (printf "[base.quantity.ge] parameter 0: must be string type, got '%s'" (kindOf $left)) }}
  {{- end }}
  {{- if not (kindIs "string" $right) }}
    {{- fail (printf "[base.quantity.ge] parameter 1: must be string type, got '%s'" (kindOf $right)) }}
  {{- end }}

  {{- $_left := include "base.quantity.storage" $left }}
  {{- $_right := include "base.quantity.storage" $right }}

  {{- $factors := dict "k" 1000.0 "M" 1000000.0 "G" 1000000000.0 "T" 1000000000000.0 "P" 1000000000000000.0 "E" 1000000000000000000.0 "Ki" 1024.0 "Mi" 1048576.0 "Gi" 1073741824.0 "Ti" 1099511627776.0 "Pi" 1125899906842624.0 "Ei" 1152921504606846976.0 }}

  {{- $numbers := list }}
  {{- range $_value := list $_left $_right }}
    {{- if eq $_value "0" }}
      {{- $numbers = mustAppend $numbers 0.0 }}
    {{- else }}
      {{- $_number := mustRegexReplaceAll $const.K8S.QUANTITY_MEMORY $_value "$1" }}
      {{- $_unit := mustRegexReplaceAll $const.K8S.QUANTITY_MEMORY $_value "$2" }}
      {{- $_factor := 1.0 }}
      {{- if $_unit }}
        {{- $_factor = get $factors $_unit }}
      {{- end }}
      {{- $numbers = mustAppend $numbers (mulf (float64 $_number) $_factor) }}
    {{- end }}
  {{- end }}

  {{- ge (index $numbers 0) (index $numbers 1) }}
{{- end }}


{{- /*
  校验并转换 Kubernetes 时间与时长格式。参考
  https://kubernetes.io/docs/reference/generated/kubernetes-api/v1.36/#time-v1-meta
  https://kubernetes.io/docs/reference/generated/kubernetes-api/v1.36/#duration-v1-meta

  行为:
    - 数字类型（int/int64/float64）：视为秒数且必须为整数，通过 duration 转换为 Go duration 字符串；非整数 float64 立即失败。
    - 字符串类型：
      - 匹配 TYPES.INT 正则：视为秒数字符串，转换后通过 duration 输出。
      - 匹配 K8S.DURATION 正则：直接返回原值（Go duration，如 "300ms"、"1h30m"）。
      - 匹配 K8S.TIME 正则：直接返回原值（RFC3339 时间戳，如 "2026-12-07T18:57:08Z"）。
      - 均不匹配：立即失败。
    - 其他类型：立即失败。

  入参: int、int64、float64 或 string 时间值。

  边界: 同时兼容 metav1.Time（RFC3339 时间点）与 metav1.Duration（Go duration 时长）；整数秒转换为 Go duration 后输出；只校验整数秒、Go duration 与 RFC3339 格式，RFC3339 仅校验日期、时间与偏移的数值范围，不校验日历合法性。

  返回值: Go duration 格式的字符串（如 "5m0s"）或原始时间字符串；非法入参中断渲染。

  示例:
    {{- include "base.time" 300 }}                    // 5m0s
    {{- include "base.time" "1h30m" }}                // 1h30m
    {{- include "base.time" "500ms" }}                // 500ms
    {{- include "base.time" 1.5 }}                    // [base.time] value: '1.5' is not an integer number of seconds
    {{- include "base.time" "2026-12-07T18:57:08Z" }} // 2026-12-07T18:57:08Z
    {{- include "base.time" "invalid" }}              // [base.time] value: 'invalid' does not match K8S Duration (...) or Time (...)
*/ -}}
{{- define "base.time" -}}
{{- $const := include "base.env" "" | fromYaml }}
  {{- $type := kindOf . }}
  {{- if or (eq $type "int") (eq $type "int64") (eq $type "float64") }}
    {{- if and (eq $type "float64") (ne . (floor .)) }}
      {{- fail (printf "[base.time] value: '%v' is not an integer number of seconds" .) }}
    {{- end }}
    {{- duration (int64 .) }}
  {{- else if eq $type "string" }}
    {{- if mustRegexMatch $const.TYPES.INT . }}
      {{- duration (int64 .) }}
    {{- else if mustRegexMatch $const.K8S.DURATION . }}
      {{- . }}
    {{- else if mustRegexMatch $const.K8S.TIME . }}
      {{- . }}
    {{- else }}
      {{- fail (printf "[base.time] value: '%s' does not match K8S Duration (%s) or Time (%s)" . $const.K8S.DURATION $const.K8S.TIME) }}
    {{- end }}
  {{- else }}
    {{- fail (printf "[base.time] value: expected number or string type, got '%v' (kind: %s)" . $type) }}
  {{- end }}
{{- end }}


{{- /*
  校验 Kubernetes FieldsV1 格式是否合法。参考 https://kubernetes.io/docs/reference/generated/kubernetes-api/v1.36/#fieldsv1-v1-meta

  行为:
    - 接受字符串类型的入参。
    - 使用正则校验是否符合 Kubernetes FieldsV1 规范（字段管理器标识符）。
    - 合法格式包括：`.`（根）、`f:fieldName`（字段）、`i:index`（索引）、`v:value`（值）、`k:key`（键）。
    - 合法时返回原值，非法时立即失败。

  入参: string 形式的 FieldsV1 值。

  边界: 只验证单个 FieldsV1 片段格式，不构建或合并字段所有权结构。

  返回值: 校验通过的原始字符串；非法入参中断渲染。

  示例:
    {{- include "base.fieldsV1" "." }}           // .
    {{- include "base.fieldsV1" "f:metadata" }}  // f:metadata
    {{- include "base.fieldsV1" "i:0" }}         // i:0
    {{- include "base.fieldsV1" "invalid" }}     // [base.fieldsV1] value: 'invalid' does not match FieldsV1 (...)
*/ -}}
{{- define "base.fieldsV1" -}}
{{- $const := include "base.env" "" | fromYaml }}

  {{- if mustRegexMatch $const.K8S.FIELDS_V1 (toString .) }}
    {{- . }}
  {{- else }}
    {{- fail (printf "[base.fieldsV1] value: '%v' does not match K8S FieldsV1 (%s)" . $const.K8S.FIELDS_V1) }}
  {{- end }}
{{- end }}


{{- /*
  校验 RollingUpdate 配置值是否合法。参考 https://kubernetes.io/docs/reference/generated/kubernetes-api/v1.36/#rollingupdatedeployment-v1-apps

  行为:
    - int / int64：直接转换为 int 返回（表示副本数）。
    - float64：仅当无小数部分时转换为 int；小数输入中断，不做截断。
    - 字符串类型：
      - 匹配 TYPES.PERCENT 正则（K8s IntOrString 自动识别）：
        - 带 "%" 后缀（如 "25%"、"100%"）：作为百分比字符串直接返回。
        - 纯数字（如 "3"、"-1"）：由 K8s IntOrString 自动识别为数值，此处直接返回原值。
      - 不匹配：立即失败。
    - 其他类型：立即失败。

  入参: int、int64、无小数 float64 或 string 形式的 IntOrString 值。

  边界: 只验证 IntOrString 形式，不校验 maxSurge、maxUnavailable 的联动约束；不对小数做截断。

  返回值: int 类型（数字输入）或字符串（纯数字字符串/百分比字符串）；非法入参中断渲染。

  示例:
    {{- include "base.rollingUpdate" 3 }}      // 3
    {{- include "base.rollingUpdate" 3.0 }}    // 3
    {{- include "base.rollingUpdate" 3.5 }}    // [base.rollingUpdate] expected integer, got '3.5' (kind: float64)
    {{- include "base.rollingUpdate" "3" }}    // 3
    {{- include "base.rollingUpdate" "25%" }}  // 25%
    {{- include "base.rollingUpdate" "" }}     // [base.rollingUpdate] value: empty string is not allowed
    {{- include "base.rollingUpdate" "abc" }}  // [base.rollingUpdate] value: 'abc' does not match Percent (^\d+(\%)?$)
*/ -}}
{{- define "base.rollingUpdate" -}}
{{- $const := include "base.env" "" | fromYaml }}
  {{- $type := kindOf . }}
  {{- if or (eq $type "int") (eq $type "int64") }}
    {{- int . }}
  {{- else if eq $type "float64" }}
    {{- if ne . (floor .) }}
      {{- fail (printf "[base.rollingUpdate] expected integer, got '%v' (kind: float64)" .) }}
    {{- end }}
    {{- int . }}
  {{- else if eq $type "string" }}
    {{- /* 空字符串拦截: 防止误判并提供明确错误信息 */ -}}
    {{- if eq . "" }}
      {{- fail "[base.rollingUpdate] value: empty string is not allowed" }}
    {{- end }}
    {{- if mustRegexMatch $const.TYPES.PERCENT . }}
      {{- . }}
    {{- else }}
      {{- fail (printf "[base.rollingUpdate] value: '%s' does not match Percent (%s)" . $const.TYPES.PERCENT) }}
    {{- end }}
  {{- else }}
    {{- fail (printf "[base.rollingUpdate] value: expected number or string type, got '%v' (kind: %s)" . $type) }}
  {{- end }}
{{- end }}


{{- /*
  解析调度字段的短键与长键。

  行为: 短键与长键各自经 base.get 取值（保留默认别名识别），非空时 trim；两者均非空时中断；否则返回唯一非空值的原始 YAML 字符串。

  入参: dict，包含 context、short、long、owner 四个键。

  边界: 只做取值、冲突判断与空值折叠；不解析 YAML、不校验 array 或 map 类型，也不判断子结构是否为空。

  返回值: 原始 YAML 字符串；两个键都为空时为空字符串。

  示例:
    {{- include "base.schedulingValue" (dict "context" . "short" "required" "long" "requiredDuringSchedulingIgnoredDuringExecution" "owner" "definitions.podAffinity") }}
*/ -}}
{{- define "base.schedulingValue" -}}
  {{- $context := .context }}
  {{- $shortKey := .short }}
  {{- $longKey := .long }}
  {{- $owner := .owner }}
  {{- $_short := include "base.get" (list $context $shortKey) | trim }}
  {{- $_long := include "base.get" (list $context $longKey) | trim }}
  {{- if and $_short $_long }}
    {{- fail (printf "[%s] %s: must not be set together with %s" $owner $shortKey $longKey) }}
  {{- end }}
  {{- default $_long $_short }}
{{- end }}


{{- /*
  处理调度术语数组数据。

  行为: 经 base.schedulingValue 解析短键与长键（冲突时中断）；非空时解析为 array；元素必须为 map，空 map 与 null 跳过，其他类型中断；normalize 非空时先对元素归一化并排除 YAML 解析错误，否则使用元素本体；逐项委托 template，返回值排除 YAML 解析错误后收集；有有效结果时返回已渲染元素的 YAML list 文本。

  入参: dict，包含 context、short、long、template、normalize、owner 六个键；normalize 可为空字符串。

  边界: 只负责取值、类型门禁、元素跳过、可选归一化、逐项委托与数据返回；不输出字段，字段渲染由调用方负责；元素内部字段语义由被委托模板负责。

  返回值: 已渲染元素的 YAML list 文本；字段缺失、无有效元素或解析为空时为空字符串；不输出字段。

  示例:
    {{- include "base.arrayField" (dict "context" . "short" "required" "long" "requiredDuringSchedulingIgnoredDuringExecution" "template" "definitions.podAffinityTerm" "owner" "definitions.podAffinity") }}
*/ -}}
{{- define "base.arrayField" -}}
  {{- $context := .context }}
  {{- $shortKey := .short }}
  {{- $longKey := .long }}
  {{- $termTemplate := .template }}
  {{- $normalizeTemplate := default "" .normalize }}
  {{- $owner := .owner }}

  {{- $_raw := include "base.schedulingValue" (dict "context" $context "short" $shortKey "long" $longKey "owner" $owner) }}
  {{- if $_raw }}
    {{- $_terms := fromYamlArray $_raw }}
    {{- if eq (include "base.isFromYamlArrayError" $_terms) "true" }}
      {{- fail (printf "[%s] %s: must be array type" $owner $longKey) }}
    {{- end }}

    {{- $rendered := list }}
    {{- range $index, $_term := $_terms }}
      {{- if kindIs "map" $_term }}
        {{- if $_term }}
          {{- $_element := $_term }}
          {{- if $normalizeTemplate }}
            {{- $_normalized := include $normalizeTemplate (list $_term $longKey $index $owner) | fromYaml }}
            {{- if eq (include "base.isFromYamlError" $_normalized) "true" }}
              {{- fail (printf "[%s] %s[%d]: %s returned invalid YAML" $owner $longKey $index $normalizeTemplate) }}
            {{- end }}
            {{- $_element = $_normalized }}
          {{- end }}
          {{- $_termRendered := include $termTemplate $_element | fromYaml }}
          {{- if eq (include "base.isFromYamlError" $_termRendered) "true" }}
            {{- fail (printf "[%s] %s[%d]: %s returned invalid YAML" $owner $longKey $index $termTemplate) }}
          {{- end }}
          {{- $rendered = mustAppend $rendered $_termRendered }}
        {{- end }}

      {{- else if not (kindIs "invalid" $_term) }}
        {{- fail (printf "[%s] %s[%d]: must be map type, got '%s'" $owner $longKey $index (kindOf $_term)) }}
      {{- end }}
    {{- end }}

    {{- if $rendered }}
      {{- toYamlPretty $rendered }}
    {{- end }}
  {{- end }}
{{- end }}


{{- /*
  归一化调度权重 weight。

  行为: 经 base.get 必填取值并 trim，按 YAML 标量语义归一化后交 base.int 归一化为无符号十进制整数；allowQuoted 控制带引号整数字符串是否接受；再由 base.int.range 校验 1 - 100 闭区间，返回整数值。

  入参: 上下文 map，或 list [上下文, allowQuoted bool]；裸 map 默认 allowQuoted=true。

  边界: 只处理 weight 数据；不校验字段间关系，不渲染字段。

  返回值: 1 - 100 的整数值；缺失、非整数或越界时中断；不输出字段。

  示例:
    {{- include "base.weightField" . }}
*/ -}}
{{- define "base.weightField" -}}
  {{- $context := . }}
  {{- $allowQuoted := true }}
  {{- if kindIs "slice" . }}
    {{- if ne (len .) 2 }}
      {{- fail (printf "[base.weightField] parameter: expected list length 2, got '%d'" (len .)) }}
    {{- end }}
    {{- $context = index . 0 }}
    {{- $allowQuoted = index . 1 }}
  {{- end }}
  {{- if not (kindIs "bool" $allowQuoted) }}
    {{- fail (printf "[base.weightField] allowQuoted: must be bool type, got '%v' (kind: %s)" $allowQuoted (kindOf $allowQuoted)) }}
  {{- end }}

  {{- /* weight（integer, 必填）: base.get 承担必填取值，按 YAML 标量语义归一化后交 base.int，再由 base.int.range 校验 1 - 100 闭区间并返回整数值。 */ -}}
  {{- $_weightRaw := include "base.get" (list $context "weight" (dict "required" true)) | trim }}
  {{- $weight := int64 (include "base.scalar.int" (list $_weightRaw $allowQuoted)) }}
  {{- include "base.int.range" (list $weight 1 100) }}
{{- end }}


{{- /*
  处理调度术语数据。

  行为: 经 base.get 必填取值，解析为 map，失败时中断；委托 template 渲染并排除 YAML 解析错误；requireNonEmpty 为 true 且子模板输出为空时中断；返回术语结构渲染后的 YAML map 文本。

  入参: dict，包含 context、key、template、owner、requireNonEmpty 五个键。

  边界: 只处理单个术语数据；不渲染字段，字段渲染由调用方负责；术语内部字段由被委托模板负责。

  返回值: 术语结构渲染后的 YAML map 文本；必填缺失、类型非法、子模板返回非法 YAML 或按契约要求非空但为空时中断；不输出字段。

  示例:
    {{- include "base.termField" (dict "context" . "key" "preference" "template" "definitions.nodeSelectorTerm" "owner" "definitions.preferredSchedulingTerm" "requireNonEmpty" true) }}
*/ -}}
{{- define "base.termField" -}}
  {{- $context := .context }}
  {{- $key := .key }}
  {{- $termTemplate := .template }}
  {{- $owner := .owner }}
  {{- $requireNonEmpty := .requireNonEmpty }}

  {{- /* 术语数据（<结构>, 必填）: base.get 承担必填取值，解析后委托子模板；非 map、子模板非法 YAML 或按契约要求非空但为空时中断，否则返回渲染后的 YAML map。 */ -}}
  {{- $_term := include "base.get" (list $context $key (dict "required" true)) | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_term) "true" }}
    {{- fail (printf "[%s] %s: must be map type" $owner $key) }}
  {{- end }}
  {{- $_termRendered := include $termTemplate $_term | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_termRendered) "true" }}
    {{- fail (printf "[%s] %s: %s returned invalid YAML" $owner $key $termTemplate) }}
  {{- end }}
  {{- if and $requireNonEmpty (not $_termRendered) }}
    {{- fail (printf "[%s] %s: required field is missing or empty" $owner $key) }}
  {{- end }}
  {{- toYamlPretty $_termRendered }}
{{- end }}


{{- /*
  处理单个委托对象字段的数据。

  行为:
    - raw 经 trim 后为空时返回空字符串；非空时按 YAML map 解析，解析错误时以 [<owner>] <key>: <typeError> 中断。
    - 空 map 视为未设置，不调用子模板，返回空字符串。
    - extra 非空时先 mustDeepCopy 再以 mustMergeOverwrite 合并到解析结果，extra 优先且不修改原 map。
    - 合并结果作为上下文委托 define；子模板输出未通过 YAML 解析保护时以 [<owner>] <key>: invalid YAML output from <define> 中断。
    - 子模板输出非空时返回该 map 的 YAML 文本，否则返回空字符串。

  入参: dict，包含以下键:
    - owner     (string, 必填) 失败消息前缀与字段归属模板名
    - key       (string, 必填) 输出字段名
    - define    (string, 必填) 子模板名
    - raw       (string, 可选) 对象字段的原始 YAML 字符串
    - extra     (map, 可选)    合并到解析结果的覆盖层，extra 优先
    - typeError (string, 可选) raw 解析失败原因，缺省 must be map type

  边界:
    - 只处理数据，不调用 base.field、不输出字段；字段生效判断与渲染由调用方负责。
    - 不负责取值来源选择与别名识别；FileRefs 与内联字段的优先级由调用方决定。
    - 子模板失败消息保留其自身前缀。

  返回值: 子模板输出数据的 YAML map 文本；无有效内容时为空字符串。

  示例:
    {{- include "base.structField" (dict "owner" "definitions.container" "key" "lifecycle" "define" "definitions.lifecycle" "raw" (include "base.get" (list . "lifecycle")) "extra" (dict "os" (dict "name" "linux"))) }}
*/ -}}
{{- define "base.structField" -}}
  {{- $owner := .owner }}
  {{- $key := .key }}
  {{- $define := .define }}
  {{- $typeError := default "must be map type" .typeError }}
  {{- $extra := .extra | default dict }}
  {{- $_raw := .raw | trim }}

  {{- if $_raw }}
    {{- $_parsed := $_raw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_parsed) "true" }}
      {{- fail (printf "[%s] %s: %s" $owner $key $typeError) }}
    {{- end }}

    {{- /* 空 map 表示该结构未设置，不调用子模板也不返回数据。 */ -}}
    {{- if $_parsed }}
      {{- $_context := $_parsed }}
      {{- if $extra }}
        {{- $_context = mustMergeOverwrite (mustDeepCopy $_parsed) (mustDeepCopy $extra) }}
      {{- end }}
      {{- $_rendered := include $define $_context | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail (printf "[%s] %s: invalid YAML output from %s" $owner $key $define) }}
      {{- end }}
      {{- if $_rendered }}
        {{- toYamlPretty $_rendered }}
      {{- end }}
    {{- end }}
  {{- end }}
{{- end }}

{{- /*
  按 Kubernetes 版本从兼容映射中选择 API 版本段。

  入参: list [Capabilities, versions]，versions 为 Kubernetes 最低版本到 API 版本段的非空 map。

  返回值: 兼容映射中匹配的 API 版本段，不包含 API 组名；参数或版本非法时中断渲染。

  示例:
    {{- include "base.apiVersion" (list .Capabilities (dict "1.38" "v2" "1.37" "v1" "0.0" "v1beta1")) }}
*/ -}}
{{- define "base.apiVersion" -}}
  {{- if or (not (kindIs "slice" .)) (ne (len .) 2) }}
    {{- fail "[base.apiVersion] parameter: expected list [capabilities, versions]" }}
  {{- end }}
  {{- $capabilities := index . 0 }}
  {{- $versions := index . 1 }}
  {{- if not (and $capabilities (kindIs "map" $versions) $versions) }}
    {{- fail "[base.apiVersion] parameter: capabilities and versions are required" }}
  {{- end }}
  {{- $currentVersion := include "base.kubeVersion" $capabilities | trim }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $selectedThreshold := "" }}
  {{- $selectedVersion := "" }}
  {{- range $threshold, $apiVersion := $versions }}
    {{- $threshold = toString $threshold | trim }}
    {{- if not (mustRegexMatch $const.K8S.VERSION $threshold) }}
      {{- fail (printf "[base.apiVersion] versions: invalid threshold '%s'" $threshold) }}
    {{- end }}
    {{- if not (and (kindIs "string" $apiVersion) (trim $apiVersion)) }}
      {{- fail (printf "[base.apiVersion] versions: API version for '%s' must be a non-empty string" $threshold) }}
    {{- end }}
    {{- $normalizedThreshold := trimPrefix "v" $threshold }}
    {{- if semverCompare (printf ">= %s" $normalizedThreshold) $currentVersion }}
      {{- if or (not $selectedThreshold) (semverCompare (printf "> %s" $selectedThreshold) $normalizedThreshold) }}
        {{- $selectedThreshold = $normalizedThreshold }}
        {{- $selectedVersion = trim $apiVersion }}
      {{- end }}
    {{- end }}
  {{- end }}
  {{- if not $selectedVersion }}
    {{- fail (printf "[base.apiVersion] versions: no compatible API version for '%s'" $currentVersion) }}
  {{- end }}
  {{- printf "%s" $selectedVersion }}
{{- end }}
