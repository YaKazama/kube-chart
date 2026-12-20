{{- /*
  渲染 gateway.networking.k8s.io/v1 的单个 ParametersReference。

  行为 (按 API 字段顺序):
    - group (Group，必填): 允许显式空字符串或 DNS 子域名，如 gateway.networking.k8s.io；非空值转小写输出。
    - kind (Kind，必填): 保留类型拼写，如 ConfigMap。
    - name (string，必填): 1～253 字符，保留原拼写。
    - namespace (Namespace，可选): 1～63 字符的单个 DNS 标签，非空值转小写输出。

  边界: 只接收已归一化的 ParametersReference 对象 map，不接受字符串简写；字符串简写由 gateway-api.definitions.parametersReference.normalize 归一化；字段缺失、为 null 或取值非法时中断。
  入参: ParametersReference 对象 map，包含必填 group、kind、name 与可选 namespace。
  返回值: 不含列表标记的 ParametersReference YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.parametersReference" (dict "group" "" "kind" "ConfigMap" "name" "params") }}
*/ -}}
{{- define "gateway-api.definitions.parametersReference" -}}
  {{- $patterns := (include "base.env" "" | fromYaml).GATEWAY }}
  {{- $ref := . }}

  {{- /* group（Group，必填）: 显式空字符串指向核心 API 组；非空值按 DNS 子域名校验并转小写。 */ -}}
  {{- $_groupDirect := or (and (hasKey $ref "group") (ne (kindOf (get $ref "group")) "invalid")) (and (hasKey $ref "groupAlias") (ne (kindOf (get $ref "groupAlias")) "invalid")) }}
  {{- $_group := include "base.get" (list $ref "group" (dict "required" (not $_groupDirect))) }}
  {{- $group := include "base.string.normalize" $_group | trim | lower }}
  {{- if $_group }}
    {{- if or (gt (len $group) 253) (not (mustRegexMatch $patterns.SECTION_NAME $group)) }}
      {{- fail "[gateway-api.definitions.parametersReference] group: expected an empty string or a DNS subdomain up to 253 characters, e.g. gateway.networking.k8s.io" }}
    {{- end }}
  {{- end }}
  {{- include "base.field" (list "group" (quote $group) "base.rawString") }}

  {{- /* kind（Kind，必填）: 被引用的资源类型。 */ -}}
  {{- $kind := include "base.string.normalize" (include "base.get" (list $ref "kind" (dict "required" true))) | trim }}
  {{- if not (mustRegexMatch $patterns.KIND $kind) }}
    {{- fail "[gateway-api.definitions.parametersReference] kind: expected 1 to 63 letters, digits or internal hyphens starting with a letter, e.g. ConfigMap" }}
  {{- end }}
  {{- include "base.field" (list "kind" (quote $kind) "base.rawString") }}

  {{- /* name（string，必填）: 被引用的资源名称。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list $ref "name" (dict "required" true))) | trim }}
  {{- if or (not $name) (gt (len (splitList "" $name)) 253) }}
    {{- fail "[gateway-api.definitions.parametersReference] name: expected 1 to 253 characters" }}
  {{- end }}
  {{- include "base.field" (list "name" (quote $name) "base.rawString") }}

  {{- /* namespace（Namespace，可选）: 被引用资源所在命名空间；缺失或 null 时省略。 */ -}}
  {{- $_namespaceDirect := or (and (hasKey $ref "namespace") (ne (kindOf (get $ref "namespace")) "invalid")) (and (hasKey $ref "namespaceAlias") (ne (kindOf (get $ref "namespaceAlias")) "invalid")) }}
  {{- if $_namespaceDirect }}
    {{- $_namespace := include "base.get" (list $ref "namespace") }}
    {{- $namespace := include "base.string.normalize" $_namespace | trim | lower }}
    {{- if or (not $namespace) (gt (len $namespace) 63) (not (mustRegexMatch $patterns.NAMESPACE $namespace)) }}
      {{- fail "[gateway-api.definitions.parametersReference] namespace: expected a single DNS label of 1 to 63 characters, e.g. default" }}
    {{- end }}
    {{- include "base.field" (list "namespace" (quote $namespace) "base.rawString") }}
  {{- end }}
{{- end }}


{{- /*
  把 ParametersReference 字符串简写归一化为对象 map。

  行为:
    - 使用 GATEWAY.GATEWAY_CLASS.PARAMETERS_REF 全量匹配 <name>[#namespace]/<kind>/<group>，依次捕获 name、可选 namespace、kind 与 group。
    - 省略 namespace 时不写入该字段；group 段为空时保留显式空字符串 group。
    - 不校验字段格式与长度，由 gateway-api.definitions.parametersReference 负责。

  边界: 只解析已解码的字符串简写；格式不匹配时中断。

  入参: dict，包含字段路径 key 与字符串简写 value。

  返回值: ParametersReference 对象 map 的 YAML 字符串。

  示例:
    {{- include "gateway-api.definitions.parametersReference.normalize" (dict "key" "parametersRef" "value" "params#infra/ConfigMap/") }}
*/ -}}
{{- define "gateway-api.definitions.parametersReference.normalize" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $key := .key }}
  {{- $value := trim .value }}
  {{- $pattern := $const.GATEWAY.GATEWAY_CLASS.PARAMETERS_REF }}
  {{- if not (mustRegexMatch $pattern $value) }}
    {{- fail (printf "[gateway-api.definitions.parametersReference] %s: invalid ParametersReference %q. Expected <name>[#namespace]/<kind>/<group>" $key $value) }}
  {{- end }}
  {{- $ref := dict
        "group" (mustRegexReplaceAll $pattern $value "$4" | trim)
        "kind" (mustRegexReplaceAll $pattern $value "$3" | trim)
        "name" (mustRegexReplaceAll $pattern $value "$1" | trim) }}
  {{- $_namespace := mustRegexReplaceAll $pattern $value "$2" | trim }}
  {{- if $_namespace }}
    {{- $_ := set $ref "namespace" $_namespace }}
  {{- end }}
  {{- toYaml $ref }}
{{- end }}
