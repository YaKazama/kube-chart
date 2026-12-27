{{- /*
  渲染 Kustomize GeneratorOptions 字段片段。

  行为 (按字段顺序):
    - labels (object, 可选): 添加到生成资源的标签映射，委托 stringMap。
    - annotations (object, 可选): 添加到生成资源的注解映射，委托 stringMap。
    - disableNameSuffixHash (boolean, 可选): 是否禁用名称内容哈希后缀，显式 false 输出。
    - immutable (boolean, 可选): 生成资源是否不可变，显式 false 输出。

  边界: 只输出 GeneratorOptions 字段片段，不输出外层键；不注入默认值。
  入参: GeneratorOptions 字段 map。
  返回值: 可由 fromYaml 解析的 YAML 字段片段；全部缺失时返回空输出。
  示例: {{- include "kustomize.definitions.generatorOptions" (dict "disableNameSuffixHash" true) }}
*/ -}}
{{- define "kustomize.definitions.generatorOptions" -}}
  {{- /* labels（object, 可选）: 生成资源标签映射。 */ -}}
  {{- $_labelsRaw := include "base.get" (list . "labels") -}}
  {{- if ne (trim $_labelsRaw) "" -}}
    {{- $_labelsParsed := $_labelsRaw | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_labelsParsed) "true" -}}
      {{- fail "[kustomize.definitions.generatorOptions] labels: must be object type" -}}
    {{- end -}}
    {{- if $_labelsParsed -}}
      {{- $_labels := include "kustomize.definitions.stringMap" $_labelsParsed | fromYaml -}}
      {{- if eq (include "base.isFromYamlError" $_labels) "true" -}}
        {{- fail "[kustomize.definitions.generatorOptions] labels: kustomize.definitions.stringMap returned invalid YAML" -}}
      {{- end -}}
      {{- if $_labels -}}
        {{- include "base.field" (list "labels" $_labels "base.map") -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}

  {{- /* annotations（object, 可选）: 生成资源注解映射。 */ -}}
  {{- $_annotationsRaw := include "base.get" (list . "annotations") -}}
  {{- if ne (trim $_annotationsRaw) "" -}}
    {{- $_annotationsParsed := $_annotationsRaw | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_annotationsParsed) "true" -}}
      {{- fail "[kustomize.definitions.generatorOptions] annotations: must be object type" -}}
    {{- end -}}
    {{- if $_annotationsParsed -}}
      {{- $_annotations := include "kustomize.definitions.stringMap" $_annotationsParsed | fromYaml -}}
      {{- if eq (include "base.isFromYamlError" $_annotations) "true" -}}
        {{- fail "[kustomize.definitions.generatorOptions] annotations: kustomize.definitions.stringMap returned invalid YAML" -}}
      {{- end -}}
      {{- if $_annotations -}}
        {{- include "base.field" (list "annotations" $_annotations "base.map") -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}

  {{- /* disableNameSuffixHash（boolean, 可选）: 是否禁用名称内容哈希后缀。 */ -}}
  {{- $disableNameSuffixHash := include "base.scalar.bool" (include "base.get" (list . "disableNameSuffixHash") | trim) -}}
  {{- if $disableNameSuffixHash -}}
    {{- include "base.field" (list "disableNameSuffixHash" $disableNameSuffixHash "base.bool") -}}
  {{- end -}}

  {{- /* immutable（boolean, 可选）: 生成资源是否不可变。 */ -}}
  {{- $immutable := include "base.scalar.bool" (include "base.get" (list . "immutable") | trim) -}}
  {{- if $immutable -}}
    {{- include "base.field" (list "immutable" $immutable "base.bool") -}}
  {{- end -}}
{{- end }}
