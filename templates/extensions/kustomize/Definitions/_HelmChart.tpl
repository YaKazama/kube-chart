{{- /*
  渲染 Kustomize HelmChart 字段片段。

  行为 (按字段顺序):
    - name (string, 必填): Chart 名称。
    - repo (string, 可选): Chart 仓库地址。
    - version (string, 可选): Chart 版本。
    - releaseName (string, 可选): Release 名称。
    - namespace (string, 可选): 目标命名空间。
    - valuesFile (string, 可选): values 文件路径。
    - additionalValuesFiles (string array, 可选): 附加 values 文件路径列表。
    - valuesInline (object, 可选): 内联 values 映射，保留任意值类型。
    - valuesMerge (string, 可选): values 合并方式，枚举 merge / override / replace，大小写不敏感归一化。
    - includeCRDs (boolean, 可选): 是否包含 CRD，显式 false 输出。
    - skipHooks (boolean, 可选): 是否跳过 hooks，显式 false 输出。
    - skipTests (boolean, 可选): 是否跳过 tests，显式 false 输出。
    - apiVersions (string array, 可选): Capabilities.APIVersions 列表。
    - nameTemplate (string, 可选): Release 名称模板。
    - kubeVersion (string, 可选): Helm 目标 Kubernetes 版本。
    - debug (boolean, 可选): 是否开启 Helm 调试，显式 false 输出。
    - devel (boolean, 可选): 是否允许 devel 版本，显式 false 输出。

  边界: 只输出 HelmChart 字段片段，不输出外层键；name 必填；不解析 Chart 与 values 文件内容。
  入参: HelmChart 字段 map。
  返回值: 可由 fromYaml 解析的 YAML 字段片段；非法配置中断渲染。
  示例: {{- include "kustomize.definitions.helmChart" (dict "name" "demo-chart") }}
*/ -}}
{{- define "kustomize.definitions.helmChart" -}}
  {{- /* name（string, 必填）: Chart 名称。 */ -}}
  {{- $_nameProbe := include "base.get" (list . "name") -}}
  {{- if eq (trim $_nameProbe) "" -}}
    {{- fail "[kustomize.definitions.helmChart] name: required field is missing or empty" -}}
  {{- end -}}
  {{- $_nameRaw := include "base.get" (list . "name" (dict "required" true)) -}}
  {{- $name := include "base.string.normalize" $_nameRaw | trim -}}
  {{- if eq $name "" -}}
    {{- fail "[kustomize.definitions.helmChart] name: required non-empty string" -}}
  {{- end -}}
  {{- include "base.field" (list "name" $name) -}}

  {{- /* repo（string, 可选）: Chart 仓库地址。 */ -}}
  {{- $_repoRaw := include "base.get" (list . "repo") -}}
  {{- $repo := include "base.string.normalize" $_repoRaw | trim -}}
  {{- if $repo -}}
    {{- include "base.field" (list "repo" $repo) -}}
  {{- end -}}

  {{- /* version（string, 可选）: Chart 版本。 */ -}}
  {{- $_versionRaw := include "base.get" (list . "version") -}}
  {{- $version := include "base.string.normalize" $_versionRaw | trim -}}
  {{- if $version -}}
    {{- include "base.field" (list "version" $version "quote") -}}
  {{- end -}}

  {{- /* releaseName（string, 可选）: Release 名称。 */ -}}
  {{- $_releaseNameRaw := include "base.get" (list . "releaseName") -}}
  {{- $releaseName := include "base.string.normalize" $_releaseNameRaw | trim -}}
  {{- if $releaseName -}}
    {{- include "base.field" (list "releaseName" $releaseName) -}}
  {{- end -}}

  {{- /* namespace（string, 可选）: 目标命名空间。 */ -}}
  {{- $_namespaceRaw := include "base.get" (list . "namespace") -}}
  {{- $namespace := include "base.string.normalize" $_namespaceRaw | trim -}}
  {{- if $namespace -}}
    {{- include "base.field" (list "namespace" $namespace) -}}
  {{- end -}}

  {{- /* valuesFile（string, 可选）: values 文件路径。 */ -}}
  {{- $_valuesFileRaw := include "base.get" (list . "valuesFile") -}}
  {{- $valuesFile := include "base.string.normalize" $_valuesFileRaw | trim -}}
  {{- if $valuesFile -}}
    {{- include "base.field" (list "valuesFile" $valuesFile) -}}
  {{- end -}}

  {{- /* additionalValuesFiles（string array, 可选）: 附加 values 文件路径列表。 */ -}}
  {{- $_additionalValuesFilesParsed := include "base.get" (list . "additionalValuesFiles") | fromYamlArray -}}
  {{- if eq (include "base.isFromYamlArrayError" $_additionalValuesFilesParsed) "true" -}}
    {{- fail "[kustomize.definitions.helmChart] additionalValuesFiles: must be array type" -}}
  {{- end -}}
  {{- $additionalValuesFiles := list -}}
  {{- range $index, $_item := $_additionalValuesFilesParsed -}}
    {{- if not (kindIs "string" $_item) -}}
      {{- fail (printf "[kustomize.definitions.helmChart] additionalValuesFiles[%d]: must be string type, got '%s'" $index (kindOf $_item)) -}}
    {{- end -}}
    {{- $item := trim $_item -}}
    {{- if eq $item "" -}}
      {{- fail (printf "[kustomize.definitions.helmChart] additionalValuesFiles[%d]: must not be empty" $index) -}}
    {{- end -}}
    {{- $additionalValuesFiles = mustAppend $additionalValuesFiles $item -}}
  {{- end -}}
  {{- if $additionalValuesFiles -}}
    {{- include "base.field" (list "additionalValuesFiles" $additionalValuesFiles "base.slice") -}}
  {{- end -}}

  {{- /* valuesInline（object, 可选）: 内联 values 映射。 */ -}}
  {{- $_valuesInlineRaw := include "base.get" (list . "valuesInline") -}}
  {{- if ne (trim $_valuesInlineRaw) "" -}}
    {{- $_valuesInlineParsed := $_valuesInlineRaw | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_valuesInlineParsed) "true" -}}
      {{- fail "[kustomize.definitions.helmChart] valuesInline: must be object type" -}}
    {{- end -}}
    {{- if $_valuesInlineParsed -}}
      {{- include "base.field" (list "valuesInline" $_valuesInlineParsed "base.map") -}}
    {{- end -}}
  {{- end -}}

  {{- /* valuesMerge（string, 可选）: values 合并方式。 */ -}}
  {{- $_valuesMergeRaw := include "base.get" (list . "valuesMerge") -}}
  {{- $valuesMerge := include "base.string.normalize" $_valuesMergeRaw | trim -}}
  {{- if $valuesMerge -}}
    {{- $valuesMergeAllows := list "merge" "override" "replace" -}}
    {{- $valuesMerge = include "base.string.enum" (list $valuesMerge $valuesMergeAllows) -}}
    {{- include "base.field" (list "valuesMerge" $valuesMerge "base.string" $valuesMergeAllows) -}}
  {{- end -}}

  {{- /* includeCRDs（boolean, 可选）: 是否包含 CRD。 */ -}}
  {{- $includeCRDs := include "base.scalar.bool" (include "base.get" (list . "includeCRDs") | trim) -}}
  {{- if $includeCRDs -}}
    {{- include "base.field" (list "includeCRDs" $includeCRDs "base.bool") -}}
  {{- end -}}

  {{- /* skipHooks（boolean, 可选）: 是否跳过 hooks。 */ -}}
  {{- $skipHooks := include "base.scalar.bool" (include "base.get" (list . "skipHooks") | trim) -}}
  {{- if $skipHooks -}}
    {{- include "base.field" (list "skipHooks" $skipHooks "base.bool") -}}
  {{- end -}}

  {{- /* skipTests（boolean, 可选）: 是否跳过 tests。 */ -}}
  {{- $skipTests := include "base.scalar.bool" (include "base.get" (list . "skipTests") | trim) -}}
  {{- if $skipTests -}}
    {{- include "base.field" (list "skipTests" $skipTests "base.bool") -}}
  {{- end -}}

  {{- /* apiVersions（string array, 可选）: Capabilities.APIVersions 列表。 */ -}}
  {{- $_apiVersionsParsed := include "base.get" (list . "apiVersions") | fromYamlArray -}}
  {{- if eq (include "base.isFromYamlArrayError" $_apiVersionsParsed) "true" -}}
    {{- fail "[kustomize.definitions.helmChart] apiVersions: must be array type" -}}
  {{- end -}}
  {{- $apiVersions := list -}}
  {{- range $index, $_item := $_apiVersionsParsed -}}
    {{- if not (kindIs "string" $_item) -}}
      {{- fail (printf "[kustomize.definitions.helmChart] apiVersions[%d]: must be string type, got '%s'" $index (kindOf $_item)) -}}
    {{- end -}}
    {{- $item := trim $_item -}}
    {{- if eq $item "" -}}
      {{- fail (printf "[kustomize.definitions.helmChart] apiVersions[%d]: must not be empty" $index) -}}
    {{- end -}}
    {{- $apiVersions = mustAppend $apiVersions $item -}}
  {{- end -}}
  {{- if $apiVersions -}}
    {{- include "base.field" (list "apiVersions" $apiVersions "base.slice") -}}
  {{- end -}}

  {{- /* nameTemplate（string, 可选）: Release 名称模板。 */ -}}
  {{- $_nameTemplateRaw := include "base.get" (list . "nameTemplate") -}}
  {{- $nameTemplate := include "base.string.normalize" $_nameTemplateRaw | trim -}}
  {{- if $nameTemplate -}}
    {{- include "base.field" (list "nameTemplate" $nameTemplate "quote") -}}
  {{- end -}}

  {{- /* kubeVersion（string, 可选）: Helm 目标 Kubernetes 版本。 */ -}}
  {{- $_kubeVersionRaw := include "base.get" (list . "kubeVersion") -}}
  {{- $kubeVersion := include "base.string.normalize" $_kubeVersionRaw | trim -}}
  {{- if $kubeVersion -}}
    {{- include "base.field" (list "kubeVersion" $kubeVersion "quote") -}}
  {{- end -}}

  {{- /* debug（boolean, 可选）: 是否开启 Helm 调试。 */ -}}
  {{- $debug := include "base.scalar.bool" (include "base.get" (list . "debug") | trim) -}}
  {{- if $debug -}}
    {{- include "base.field" (list "debug" $debug "base.bool") -}}
  {{- end -}}

  {{- /* devel（boolean, 可选）: 是否允许 devel 版本。 */ -}}
  {{- $devel := include "base.scalar.bool" (include "base.get" (list . "devel") | trim) -}}
  {{- if $devel -}}
    {{- include "base.field" (list "devel" $devel "base.bool") -}}
  {{- end -}}
{{- end }}
