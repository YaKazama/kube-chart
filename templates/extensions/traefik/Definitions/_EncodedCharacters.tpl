{{- /*
  渲染 encodedCharacters 字段片段。

  行为 (按 CRD schema 字段顺序):
    - allowEncodedBackSlash (boolean, 可选): 是否允许路径中包含编码后的反斜杠字符的请求。
    - allowEncodedHash (boolean, 可选): 是否允许路径中包含编码后的井号字符的请求。
    - allowEncodedNullCharacter (boolean, 可选): 是否允许路径中包含编码后的空字符的请求。
    - allowEncodedPercent (boolean, 可选): 是否允许路径中包含编码后的百分号字符的请求。
    - allowEncodedQuestionMark (boolean, 可选): 是否允许路径中包含编码后的问号字符的请求。
    - allowEncodedSemicolon (boolean, 可选): 是否允许路径中包含编码后的分号字符的请求。
    - allowEncodedSlash (boolean, 可选): 是否允许路径中包含编码后的斜杠字符的请求。

  边界:
    - 只输出 encodedCharacters 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.encodedCharacters] 前缀；委托 base.* 时保留其自身前缀。

  入参: encodedCharacters map。

  返回值: encodedCharacters 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.encodedCharacters" (dict "allowEncodedBackSlash" true) }}
*/ -}}
{{- define "traefik.definitions.encodedCharacters" -}}
  {{- /* allowEncodedBackSlash（boolean, 可选）: 是否允许路径中包含编码后的反斜杠字符的请求。 */ -}}
  {{- $allowEncodedBackSlash := include "base.scalar.bool" (include "base.get" (list . "allowEncodedBackSlash") | trim) }}
  {{- if $allowEncodedBackSlash }}
    {{- include "base.field" (list "allowEncodedBackSlash" $allowEncodedBackSlash "base.bool") }}
  {{- end }}

  {{- /* allowEncodedHash（boolean, 可选）: 是否允许路径中包含编码后的井号字符的请求。 */ -}}
  {{- $allowEncodedHash := include "base.scalar.bool" (include "base.get" (list . "allowEncodedHash") | trim) }}
  {{- if $allowEncodedHash }}
    {{- include "base.field" (list "allowEncodedHash" $allowEncodedHash "base.bool") }}
  {{- end }}

  {{- /* allowEncodedNullCharacter（boolean, 可选）: 是否允许路径中包含编码后的空字符的请求。 */ -}}
  {{- $allowEncodedNullCharacter := include "base.scalar.bool" (include "base.get" (list . "allowEncodedNullCharacter") | trim) }}
  {{- if $allowEncodedNullCharacter }}
    {{- include "base.field" (list "allowEncodedNullCharacter" $allowEncodedNullCharacter "base.bool") }}
  {{- end }}

  {{- /* allowEncodedPercent（boolean, 可选）: 是否允许路径中包含编码后的百分号字符的请求。 */ -}}
  {{- $allowEncodedPercent := include "base.scalar.bool" (include "base.get" (list . "allowEncodedPercent") | trim) }}
  {{- if $allowEncodedPercent }}
    {{- include "base.field" (list "allowEncodedPercent" $allowEncodedPercent "base.bool") }}
  {{- end }}

  {{- /* allowEncodedQuestionMark（boolean, 可选）: 是否允许路径中包含编码后的问号字符的请求。 */ -}}
  {{- $allowEncodedQuestionMark := include "base.scalar.bool" (include "base.get" (list . "allowEncodedQuestionMark") | trim) }}
  {{- if $allowEncodedQuestionMark }}
    {{- include "base.field" (list "allowEncodedQuestionMark" $allowEncodedQuestionMark "base.bool") }}
  {{- end }}

  {{- /* allowEncodedSemicolon（boolean, 可选）: 是否允许路径中包含编码后的分号字符的请求。 */ -}}
  {{- $allowEncodedSemicolon := include "base.scalar.bool" (include "base.get" (list . "allowEncodedSemicolon") | trim) }}
  {{- if $allowEncodedSemicolon }}
    {{- include "base.field" (list "allowEncodedSemicolon" $allowEncodedSemicolon "base.bool") }}
  {{- end }}

  {{- /* allowEncodedSlash（boolean, 可选）: 是否允许路径中包含编码后的斜杠字符的请求。 */ -}}
  {{- $allowEncodedSlash := include "base.scalar.bool" (include "base.get" (list . "allowEncodedSlash") | trim) }}
  {{- if $allowEncodedSlash }}
    {{- include "base.field" (list "allowEncodedSlash" $allowEncodedSlash "base.bool") }}
  {{- end }}
{{- end }}
