{{- /*
  渲染 Kubernetes core/v1 ConfigMap。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string): 固定渲染为 v1。
    - kind (string): 固定渲染为 ConfigMap。
    - binaryData (object, 可选): 字符串键值对；键必须满足 ConfigMap 键规则，值必须为 string，最终按 Base64 输出；binaryDataFileRefs 有有效结果时优先。
    - data (object, 可选): 字符串键值对；键必须满足 ConfigMap 键规则，值必须为 string；dataFileRefs 有有效结果时优先。
    - immutable (boolean, 可选): 按布尔值输出，显式 false 也输出。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta 渲染；name、generateName 与通用字段由该共享能力处理。

  引用字段优先级:
    - dataFileRefs、binaryDataFileRefs 的条目语义与 containers 的 *FileRefs 一致。
    - 同类 *FileRefs 有有效结果时取代对应内联字段，无有效结果时回退内联字段。
    - 配置级不引入 key 语义。

  边界:
    - 只输出当前 ConfigMap，不输出 status、文档分隔符或其他资源。
    - 固定资源身份并将 _kind、_rkind 设置为 ConfigMap，移除 _pkind；控制键不进入输出。
    - metadata 的 name、generateName、labels、annotations 与 namespace 规则由 definitions.objectMeta 负责；该能力返回非法 YAML 或空输出时中断。
    - data / binaryData 缺失、为 null 或空字符串时按未提供处理；非 null 非对象或值非 string 时中断。
    - 空 data / binaryData 对象不输出。
    - data / binaryData 的键为空、包含非法字符或以 .. 开头时中断。
    - 文件引用路径、文件内容、字段路径或解析结果不满足 base.fileRefs 契约时中断。
    - 不校验 data 与 binaryData 的键是否重叠，不校验 ConfigMap 在集群中是否存在。

  入参: 可写 map 上下文，包含 name 以及可选 labels、annotations、namespace、data、binaryData、dataFileRefs、binaryDataFileRefs、immutable。

  返回值: 单个 core/v1 ConfigMap YAML 字符串。

  示例:
    {{- include "core.configMap" (dict "name" "demo" "data" (dict "key" "value")) }}
*/ -}}
{{- define "core.configMap" -}}
  {{- /* _rkind / _kind（string）: 固定资源身份；_pkind 为用户数据中的兼容键，委托 metadata 前移除。 */ -}}
  {{- $_ := set . "_rkind" "ConfigMap" -}}
  {{- $_ := set . "_kind" "ConfigMap" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：固定使用 core/v1。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "v1"

  {{- /* kind（string）：固定资源类型为 ConfigMap。 */ -}}
  {{- nindent 0 "" -}}kind: "ConfigMap"

  {{- /* binaryData（object, 可选）: binaryDataFileRefs 优先；条目先按 string 校验，最终统一 Base64 编码后输出。 */ -}}
  {{- $binaryDataYaml := include "core.configMap.entries" (dict "ctx" . "field" "binaryData" "fileRefs" "binaryDataFileRefs") }}
  {{- if $binaryDataYaml }}
    {{- $binaryData := $binaryDataYaml | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $binaryData) "true" }}
      {{- fail "[core.configMap] binaryData: core.configMap.entries returned invalid YAML" }}
    {{- end }}
    {{- if $binaryData }}
      {{- $encodedYaml := include "base.map.b64enc" $binaryData }}
      {{- $encoded := $encodedYaml | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $encoded) "true" }}
        {{- fail "[core.configMap] binaryData: base.map.b64enc returned invalid YAML" }}
      {{- end }}
      {{- include "base.field" (list "binaryData" $encoded "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* data（object, 可选）: dataFileRefs 优先；条目解析、键校验和值类型由 core.configMap.entries 收口。 */ -}}
  {{- $dataYaml := include "core.configMap.entries" (dict "ctx" . "field" "data" "fileRefs" "dataFileRefs") }}
  {{- if $dataYaml }}
    {{- $data := $dataYaml | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $data) "true" }}
      {{- fail "[core.configMap] data: core.configMap.entries returned invalid YAML" }}
    {{- end }}
    {{- if $data }}
      {{- include "base.field" (list "data" $data "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* immutable（boolean, 可选）: 按 YAML 标量语义归一化后交 base.bool 做布尔类型门禁，显式 false 也输出。 */ -}}
  {{- $immutable := include "base.scalar.bool" (include "base.get" (list . "immutable") | trim) }}
  {{- if $immutable }}
    {{- include "base.field" (list "immutable" $immutable "base.bool") }}
  {{- end }}

  {{- /* metadata（ObjectMeta）：委托 definitions.objectMeta 渲染，name/generateName 与通用字段由该共享能力处理。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[core.configMap] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if not $metadata }}
    {{- fail "[core.configMap] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}
{{- end }}

{{- /*
  解析 ConfigMap data 或 binaryData 的来源并校验条目。

  行为:
    - 优先读取 *FileRefs 并委托 base.fileRefs；输出非空字符串时使用，否则回退内联字段。
    - 来源恢复为 YAML map；无来源时返回空内容，空对象返回 "{}"。
    - 逐项校验键必须为 string 且匹配 K8S.CONFIG_MAP_KEY，值必须为 string。
    - 不输出父级字段，不执行 Base64 编码。

  边界:
    - 只处理 data 或 binaryData 的单个字段来源；不决定最终字段是否输出。
    - 文件引用路径、文件内容、字段提取和合并失败由 base.fileRefs 中断。
    - 不引入配置级 key 语义。

  入参: map，恒含以下字段:
    - ctx      (map, 必填)    当前 ConfigMap 上下文
    - field    (string, 必填) data 或 binaryData
    - fileRefs (string, 必填) dataFileRefs 或 binaryDataFileRefs

  返回值: 已校验对象 YAML 字符串；无来源时为空内容，空对象返回 "{}"。

  示例:
    {{- include "core.configMap.entries" (dict "ctx" . "field" "data" "fileRefs" "dataFileRefs") }}
*/ -}}
{{- define "core.configMap.entries" -}}
  {{- $field := .field }}
  {{- $fileRefsField := .fileRefs }}
  {{- $source := "" }}

  {{- /* *FileRefs（array 或 map, 可选）: 有非空输出时优先于内联字段。 */ -}}
  {{- $_fileRefsRaw := include "base.get" (list .ctx $fileRefsField) | trim }}
  {{- if $_fileRefsRaw }}
    {{- $source = include "base.fileRefs" (list .ctx $_fileRefsRaw) }}
  {{- end }}

  {{- /* 内联字段（object, 可选）: 文件引用无有效结果时回退。 */ -}}
  {{- if not $source }}
    {{- $source = include "base.get" (list .ctx $field) | trim }}
  {{- end }}

  {{- if $source }}
    {{- $entries := $source | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $entries) "true" }}
      {{- fail (printf "[core.configMap.entries] %s: must be object type" $field) }}
    {{- end }}

    {{- $const := include "base.env" "" | fromYaml }}
    {{- range $key, $value := $entries }}
      {{- if not (kindIs "string" $key) }}
        {{- fail (printf "[core.configMap.entries] %s: key must be string type, got '%s'" $field (kindOf $key)) }}
      {{- end }}
      {{- if not (mustRegexMatch $const.K8S.CONFIG_MAP_KEY $key) }}
        {{- fail (printf "[core.configMap.entries] %s: '%s' is not a valid ConfigMap key" $field $key) }}
      {{- end }}
      {{- if not (kindIs "string" $value) }}
        {{- fail (printf "[core.configMap.entries] %s.%s: expected string type, got '%s'" $field $key (kindOf $value)) }}
      {{- end }}
    {{- end }}

    {{- toYamlPretty $entries }}
  {{- end }}
{{- end }}
