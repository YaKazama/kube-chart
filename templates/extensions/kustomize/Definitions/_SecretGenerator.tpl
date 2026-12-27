{{- /*
  渲染 Kustomize SecretGenerator 字段片段。

  行为 (按字段顺序):
    - name (string, 必填): 生成的 Secret 名称。
    - namespace (string, 可选): 生成的 Secret 命名空间。
    - behavior (string, 可选): 生成行为，枚举 create / replace / merge，大小写不敏感归一化。
    - literals (string array, 可选): 字面量键值列表，委托 kvPairSources。
    - files (string array, 可选): 文件键值来源列表，委托 kvPairSources。
    - envs (string array, 可选): 环境文件来源列表，委托 kvPairSources。
    - env (string, 可选): 旧版单数环境文件来源，委托 kvPairSources。
    - type (string, 可选): Secret 类型，不限制具体取值。
    - options (GeneratorOptions, 可选): 生成器选项，委托 generatorOptions。

  边界: 只输出 SecretGenerator 字段片段，不输出外层键；name 必填；不校验 KV 内容与文件存在性。
  入参: SecretGenerator 字段 map。
  返回值: 可由 fromYaml 解析的 YAML 字段片段；非法配置中断渲染。
  示例: {{- include "kustomize.definitions.secretGenerator" (dict "name" "app-secret" "type" "Opaque") }}
*/ -}}
{{- define "kustomize.definitions.secretGenerator" -}}
  {{- /* name（string, 必填）: 生成的 Secret 名称。 */ -}}
  {{- $_nameProbe := include "base.get" (list . "name") -}}
  {{- if eq (trim $_nameProbe) "" -}}
    {{- fail "[kustomize.definitions.secretGenerator] name: required field is missing or empty" -}}
  {{- end -}}
  {{- $_nameRaw := include "base.get" (list . "name" (dict "required" true)) -}}
  {{- $name := include "base.string.normalize" $_nameRaw | trim -}}
  {{- if eq $name "" -}}
    {{- fail "[kustomize.definitions.secretGenerator] name: required non-empty string" -}}
  {{- end -}}
  {{- include "base.field" (list "name" $name) -}}

  {{- /* namespace（string, 可选）: 生成的 Secret 命名空间。 */ -}}
  {{- $_namespaceRaw := include "base.get" (list . "namespace") -}}
  {{- $namespace := include "base.string.normalize" $_namespaceRaw | trim -}}
  {{- if $namespace -}}
    {{- include "base.field" (list "namespace" $namespace) -}}
  {{- end -}}

  {{- /* behavior（string, 可选）: 生成行为。 */ -}}
  {{- $_behaviorRaw := include "base.get" (list . "behavior") -}}
  {{- $behavior := include "base.string.normalize" $_behaviorRaw | trim -}}
  {{- if $behavior -}}
    {{- $behaviorAllows := list "create" "replace" "merge" -}}
    {{- $behavior = include "base.string.enum" (list $behavior $behaviorAllows) -}}
    {{- include "base.field" (list "behavior" $behavior "base.string" $behaviorAllows) -}}
  {{- end -}}

  {{- /* literals/files/envs/env（KvPairSources, 可选）: KV 来源字段。 */ -}}
  {{- $_kv := include "kustomize.definitions.kvPairSources" . | fromYaml -}}
  {{- if eq (include "base.isFromYamlError" $_kv) "true" -}}
    {{- fail "[kustomize.definitions.secretGenerator] kvPairSources: kustomize.definitions.kvPairSources returned invalid YAML" -}}
  {{- end -}}
  {{- if $_kv -}}
    {{- if hasKey $_kv "literals" -}}
      {{- include "base.field" (list "literals" (get $_kv "literals") "base.slice") -}}
    {{- end -}}
    {{- if hasKey $_kv "files" -}}
      {{- include "base.field" (list "files" (get $_kv "files") "base.slice") -}}
    {{- end -}}
    {{- if hasKey $_kv "envs" -}}
      {{- include "base.field" (list "envs" (get $_kv "envs") "base.slice") -}}
    {{- end -}}
    {{- if hasKey $_kv "env" -}}
      {{- include "base.field" (list "env" (get $_kv "env")) -}}
    {{- end -}}
  {{- end -}}

  {{- /* type（string, 可选）: Secret 类型。 */ -}}
  {{- $_typeRaw := include "base.get" (list . "type") -}}
  {{- $type := include "base.string.normalize" $_typeRaw | trim -}}
  {{- if $type -}}
    {{- include "base.field" (list "type" $type) -}}
  {{- end -}}

  {{- /* options（GeneratorOptions, 可选）: 生成器选项。 */ -}}
  {{- $_optionsRaw := include "base.get" (list . "options") -}}
  {{- if ne (trim $_optionsRaw) "" -}}
    {{- $_optionsParsed := $_optionsRaw | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_optionsParsed) "true" -}}
      {{- fail "[kustomize.definitions.secretGenerator] options: must be object type" -}}
    {{- end -}}
    {{- if $_optionsParsed -}}
      {{- $_options := include "kustomize.definitions.generatorOptions" $_optionsParsed | fromYaml -}}
      {{- if eq (include "base.isFromYamlError" $_options) "true" -}}
        {{- fail "[kustomize.definitions.secretGenerator] options: kustomize.definitions.generatorOptions returned invalid YAML" -}}
      {{- end -}}
      {{- if $_options -}}
        {{- include "base.field" (list "options" $_options "base.map") -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}
{{- end }}
