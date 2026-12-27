{{- /*
  渲染 Kustomize HelmGlobals 字段片段。

  行为 (按字段顺序):
    - chartHome (string, 可选): 本地 Chart 根目录。
    - configHome (string, 可选): Helm 配置目录。

  边界: 只输出 HelmGlobals 字段片段，不输出外层键；不解析路径、不创建目录。
  入参: HelmGlobals 字段 map。
  返回值: 可由 fromYaml 解析的 YAML 字段片段；全部缺失时返回空输出。
  示例: {{- include "kustomize.definitions.helmGlobals" (dict "chartHome" "charts") }}
*/ -}}
{{- define "kustomize.definitions.helmGlobals" -}}
  {{- /* chartHome（string, 可选）: 本地 Chart 根目录。 */ -}}
  {{- $_chartHomeRaw := include "base.get" (list . "chartHome") -}}
  {{- $chartHome := include "base.string.normalize" $_chartHomeRaw | trim -}}
  {{- if $chartHome -}}
    {{- include "base.field" (list "chartHome" $chartHome) -}}
  {{- end -}}

  {{- /* configHome（string, 可选）: Helm 配置目录。 */ -}}
  {{- $_configHomeRaw := include "base.get" (list . "configHome") -}}
  {{- $configHome := include "base.string.normalize" $_configHomeRaw | trim -}}
  {{- if $configHome -}}
    {{- include "base.field" (list "configHome" $configHome) -}}
  {{- end -}}
{{- end }}
