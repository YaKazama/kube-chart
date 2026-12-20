{{- /*
  渲染 gateway.networking.k8s.io/v1 的 BackendTLSPolicySpec 字段片段。

  行为 (按 API 字段顺序):
    - targetRefs (LocalPolicyTargetReferenceWithSectionName array，必填): 接受对象或字符串简写数组，元素可混写；字符串简写由 gateway-api.definitions.localPolicyTargetReferenceWithSectionName.normalize 归一化；拒绝空白字符串、空对象与 null，去重后为 1～16 项，同一 target 混用整资源与 sectionName 选择时中断。
    - validation (BackendTLSPolicyValidation，必填): 接受对象或字符串简写；字符串简写由 gateway-api.definitions.backendTLSPolicyValidation.normalize 归一化；委托 gateway-api.definitions.backendTLSPolicyValidation 渲染。
    - options (object，可选): 字符串键值对，最多 16 项；空对象、null 或未提供时省略。

  边界: 非数组、数组元素为空白字符串/空对象/null、非法元素类型、数量或简写格式、字段取值非法及同一 target 选择冲突时中断。
  入参: 上下文 map，BackendTLSPolicySpec 字段直接位于 `.`，与 ObjectMeta 字段同层；可包含 targetRefs、validation 与 options。
  返回值: BackendTLSPolicySpec YAML 字段片段。

  示例:
    {{- include "gateway-api.policySecurity.backendTLSPolicySpec" (dict "targetRefs" (list "backend/Service/") "validation" "api.example.com@System") }}
*/ -}}
{{- define "gateway-api.policySecurity.backendTLSPolicySpec" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* targetRefs（LocalPolicyTargetReferenceWithSectionName array，必填）: 接受对象或字符串简写数组，拒绝空白字符串、空对象与 null，去重后为 1～16 项；同一 target 混用整资源与 sectionName 选择时中断。 */ -}}
  {{- $_targetRefsParsed := include "base.get" (list . "targetRefs" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_targetRefsParsed) "true" }}
    {{- fail (printf "[gateway-api.policySecurity.backendTLSPolicySpec] targetRefs: %s" (mustFirst $_targetRefsParsed)) }}
  {{- end }}
  {{- $targetRefs := list }}
  {{- $seenTargets := dict }}
  {{- range $_i, $_target := $_targetRefsParsed }}
    {{- if kindIs "string" $_target }}
      {{- if not (trim $_target) }}
        {{- fail (printf "[gateway-api.policySecurity.backendTLSPolicySpec] targetRefs[%d]: must not be empty" $_i) }}
      {{- end }}
      {{- $_target = include "gateway-api.definitions.localPolicyTargetReferenceWithSectionName.normalize" (dict "key" (printf "targetRefs[%d]" $_i) "value" $_target) | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_target) "true" }}
        {{- fail (printf "[gateway-api.policySecurity.backendTLSPolicySpec] targetRefs[%d]: gateway-api.definitions.localPolicyTargetReferenceWithSectionName.normalize returned invalid YAML" $_i) }}
      {{- end }}

    {{- else if kindIs "map" $_target }}
      {{- if not $_target }}
        {{- fail (printf "[gateway-api.policySecurity.backendTLSPolicySpec] targetRefs[%d]: object must not be empty" $_i) }}
      {{- end }}

    {{- else if kindIs "invalid" $_target }}
      {{- fail (printf "[gateway-api.policySecurity.backendTLSPolicySpec] targetRefs[%d]: must not be null" $_i) }}

    {{- else }}
      {{- fail (printf "[gateway-api.policySecurity.backendTLSPolicySpec] targetRefs[%d]: expected object or string type, got '%s'" $_i (kindOf $_target)) }}
    {{- end }}

    {{- $_ref := include "gateway-api.definitions.localPolicyTargetReferenceWithSectionName" $_target | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_ref) "true" }}
      {{- fail (printf "[gateway-api.policySecurity.backendTLSPolicySpec] targetRefs[%d]: gateway-api.definitions.localPolicyTargetReferenceWithSectionName returned invalid YAML" $_i) }}
    {{- end }}

    {{- $_identity := mustToJson (list $_ref.group $_ref.kind $_ref.name) }}
    {{- $_hasSection := hasKey $_ref "sectionName" }}
    {{- if not (hasKey $seenTargets $_identity) }}
      {{- $_ := set $seenTargets $_identity $_hasSection }}
    {{- else if ne (get $seenTargets $_identity) $_hasSection }}
      {{- fail (printf "[gateway-api.policySecurity.backendTLSPolicySpec] targetRefs[%d]: inconsistent use of sectionName for the same target" $_i) }}
    {{- end }}
    {{- $targetRefs = mustAppend $targetRefs $_ref }}
  {{- end }}
  {{- $targetRefs = mustUniq $targetRefs }}
  {{- if or (lt (len $targetRefs) 1) (gt (len $targetRefs) 16) }}
    {{- fail "[gateway-api.policySecurity.backendTLSPolicySpec] targetRefs: expected 1 to 16 entries" }}
  {{- end }}
  {{- include "base.field" (list "targetRefs" $targetRefs "base.slice") }}

  {{- /* validation（BackendTLSPolicyValidation，必填）: 接受对象或字符串简写，归一化后委托 gateway-api.definitions.backendTLSPolicyValidation 渲染。 */ -}}
  {{- $_validationRaw := include "base.get" (list . "validation" (dict "required" true)) }}
  {{- $_validationParsed := $_validationRaw | fromYaml }}
  {{- $validation := dict }}
  {{- if and (ne (include "base.isFromYamlError" $_validationParsed) "true") (kindIs "map" $_validationParsed) }}
    {{- $validation = $_validationParsed }}

  {{- else }}
    {{- $_validationString := include "base.string.normalize" ($_validationRaw | trim) | trim }}
    {{- $validation = include "gateway-api.definitions.backendTLSPolicyValidation.normalize" (dict "key" "validation" "value" $_validationString) | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $validation) "true" }}
      {{- fail "[gateway-api.policySecurity.backendTLSPolicySpec] validation: gateway-api.definitions.backendTLSPolicyValidation.normalize returned invalid YAML" }}
    {{- end }}
  {{- end }}
  {{- $validationOutput := include "gateway-api.definitions.backendTLSPolicyValidation" $validation | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $validationOutput) "true" }}
    {{- fail "[gateway-api.policySecurity.backendTLSPolicySpec] validation: gateway-api.definitions.backendTLSPolicyValidation returned invalid YAML" }}
  {{- end }}
  {{- if empty $validationOutput }}
    {{- fail "[gateway-api.policySecurity.backendTLSPolicySpec] validation: gateway-api.definitions.backendTLSPolicyValidation returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "validation" $validationOutput "base.map") }}

  {{- /* options（object，可选）: keys 为 AnnotationKey，values 为不超过 4096 字符的 string；空对象或 null 时省略。 */ -}}
  {{- $_options := include "base.get" (list . "options") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_options) "true" }}
    {{- fail "[gateway-api.policySecurity.backendTLSPolicySpec] options: must be map type" }}
  {{- end }}
  {{- if $_options }}
    {{- if gt (len $_options) 16 }}
      {{- fail "[gateway-api.policySecurity.backendTLSPolicySpec] options: expected at most 16 entries" }}
    {{- end }}
    {{- range $_key, $_value := $_options }}
      {{- if not (kindIs "string" $_key) }}
        {{- fail (printf "[gateway-api.policySecurity.backendTLSPolicySpec] options: key must be string type, got '%s'" (kindOf $_key)) }}
      {{- end }}
      {{- if or (lt (len $_key) 1) (gt (len (splitList "" $_key)) 253) (not (mustRegexMatch $const.GATEWAY.BACKEND_TLS_POLICY.ANNOTATION_KEY $_key)) }}
        {{- fail (printf "[gateway-api.policySecurity.backendTLSPolicySpec] options.%s: expected an AnnotationKey up to 253 characters" $_key) }}
      {{- end }}
      {{- if not (kindIs "string" $_value) }}
        {{- fail (printf "[gateway-api.policySecurity.backendTLSPolicySpec] options.%s: value must be string type, got '%s'" $_key (kindOf $_value)) }}
      {{- end }}
      {{- if gt (len (splitList "" $_value)) 4096 }}
        {{- fail (printf "[gateway-api.policySecurity.backendTLSPolicySpec] options.%s: value must be at most 4096 characters" $_key) }}
      {{- end }}
    {{- end }}
    {{- include "base.field" (list "options" $_options "base.map") }}
  {{- end }}
{{- end }}
