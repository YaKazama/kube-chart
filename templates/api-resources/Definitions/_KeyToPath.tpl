{{- /*
  渲染 Kubernetes KeyToPath 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - key  (string, 必填): 解码后 trim 判空，按 ConfigMap/Secret data key 字符集校验，并以带引号标量输出。
    - mode (integer, 可选): 接受八进制 0000-0777 或十进制 0-511 的数值/字符串，归一化为十进制 int 输出；缺失或 null 时省略，显式空字符串与仅空白字符串中断。
    - path (string, 必填): 解码后 trim 判空，归一化为相对路径并拒绝绝对路径；归一化结果为 `..` 或以 `../` 开头时中断；以带引号标量输出。

  边界:
    - 只读取 key、mode、path，其他字段静默忽略；按 key、mode、path 顺序输出已生效字段。
    - key 的字符集由 base.env 的 K8S.DATA_KEY 收口，不限首尾字符与最大长度。
    - path 的 trim 与 `.` / `..` 段归一化由 base.path 的 rel 模式完成；前导 `..` 由本模板补足拒绝。
    - mode 的归一化由 base.fileMode 完成，与 defaultMode 语义一致。

  入参: map，形如 `{key: "LOG_LEVEL", path: "app/config.conf", mode: "0400"}`。

  返回值: 可嵌入 KeyToPath 数组元素的 YAML 字段片段。

  示例:
    {{- include "definitions.keyToPath" (dict "key" "LOG_LEVEL" "path" "app/config.conf") }}
      // key: "LOG_LEVEL"
      // path: "app/config.conf"
    {{- include "definitions.keyToPath" (dict "key" "LOG_LEVEL" "path" "a/../b" "mode" "0400") }}
      // key: "LOG_LEVEL"
      // mode: 256
      // path: "b"
*/ -}}
{{- define "definitions.keyToPath" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* key（string, 必填）: 解码后 trim 判空并按 data key 字符集校验，再以带引号标量输出。 */ -}}
  {{- $key := include "base.string.normalize" (include "base.get" (list . "key" (dict "required" true))) | trim }}
  {{- if not $key }}
    {{- fail "[definitions.keyToPath] key: required field is missing or empty" }}
  {{- end }}
  {{- if not (mustRegexMatch $const.K8S.DATA_KEY $key) }}
    {{- fail (printf "[definitions.keyToPath] key: '%s' is not a valid data key" $key) }}
  {{- end }}
  {{- include "base.field" (list "key" $key "quote") }}

  {{- /* mode（integer, 可选）: 按 YAML 标量语义归一化后归一化为十进制 int，显式 0 有效；缺失或 null 时省略，显式空字符串与仅空白字符串中断。 */ -}}
  {{- $_modeRaw := include "base.get" (list . "mode" (dict "allowEmpty" false)) | trim }}
  {{- if $_modeRaw }}
    {{- $mode := (include "base.scalar" $_modeRaw | fromYaml).value | trim }}
    {{- if $mode }}
      {{- include "base.field" (list "mode" (include "base.fileMode" $mode) "base.int") }}
    {{- end }}
  {{- end }}

  {{- /* path（string, 必填）: 解码后 trim 判空，经 rel 模式归一化并拒绝前导 `..`，再以带引号标量输出。 */ -}}
  {{- $path := include "base.string.normalize" (include "base.get" (list . "path" (dict "required" true))) | trim }}
  {{- if not $path }}
    {{- fail "[definitions.keyToPath] path: required field is missing or empty" }}
  {{- end }}
  {{- $path = include "base.path" (list $path "rel") }}
  {{- if or (eq $path "..") (hasPrefix "../" $path) }}
    {{- fail (printf "[definitions.keyToPath] path: '%s' must not be '..' or start with '../'" $path) }}
  {{- end }}
  {{- include "base.field" (list "path" $path "quote") }}
{{- end }}


{{- /*
  归一化单个 KeyToPath 元素。

  行为: string 元素按 K8S.VOLUME.KEY_TO_PATH_ITEM 解析 `<key> <path> [mode]`；空白 string 返回空字符串；map 元素原样使用；其他类型中断。委托 definitions.keyToPath，排除 YAML 解析错误后返回渲染结果。

  入参: list [元素, owner 模板名]。

  边界: 只做元素形态归一化、委托与数据返回；空白 string 返回空字符串且不委托，是否跳过由调用方决定；不去重、不输出字段。

  返回值: 可 fromYaml 解析的 KeyToPath YAML map 文本；空白元素或 definitions.keyToPath 无输出时为空字符串。

  示例:
    {{- include "definitions.keyToPath.item" (list "key path" "definitions.configMapVolumeSource") }}
*/ -}}
{{- define "definitions.keyToPath.item" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $element := index . 0 }}
  {{- $owner := index . 1 }}
  {{- $itemContext := $element }}
  {{- $skip := false }}
  {{- if kindIs "string" $element }}
    {{- $_text := trim $element }}
    {{- if not $_text }}
      {{- $skip = true }}
    {{- else }}
      {{- $_pattern := $const.K8S.VOLUME.KEY_TO_PATH_ITEM }}
      {{- if not (mustRegexMatch $_pattern $_text) }}
        {{- fail (printf "[%s] items: '%s' does not match '<key> <path> [mode]'" $owner $_text) }}
      {{- end }}
      {{- $itemContext = dict "key" (mustRegexReplaceAll $_pattern $_text "$1" | trim) "path" (mustRegexReplaceAll $_pattern $_text "$2" | trim) }}
      {{- $_mode := mustRegexReplaceAll $_pattern $_text "$3" | trim }}
      {{- if $_mode }}
        {{- $_ := set $itemContext "mode" $_mode }}
      {{- end }}
    {{- end }}
  {{- else if not (kindIs "map" $element) }}
    {{- fail (printf "[%s] items: each item must be object or string type, got '%s'" $owner (kindOf $element)) }}
  {{- end }}
  {{- if not $skip }}
    {{- $_parsed := fromYaml (include "definitions.keyToPath" $itemContext) }}
    {{- if eq (include "base.isFromYamlError" $_parsed) "true" }}
      {{- fail (printf "[%s] items: definitions.keyToPath rendered invalid YAML" $owner) }}
    {{- end }}
    {{- if $_parsed }}
      {{- toYamlPretty $_parsed }}
    {{- end }}
  {{- end }}
{{- end }}
