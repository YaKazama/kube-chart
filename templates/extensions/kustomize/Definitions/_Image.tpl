{{- /*
  渲染 Kustomize Image 字段片段。

  行为 (按字段顺序):
    - name (string, 必填): 待匹配镜像名。
    - newName (string, 可选): 替换后的镜像名。
    - newTag (string, 可选): 替换后的镜像标签。
    - digest (string, 可选): 替换后的镜像摘要。
    - tagSuffix (string, 可选): 追加到原标签的后缀。

  边界: 只输出 Image 字段片段，不输出外层键；name 必填且 newName/newTag/digest/tagSuffix 至少一个非空；字符串字段保持字符串语义。
  入参: Image 字段 map。
  返回值: 可由 fromYaml 解析的 YAML 字段片段；非法配置中断渲染。
  示例: {{- include "kustomize.definitions.image" (dict "name" "nginx" "newTag" "1.27.0") }}
*/ -}}
{{- define "kustomize.definitions.image" -}}
  {{- $_nameProbe := include "base.get" (list . "name") -}}
  {{- if eq (trim $_nameProbe) "" -}}
    {{- fail "[kustomize.definitions.image] name: required field is missing or empty" -}}
  {{- end -}}
  {{- $_nameRaw := include "base.get" (list . "name" (dict "required" true)) -}}
  {{- $name := include "base.string.normalize" $_nameRaw | trim -}}
  {{- if eq $name "" -}}
    {{- fail "[kustomize.definitions.image] name: required non-empty string" -}}
  {{- end -}}

  {{- $_newNameRaw := include "base.get" (list . "newName") -}}
  {{- $newName := include "base.string.normalize" $_newNameRaw | trim -}}
  {{- $_newTagRaw := include "base.get" (list . "newTag") -}}
  {{- $newTag := include "base.string.normalize" $_newTagRaw | trim -}}
  {{- $_digestRaw := include "base.get" (list . "digest") -}}
  {{- $digest := include "base.string.normalize" $_digestRaw | trim -}}
  {{- $_tagSuffixRaw := include "base.get" (list . "tagSuffix") -}}
  {{- $tagSuffix := include "base.string.normalize" $_tagSuffixRaw | trim -}}

  {{- if not (or $newName $newTag $digest $tagSuffix) -}}
    {{- fail "[kustomize.definitions.image] image: at least one of newName, newTag, digest or tagSuffix is required" -}}
  {{- end -}}

  {{- /* name（string, 必填）: 待匹配镜像名。 */ -}}
  {{- include "base.field" (list "name" $name "quote") -}}

  {{- /* newName（string, 可选）: 替换后的镜像名。 */ -}}
  {{- if $newName -}}
    {{- include "base.field" (list "newName" $newName "quote") -}}
  {{- end -}}

  {{- /* newTag（string, 可选）: 替换后的镜像标签。 */ -}}
  {{- if $newTag -}}
    {{- include "base.field" (list "newTag" $newTag "quote") -}}
  {{- end -}}

  {{- /* digest（string, 可选）: 替换后的镜像摘要。 */ -}}
  {{- if $digest -}}
    {{- include "base.field" (list "digest" $digest "quote") -}}
  {{- end -}}

  {{- /* tagSuffix（string, 可选）: 追加到原标签的后缀。 */ -}}
  {{- if $tagSuffix -}}
    {{- include "base.field" (list "tagSuffix" $tagSuffix "quote") -}}
  {{- end -}}
{{- end }}
