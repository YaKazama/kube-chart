{{- /*
  渲染 Kustomize Replacement 字段片段。

  行为 (按字段顺序):
    - path (string, 可选): 替换配置文件路径，与内联配置互斥。
    - source (object, 可选): 替换来源选择器，与 sourceValue 二选一，委托 replacementSource。
    - sourceValue (string, 可选): 静态替换值，与 source 二选一。
    - targets (object array, 可选): 替换目标列表，内联时必填非空，逐项委托 replacementTarget。

  边界: 只输出 Replacement 字段片段，不输出外层键；path 与内联配置互斥，source 与 sourceValue 互斥。
  入参: Replacement 字段 map。
  返回值: 可由 fromYaml 解析的 YAML 字段片段；非法配置中断渲染。
  示例: {{- include "kustomize.definitions.replacement" (dict "path" "replacement.yaml") }}
*/ -}}
{{- define "kustomize.definitions.replacement" -}}
  {{- $_pathRaw := include "base.get" (list . "path") -}}
  {{- $path := include "base.string.normalize" $_pathRaw | trim -}}

  {{- $_sourceRaw := include "base.get" (list . "source") -}}
  {{- $_sourceParsed := dict -}}
  {{- $_hasSource := false -}}
  {{- if ne (trim $_sourceRaw) "" -}}
    {{- $_sourceParsed = $_sourceRaw | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_sourceParsed) "true" -}}
      {{- fail "[kustomize.definitions.replacement] source: must be object type" -}}
    {{- end -}}
    {{- if $_sourceParsed -}}
      {{- $_hasSource = true -}}
    {{- end -}}
  {{- end -}}

  {{- $_sourceValueRaw := include "base.get" (list . "sourceValue") -}}
  {{- $sourceValue := include "base.string.normalize" $_sourceValueRaw | trim -}}
  {{- $_targetsParsed := include "base.get" (list . "targets") | fromYamlArray -}}
  {{- if eq (include "base.isFromYamlArrayError" $_targetsParsed) "true" -}}
    {{- fail "[kustomize.definitions.replacement] targets: must be array type" -}}
  {{- end -}}

  {{- $hasSourceValue := ne $sourceValue "" -}}
  {{- $hasTargets := gt (len $_targetsParsed) 0 -}}

  {{- if and $path (or $_hasSource $hasSourceValue $hasTargets) -}}
    {{- fail "[kustomize.definitions.replacement] path: cannot be set with source, sourceValue or targets" -}}
  {{- end -}}

  {{- if $path -}}
    {{- /* path（string, 可选）: 替换配置文件路径。 */ -}}
    {{- include "base.field" (list "path" $path) -}}
  {{- else -}}
    {{- if and $_hasSource $hasSourceValue -}}
      {{- fail "[kustomize.definitions.replacement] source: source and sourceValue are mutually exclusive" -}}
    {{- end -}}
    {{- if not (or $_hasSource $hasSourceValue) -}}
      {{- fail "[kustomize.definitions.replacement] source: must specify either source or sourceValue" -}}
    {{- end -}}
    {{- if not $hasTargets -}}
      {{- fail "[kustomize.definitions.replacement] targets: required field is missing or empty" -}}
    {{- end -}}

    {{- if $_hasSource -}}
      {{- /* source（object, 可选）: 替换来源选择器。 */ -}}
      {{- $_source := include "kustomize.definitions.replacementSource" $_sourceParsed | fromYaml -}}
      {{- if eq (include "base.isFromYamlError" $_source) "true" -}}
        {{- fail "[kustomize.definitions.replacement] source: kustomize.definitions.replacementSource returned invalid YAML" -}}
      {{- end -}}
      {{- if not $_source -}}
        {{- fail "[kustomize.definitions.replacement] source: kustomize.definitions.replacementSource returned empty output" -}}
      {{- end -}}
      {{- include "base.field" (list "source" $_source "base.map") -}}
    {{- else -}}
      {{- /* sourceValue（string, 可选）: 静态替换值。 */ -}}
      {{- include "base.field" (list "sourceValue" $sourceValue "quote") -}}
    {{- end -}}

    {{- /* targets（object array, 可选）: 替换目标列表。 */ -}}
    {{- $targets := list -}}
    {{- range $index, $_item := $_targetsParsed -}}
      {{- if not (kindIs "map" $_item) -}}
        {{- fail (printf "[kustomize.definitions.replacement] targets[%d]: must be object type, got '%s'" $index (kindOf $_item)) -}}
      {{- end -}}
      {{- if not $_item -}}
        {{- fail (printf "[kustomize.definitions.replacement] targets[%d]: must not be empty" $index) -}}
      {{- end -}}
      {{- $_rendered := include "kustomize.definitions.replacementTarget" $_item | fromYaml -}}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" -}}
        {{- fail (printf "[kustomize.definitions.replacement] targets[%d]: kustomize.definitions.replacementTarget returned invalid YAML" $index) -}}
      {{- end -}}
      {{- if not $_rendered -}}
        {{- fail (printf "[kustomize.definitions.replacement] targets[%d]: kustomize.definitions.replacementTarget returned empty output" $index) -}}
      {{- end -}}
      {{- $targets = mustAppend $targets $_rendered -}}
    {{- end -}}
    {{- include "base.field" (list "targets" $targets "base.slice") -}}
  {{- end -}}
{{- end }}
