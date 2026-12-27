{{- /*
  渲染 Kustomize KvPairSources 字段片段。

  行为 (按字段顺序):
    - literals (string array, 可选): 字面量键值列表。
    - files (string array, 可选): 文件键值来源列表。
    - envs (string array, 可选): 环境文件来源列表。
    - env (string, 可选): 旧版单数环境文件来源。

  边界: 只输出 KvPairSources 字段片段，不输出外层键；不校验 key=value、key=path 或文件存在性。
  入参: KvPairSources 字段 map。
  返回值: 可由 fromYaml 解析的 YAML 字段片段；全部缺失时返回空输出。
  示例: {{- include "kustomize.definitions.kvPairSources" (dict "literals" (list "A=B")) }}
*/ -}}
{{- define "kustomize.definitions.kvPairSources" -}}
  {{- /* literals（string array, 可选）: 字面量键值列表。 */ -}}
  {{- $_literalsParsed := include "base.get" (list . "literals") | fromYamlArray -}}
  {{- if eq (include "base.isFromYamlArrayError" $_literalsParsed) "true" -}}
    {{- fail "[kustomize.definitions.kvPairSources] literals: must be array type" -}}
  {{- end -}}
  {{- $literals := list -}}
  {{- range $index, $_item := $_literalsParsed -}}
    {{- if not (kindIs "string" $_item) -}}
      {{- fail (printf "[kustomize.definitions.kvPairSources] literals[%d]: must be string type, got '%s'" $index (kindOf $_item)) -}}
    {{- end -}}
    {{- $item := trim $_item -}}
    {{- if eq $item "" -}}
      {{- fail (printf "[kustomize.definitions.kvPairSources] literals[%d]: must not be empty" $index) -}}
    {{- end -}}
    {{- $literals = mustAppend $literals $item -}}
  {{- end -}}
  {{- if $literals -}}
    {{- include "base.field" (list "literals" $literals "base.slice") -}}
  {{- end -}}

  {{- /* files（string array, 可选）: 文件键值来源列表。 */ -}}
  {{- $_filesParsed := include "base.get" (list . "files") | fromYamlArray -}}
  {{- if eq (include "base.isFromYamlArrayError" $_filesParsed) "true" -}}
    {{- fail "[kustomize.definitions.kvPairSources] files: must be array type" -}}
  {{- end -}}
  {{- $files := list -}}
  {{- range $index, $_item := $_filesParsed -}}
    {{- if not (kindIs "string" $_item) -}}
      {{- fail (printf "[kustomize.definitions.kvPairSources] files[%d]: must be string type, got '%s'" $index (kindOf $_item)) -}}
    {{- end -}}
    {{- $item := trim $_item -}}
    {{- if eq $item "" -}}
      {{- fail (printf "[kustomize.definitions.kvPairSources] files[%d]: must not be empty" $index) -}}
    {{- end -}}
    {{- $files = mustAppend $files $item -}}
  {{- end -}}
  {{- if $files -}}
    {{- include "base.field" (list "files" $files "base.slice") -}}
  {{- end -}}

  {{- /* envs（string array, 可选）: 环境文件来源列表。 */ -}}
  {{- $_envsParsed := include "base.get" (list . "envs") | fromYamlArray -}}
  {{- if eq (include "base.isFromYamlArrayError" $_envsParsed) "true" -}}
    {{- fail "[kustomize.definitions.kvPairSources] envs: must be array type" -}}
  {{- end -}}
  {{- $envs := list -}}
  {{- range $index, $_item := $_envsParsed -}}
    {{- if not (kindIs "string" $_item) -}}
      {{- fail (printf "[kustomize.definitions.kvPairSources] envs[%d]: must be string type, got '%s'" $index (kindOf $_item)) -}}
    {{- end -}}
    {{- $item := trim $_item -}}
    {{- if eq $item "" -}}
      {{- fail (printf "[kustomize.definitions.kvPairSources] envs[%d]: must not be empty" $index) -}}
    {{- end -}}
    {{- $envs = mustAppend $envs $item -}}
  {{- end -}}
  {{- if $envs -}}
    {{- include "base.field" (list "envs" $envs "base.slice") -}}
  {{- end -}}

  {{- /* env（string, 可选）: 旧版单数环境文件来源。 */ -}}
  {{- $_envRaw := include "base.get" (list . "env") -}}
  {{- $env := include "base.string.normalize" $_envRaw | trim -}}
  {{- if $env -}}
    {{- include "base.field" (list "env" $env) -}}
  {{- end -}}
{{- end }}
