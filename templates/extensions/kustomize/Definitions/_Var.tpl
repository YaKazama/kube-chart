{{- /*
  渲染 Kustomize Var 字段片段。

  行为 (按字段顺序):
    - name (string, 必填): 变量名称。
    - objref (object, 必填): 目标对象引用，委托 varTarget。
    - fieldref (object, 可选): 字段引用，委托 fieldSelector；输出键统一为 fieldPath。

  边界: 只输出 Var 字段片段，不输出外层键；name 与 objref 必填，空对象中断；不解析引用运行期语义。
  入参: Var 字段 map。
  返回值: 可由 fromYaml 解析的 YAML 字段片段；非法配置中断渲染。
  示例: {{- include "kustomize.definitions.var" (dict "name" "SERVICE_NAME" "objref" (dict "kind" "Service" "name" "web")) }}
*/ -}}
{{- define "kustomize.definitions.var" -}}
  {{- /* name（string, 必填）: 变量名称。 */ -}}
  {{- $_nameProbe := include "base.get" (list . "name") -}}
  {{- if eq (trim $_nameProbe) "" -}}
    {{- fail "[kustomize.definitions.var] name: required field is missing or empty" -}}
  {{- end -}}
  {{- $_nameRaw := include "base.get" (list . "name" (dict "required" true)) -}}
  {{- $name := include "base.string.normalize" $_nameRaw | trim -}}
  {{- if eq $name "" -}}
    {{- fail "[kustomize.definitions.var] name: required non-empty string" -}}
  {{- end -}}
  {{- include "base.field" (list "name" $name) -}}

  {{- /* objref（object, 必填）: 目标对象引用。 */ -}}
  {{- $_objrefProbe := include "base.get" (list . "objref") -}}
  {{- if eq (trim $_objrefProbe) "" -}}
    {{- fail "[kustomize.definitions.var] objref: required field is missing or empty" -}}
  {{- end -}}
  {{- $_objrefProbeParsed := $_objrefProbe | fromYaml -}}
  {{- if eq (include "base.isFromYamlError" $_objrefProbeParsed) "true" -}}
    {{- fail "[kustomize.definitions.var] objref: must be object type" -}}
  {{- end -}}
  {{- if not $_objrefProbeParsed -}}
    {{- fail "[kustomize.definitions.var] objref: required field is missing or empty" -}}
  {{- end -}}
  {{- $_objrefRaw := include "base.get" (list . "objref" (dict "required" true)) -}}
  {{- $_objrefParsed := $_objrefRaw | fromYaml -}}
  {{- if eq (include "base.isFromYamlError" $_objrefParsed) "true" -}}
    {{- fail "[kustomize.definitions.var] objref: must be object type" -}}
  {{- end -}}
  {{- if not $_objrefParsed -}}
    {{- fail "[kustomize.definitions.var] objref: required field is missing or empty" -}}
  {{- end -}}
  {{- $_objref := include "kustomize.definitions.varTarget" $_objrefParsed | fromYaml -}}
  {{- if eq (include "base.isFromYamlError" $_objref) "true" -}}
    {{- fail "[kustomize.definitions.var] objref: kustomize.definitions.varTarget returned invalid YAML" -}}
  {{- end -}}
  {{- if not $_objref -}}
    {{- fail "[kustomize.definitions.var] objref: kustomize.definitions.varTarget returned empty output" -}}
  {{- end -}}
  {{- include "base.field" (list "objref" $_objref "base.map") -}}

  {{- /* fieldref（object, 可选）: 字段引用。 */ -}}
  {{- $_fieldrefRaw := include "base.get" (list . "fieldref") -}}
  {{- if ne (trim $_fieldrefRaw) "" -}}
    {{- $_fieldrefParsed := $_fieldrefRaw | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_fieldrefParsed) "true" -}}
      {{- fail "[kustomize.definitions.var] fieldref: must be object type" -}}
    {{- end -}}
    {{- if $_fieldrefParsed -}}
      {{- $_fieldref := include "kustomize.definitions.fieldSelector" $_fieldrefParsed | fromYaml -}}
      {{- if eq (include "base.isFromYamlError" $_fieldref) "true" -}}
        {{- fail "[kustomize.definitions.var] fieldref: kustomize.definitions.fieldSelector returned invalid YAML" -}}
      {{- end -}}
      {{- if $_fieldref -}}
        {{- include "base.field" (list "fieldref" $_fieldref "base.map") -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}
{{- end }}
