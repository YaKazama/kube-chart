{{- /*
  渲染 gateway.networking.k8s.io/v1 的 ReferenceGrantSpec。

  行为 (按 API 字段顺序):
    - from (ReferenceGrantFrom array，必填): 接受对象或字符串简写数组，元素可混写；字符串简写归一化后委托 gateway-api.definitions.referenceGrantFrom；拒绝空白字符串、空对象与 null，去重后为 1～16 项。
    - to (ReferenceGrantTo array，必填): 接受对象或字符串简写数组，元素可混写；字符串简写归一化后委托 gateway-api.definitions.referenceGrantTo；拒绝空白字符串、空对象与 null，去重后为 1～16 项。

  边界: 非数组、数组元素为空白字符串/空对象/null、非法元素类型、数量或简写格式中断渲染。
  入参: 上下文 map，ReferenceGrantSpec 字段直接位于 `.`，与 ObjectMeta 字段同层；可包含 from 与 to。
  返回值: ReferenceGrantSpec YAML 字段片段。

  示例:
    {{- include "gateway-api.policySecurity.referenceGrantSpec" (dict "from" (list "gateway.networking.k8s.io/HTTPRoute/default") "to" (list "/Service")) }}
*/ -}}
{{- define "gateway-api.policySecurity.referenceGrantSpec" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* from（ReferenceGrantFrom array，必填）: 接受对象或字符串简写数组，拒绝空白字符串、空对象与 null，去重后为 1～16 项。 */ -}}
  {{- $_from := include "base.get" (list . "from" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_from) "true" }}
    {{- fail (printf "[gateway-api.policySecurity.referenceGrantSpec] from: %s" (mustFirst $_from)) }}
  {{- end }}
  {{- $fromPattern := $const.GATEWAY.REFERENCE_GRANT.FROM }}
  {{- $from := list }}
  {{- range $_i, $_item := $_from }}
    {{- if kindIs "string" $_item }}
      {{- $_value := trim $_item }}
      {{- if not $_value }}
        {{- fail (printf "[gateway-api.policySecurity.referenceGrantSpec] from[%d]: must not be empty" $_i) }}
      {{- end }}
      {{- if not (mustRegexMatch $fromPattern $_value) }}
        {{- fail (printf "[gateway-api.policySecurity.referenceGrantSpec] from[%d]: invalid ReferenceGrantFrom %q. Expected <group>/<kind>/<namespace>" $_i $_value) }}
      {{- end }}
      {{- $_item = dict "group" (mustRegexReplaceAll $fromPattern $_value "$1") "kind" (mustRegexReplaceAll $fromPattern $_value "$2") "namespace" (mustRegexReplaceAll $fromPattern $_value "$3") }}
    {{- else if kindIs "map" $_item }}
      {{- if not $_item }}
        {{- fail (printf "[gateway-api.policySecurity.referenceGrantSpec] from[%d]: object must not be empty" $_i) }}
      {{- end }}
    {{- else if kindIs "invalid" $_item }}
      {{- fail (printf "[gateway-api.policySecurity.referenceGrantSpec] from[%d]: must not be null" $_i) }}
    {{- else }}
      {{- fail (printf "[gateway-api.policySecurity.referenceGrantSpec] from[%d]: expected object or string type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}
    {{- $_rendered := include "gateway-api.definitions.referenceGrantFrom" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[gateway-api.policySecurity.referenceGrantSpec] from[%d]: gateway-api.definitions.referenceGrantFrom returned invalid YAML" $_i) }}
    {{- end }}
    {{- $from = mustAppend $from $_rendered }}
  {{- end }}
  {{- $from = mustUniq $from }}
  {{- if or (lt (len $from) 1) (gt (len $from) 16) }}
    {{- fail "[gateway-api.policySecurity.referenceGrantSpec] from: expected 1 to 16 entries" }}
  {{- end }}
  {{- include "base.field" (list "from" $from "base.slice") }}

  {{- /* to（ReferenceGrantTo array，必填）: 接受对象或字符串简写数组，拒绝空白字符串、空对象与 null，去重后为 1～16 项。 */ -}}
  {{- $_to := include "base.get" (list . "to" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_to) "true" }}
    {{- fail (printf "[gateway-api.policySecurity.referenceGrantSpec] to: %s" (mustFirst $_to)) }}
  {{- end }}
  {{- $toPattern := $const.GATEWAY.REFERENCE_GRANT.TO }}
  {{- $to := list }}
  {{- range $_i, $_item := $_to }}
    {{- if kindIs "string" $_item }}
      {{- $_value := trim $_item }}
      {{- if not $_value }}
        {{- fail (printf "[gateway-api.policySecurity.referenceGrantSpec] to[%d]: must not be empty" $_i) }}
      {{- end }}
      {{- if not (mustRegexMatch $toPattern $_value) }}
        {{- fail (printf "[gateway-api.policySecurity.referenceGrantSpec] to[%d]: invalid ReferenceGrantTo %q. Expected <group>/<kind>[/<name>]" $_i $_value) }}
      {{- end }}
      {{- $_name := mustRegexReplaceAll $toPattern $_value "$3" }}
      {{- $_item = dict "group" (mustRegexReplaceAll $toPattern $_value "$1") "kind" (mustRegexReplaceAll $toPattern $_value "$2") }}
      {{- if $_name }}
        {{- $_ := set $_item "name" $_name }}
      {{- end }}
    {{- else if kindIs "map" $_item }}
      {{- if not $_item }}
        {{- fail (printf "[gateway-api.policySecurity.referenceGrantSpec] to[%d]: object must not be empty" $_i) }}
      {{- end }}
    {{- else if kindIs "invalid" $_item }}
      {{- fail (printf "[gateway-api.policySecurity.referenceGrantSpec] to[%d]: must not be null" $_i) }}
    {{- else }}
      {{- fail (printf "[gateway-api.policySecurity.referenceGrantSpec] to[%d]: expected object or string type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}
    {{- $_rendered := include "gateway-api.definitions.referenceGrantTo" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[gateway-api.policySecurity.referenceGrantSpec] to[%d]: gateway-api.definitions.referenceGrantTo returned invalid YAML" $_i) }}
    {{- end }}
    {{- $to = mustAppend $to $_rendered }}
  {{- end }}
  {{- $to = mustUniq $to }}
  {{- if or (lt (len $to) 1) (gt (len $to) 16) }}
    {{- fail "[gateway-api.policySecurity.referenceGrantSpec] to: expected 1 to 16 entries" }}
  {{- end }}
  {{- include "base.field" (list "to" $to "base.slice") }}
{{- end }}
