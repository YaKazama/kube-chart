{{- /*
  渲染 Kubernetes PolicyRule 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - apiGroups (string array, 可选): 逐元素校验 string 并 trim，保留显式空字符串、允许独立 * 并去重；非空时以列表输出。
    - nonResourceURLs (string array, 可选): 逐元素校验 string 并 trim、去空去重；通配符位置与资源规则互斥校验后非空时以列表输出。
    - resourceNames (string array, 可选): 逐元素校验 string 并 trim、去空去重；非空时以列表输出。
    - resources (string array, 可选): 逐元素校验 string 并 trim、去空去重；非空时以列表输出。
    - verbs (string array, 可选): 逐元素校验 string 并 trim、去空去重；非空时以列表输出。

  边界:
    - 只输出上述五个字段，不包含 rules 父键、status 或其他字段；五字段均无有效内容时返回空内容。
    - 任一字段不是 array 或元素不是 string 时中断并指出对应字段名。
    - apiGroups 的显式 "" 表示 core API group，必须保留并参与去重，不按去空丢弃；* 仅允许独立出现，apps* 等含 * 的非独立值中断并指出 apiGroups。
    - nonResourceURLs 清洗后非空且 apiGroups、resourceNames、resources 任一非空时中断并指出 nonResourceURLs。
    - nonResourceURLs 元素含 * 时，仅允许元素等于 *，或以 /* 结尾且此前不含 *；其他位置中断并指出 nonResourceURLs。
    - base.get 默认开启别名识别，因此各字段同级 <字段>Alias 隐式生效；除五个字段及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - apiGroups       (string array, 可选) 包含规则的 API 组，"" 表示 core API group
    - nonResourceURLs (string array, 可选) 非资源 URL 路径
    - resourceNames   (string array, 可选) 规则适用的资源名称白名单
    - resources       (string array, 可选) 规则适用的资源列表
    - verbs           (string array, 可选) 规则适用的动作列表

  返回值: 可嵌入 rules 元素的 PolicyRule YAML 字段片段；无有效字段时为空内容。

  示例:
    {{- include "definitions.policyRule" (dict "apiGroups" (list "" "apps") "resources" (list "pods") "verbs" (list "get" "list")) }}
*/ -}}
{{- define "definitions.policyRule" -}}
  {{- /* apiGroups（string array, 可选）: 解析为 array，逐元素校验 string 并 trim，保留显式空字符串，* 仅允许独立出现，去重后非空时以列表输出。 */ -}}
  {{- $_apiGroupsParsed := include "base.get" (list . "apiGroups") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_apiGroupsParsed) "true" }}
    {{- fail "[definitions.policyRule] apiGroups: must be array type" }}
  {{- end }}
  {{- $apiGroups := list }}
  {{- range $_item := $_apiGroupsParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[definitions.policyRule] apiGroups: each item must be string type, got '%s'" (kindOf $_item)) }}
    {{- end }}
    {{- $_apiGroup := trim $_item }}
    {{- if and (contains "*" $_apiGroup) (ne $_apiGroup "*") }}
      {{- fail (printf "[definitions.policyRule] apiGroups: '%s' allows '*' only as a standalone wildcard" $_apiGroup) }}
    {{- end }}
    {{- $apiGroups = mustAppend $apiGroups $_apiGroup }}
  {{- end }}
  {{- $apiGroups = mustUniq $apiGroups }}
  {{- if $apiGroups }}
    {{- include "base.field" (list "apiGroups" $apiGroups "base.slice") }}
  {{- end }}

  {{- /* nonResourceURLs（string array, 可选）: 解析为 array，逐元素校验 string 并 trim，去空去重后校验 * 仅允许作为完整最后一段且与 apiGroups 互斥，非空时以列表输出。 */ -}}
  {{- $_nonResourceURLsParsed := include "base.get" (list . "nonResourceURLs") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_nonResourceURLsParsed) "true" }}
    {{- fail "[definitions.policyRule] nonResourceURLs: must be array type" }}
  {{- end }}
  {{- $nonResourceURLs := list }}
  {{- range $_item := $_nonResourceURLsParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[definitions.policyRule] nonResourceURLs: each item must be string type, got '%s'" (kindOf $_item)) }}
    {{- end }}
    {{- $nonResourceURLs = mustAppend $nonResourceURLs (trim $_item) }}
  {{- end }}
  {{- $nonResourceURLs = mustWithout (mustUniq $nonResourceURLs) "" }}
  {{- range $_item := $nonResourceURLs }}
    {{- if and (contains "*" $_item) (not (or (eq $_item "*") (and (hasSuffix "/*" $_item) (not (contains "*" (trimSuffix "/*" $_item)))))) }}
      {{- fail (printf "[definitions.policyRule] nonResourceURLs: '%s' allows '*' only as the final path segment" $_item) }}
    {{- end }}
  {{- end }}
  {{- if and $nonResourceURLs $apiGroups }}
    {{- fail "[definitions.policyRule] nonResourceURLs: mutually exclusive with apiGroups, resourceNames and resources" }}
  {{- end }}
  {{- if $nonResourceURLs }}
    {{- include "base.field" (list "nonResourceURLs" $nonResourceURLs "base.slice") }}
  {{- end }}

  {{- /* resourceNames（string array, 可选）: 解析为 array，逐元素校验 string 并 trim，去空去重后校验与 nonResourceURLs 互斥，非空时以列表输出。 */ -}}
  {{- $_resourceNamesParsed := include "base.get" (list . "resourceNames") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_resourceNamesParsed) "true" }}
    {{- fail "[definitions.policyRule] resourceNames: must be array type" }}
  {{- end }}
  {{- $resourceNames := list }}
  {{- range $_item := $_resourceNamesParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[definitions.policyRule] resourceNames: each item must be string type, got '%s'" (kindOf $_item)) }}
    {{- end }}
    {{- $resourceNames = mustAppend $resourceNames (trim $_item) }}
  {{- end }}
  {{- $resourceNames = mustWithout (mustUniq $resourceNames) "" }}
  {{- if and $resourceNames $nonResourceURLs }}
    {{- fail "[definitions.policyRule] nonResourceURLs: mutually exclusive with apiGroups, resourceNames and resources" }}
  {{- end }}
  {{- if $resourceNames }}
    {{- include "base.field" (list "resourceNames" $resourceNames "base.slice") }}
  {{- end }}

  {{- /* resources（string array, 可选）: 解析为 array，逐元素校验 string 并 trim，去空去重后校验与 nonResourceURLs 互斥，非空时以列表输出。 */ -}}
  {{- $_resourcesParsed := include "base.get" (list . "resources") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_resourcesParsed) "true" }}
    {{- fail "[definitions.policyRule] resources: must be array type" }}
  {{- end }}
  {{- $resources := list }}
  {{- range $_item := $_resourcesParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[definitions.policyRule] resources: each item must be string type, got '%s'" (kindOf $_item)) }}
    {{- end }}
    {{- $resources = mustAppend $resources (trim $_item) }}
  {{- end }}
  {{- $resources = mustWithout (mustUniq $resources) "" }}
  {{- if and $resources $nonResourceURLs }}
    {{- fail "[definitions.policyRule] nonResourceURLs: mutually exclusive with apiGroups, resourceNames and resources" }}
  {{- end }}
  {{- if $resources }}
    {{- include "base.field" (list "resources" $resources "base.slice") }}
  {{- end }}

  {{- /* verbs（string array, 可选）: 解析为 array，逐元素校验 string 并 trim，去空去重后非空时以列表输出。 */ -}}
  {{- $_verbsParsed := include "base.get" (list . "verbs") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_verbsParsed) "true" }}
    {{- fail "[definitions.policyRule] verbs: must be array type" }}
  {{- end }}
  {{- $verbs := list }}
  {{- range $_item := $_verbsParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[definitions.policyRule] verbs: each item must be string type, got '%s'" (kindOf $_item)) }}
    {{- end }}
    {{- $verbs = mustAppend $verbs (trim $_item) }}
  {{- end }}
  {{- $verbs = mustWithout (mustUniq $verbs) "" }}
  {{- if $verbs }}
    {{- include "base.field" (list "verbs" $verbs "base.slice") }}
  {{- end }}
{{- end }}
