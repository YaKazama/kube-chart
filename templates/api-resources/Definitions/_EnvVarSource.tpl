{{- /*
  渲染 Kubernetes EnvVarSource 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - configMapKeyRef (ConfigMapKeySelector, 可选): 原样委托 definitions.configMapKeySelector。
    - fieldRef (ObjectFieldSelector, 可选): 原样委托 definitions.objectFieldSelector。
    - fileKeyRef (FileKeySelector, 可选): 原样委托 definitions.fileKeySelector。
    - resourceFieldRef (ResourceFieldSelector, 可选): 原样委托 definitions.resourceFieldSelector。
    - secretKeyRef (SecretKeySelector, 可选): 原样委托 definitions.secretKeySelector。

  边界:
    - 只输出当前出现的那一个 *Ref 字段，不包含 valueFrom 父键；父键由调用方添加。
    - 五个字段互斥，同时出现两个及以上时中断并列出实际字段名；未出现任何字段时输出空内容。
    - 本模板只做互斥校验、字段选择与委托；map 与字符串简写的字段解析、校验、缺省与空内容判断均由对应选择器子模板负责。
    - 字段值既不是 map 也不是 string 时由本模板中断；字符串段数不足时由选择器返回空内容。

  入参: 上下文 map，可包含以下字段之一（互斥）:
    - configMapKeyRef (ConfigMapKeySelector, 可选)
    - fieldRef        (ObjectFieldSelector, 可选)
    - fileKeyRef      (FileKeySelector, 可选)
    - resourceFieldRef (ResourceFieldSelector, 可选)
    - secretKeyRef    (SecretKeySelector, 可选)

  返回值: 以字段名为顶层键的单字段 YAML 片段；无有效内容时为空内容。

  示例:
    {{- include "definitions.envVarSource" (dict "configMapKeyRef" (dict "name" "cfg" "key" "k")) }}
    {{- include "definitions.envVarSource" (dict "secretKeyRef" "db-creds password true") }}
*/ -}}
{{- define "definitions.envVarSource" -}}
  {{- /* 五个互斥字段的配置表：字段名与选择器子模板。 */ -}}
  {{- $sources := list
    (dict "key" "configMapKeyRef" "define" "definitions.configMapKeySelector")
    (dict "key" "fieldRef" "define" "definitions.objectFieldSelector")
    (dict "key" "fileKeyRef" "define" "definitions.fileKeySelector")
    (dict "key" "resourceFieldRef" "define" "definitions.resourceFieldSelector")
    (dict "key" "secretKeyRef" "define" "definitions.secretKeySelector")
  }}

  {{- /* 互斥校验: 先收集实际出现的字段，多个并存时在任何委托前中断。 */ -}}
  {{- $present := list }}
  {{- range $source := $sources }}
    {{- if hasKey $ $source.key }}
      {{- $present = mustAppend $present $source.key }}
    {{- end }}
  {{- end }}
  {{- if gt (len $present) 1 }}
    {{- fail (printf "[definitions.envVarSource] fields: mutually exclusive, got '%v'" (join ", " $present)) }}
  {{- end }}

  {{- range $source := $sources }}
    {{- if hasKey $ $source.key }}
      {{- $raw := get $ $source.key }}
      {{- if not (or (kindIs "map" $raw) (kindIs "string" $raw)) }}
        {{- fail (printf "[definitions.envVarSource] %s: must be object or string, got '%s'" $source.key (kindOf $raw)) }}
      {{- end }}

      {{- /* 原样委托选择器子模板: 空字符串、空 map 与空结果均不输出字段。 */ -}}
      {{- $_rendered := include $source.define $raw | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail (printf "[definitions.envVarSource] %s: invalid YAML output from %s" $source.key $source.define) }}
      {{- end }}
      {{- if $_rendered }}
        {{- include "base.field" (list $source.key $_rendered "base.map") }}
      {{- end }}
    {{- end }}
  {{- end }}
{{- end }}
