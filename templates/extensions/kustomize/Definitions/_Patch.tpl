{{- /*
  渲染 Kustomize Patch 字段片段。

  行为 (按字段顺序):
    - path (string, 可选): 补丁文件路径，与 patch 严格二选一。
    - patch (string, 可选): 内联补丁内容，与 path 严格二选一，多行内容以块标量输出。
    - target (Selector, 可选): 补丁目标选择器，非空时委托 selector。
    - options (PatchOptions, 可选): 补丁选项，委托 patchOptions。

  边界: 只输出 Patch 字段片段，不输出外层键；path 与 patch 同时设置或均为空时中断；不解析补丁内容。
  入参: Patch 字段 map。
  返回值: 可由 fromYaml 解析的 YAML 字段片段；非法配置中断渲染。
  示例: {{- include "kustomize.definitions.patch" (dict "path" "patch.yaml") }}
*/ -}}
{{- define "kustomize.definitions.patch" -}}
  {{- $_pathRaw := include "base.get" (list . "path") -}}
  {{- $path := include "base.string.normalize" $_pathRaw | trim -}}
  {{- $_patchRaw := include "base.get" (list . "patch") -}}
  {{- $patch := include "base.string.normalize" $_patchRaw -}}
  {{- $hasPath := ne $path "" -}}
  {{- $hasPatch := ne (trim $patch) "" -}}

  {{- if and $hasPath $hasPatch -}}
    {{- fail "[kustomize.definitions.patch] path: path and patch are mutually exclusive" -}}
  {{- end -}}
  {{- if not (or $hasPath $hasPatch) -}}
    {{- fail "[kustomize.definitions.patch] patch: must specify either path or patch" -}}
  {{- end -}}

  {{- /* path（string, 可选）: 补丁文件路径。 */ -}}
  {{- if $hasPath -}}
    {{- include "base.field" (list "path" $path) -}}
  {{- end -}}

  {{- /* patch（string, 可选）: 内联补丁内容。 */ -}}
  {{- if $hasPatch -}}
    {{- include "base.field" (list "patch" $patch) -}}
  {{- end -}}

  {{- /* target（Selector, 可选）: 补丁目标选择器。 */ -}}
  {{- $_targetRaw := include "base.get" (list . "target") -}}
  {{- if ne (trim $_targetRaw) "" -}}
    {{- $_targetParsed := $_targetRaw | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_targetParsed) "true" -}}
      {{- fail "[kustomize.definitions.patch] target: must be object type" -}}
    {{- end -}}
    {{- if $_targetParsed -}}
      {{- $_target := include "kustomize.definitions.selector" $_targetParsed | fromYaml -}}
      {{- if eq (include "base.isFromYamlError" $_target) "true" -}}
        {{- fail "[kustomize.definitions.patch] target: kustomize.definitions.selector returned invalid YAML" -}}
      {{- end -}}
      {{- if $_target -}}
        {{- include "base.field" (list "target" $_target "base.map") -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}

  {{- /* options（PatchOptions, 可选）: 补丁选项。 */ -}}
  {{- $_optionsRaw := include "base.get" (list . "options") -}}
  {{- if ne (trim $_optionsRaw) "" -}}
    {{- $_optionsParsed := $_optionsRaw | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_optionsParsed) "true" -}}
      {{- fail "[kustomize.definitions.patch] options: must be object type" -}}
    {{- end -}}
    {{- if $_optionsParsed -}}
      {{- $_options := include "kustomize.definitions.patchOptions" $_optionsParsed | fromYaml -}}
      {{- if eq (include "base.isFromYamlError" $_options) "true" -}}
        {{- fail "[kustomize.definitions.patch] options: kustomize.definitions.patchOptions returned invalid YAML" -}}
      {{- end -}}
      {{- if $_options -}}
        {{- include "base.field" (list "options" $_options "base.map") -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}
{{- end }}
