{{- /*
  渲染 Kubernetes storage.k8s.io/v1 StorageClass 资源。

  行为 (按 K8s API 规范字段顺序，apiVersion/kind 置前):
    - apiVersion (string, 必填): 固定渲染为 storage.k8s.io/v1。
    - kind (string, 必填): 固定渲染为 StorageClass。
    - allowVolumeExpansion (boolean, 可选): 按 YAML 标量语义解码并交 base.bool 校验；缺失、null 或空白不输出，显式 false 也输出。
    - allowedTopologies (TopologySelectorTerm array, 可选): 接受原生 TopologySelectorTerm 数组、字符串数组或两者条目混用；字符串条目按空格或逗号分隔，第 1 段为 TopologySelectorLabelRequirement 的 key、其余段为 values，每个字符串条目生成仅含单个 requirement 的 TopologySelectorTerm；缺失、null、空数组或清洗后无有效 term 时不输出，有效 term 去重后输出。
    - metadata (ObjectMeta, 必填): 以当前上下文委托 definitions.objectMeta 渲染；StorageClass 为 cluster-scoped，不输出 namespace。
    - mountOptions (string array, 可选): 只接受 string array，元素必须为 string；trim 后去空并去重，结果非空时输出。
    - parameters (object, 可选): map[string]string；非对象、键或值非 string 时中断，空 map 不输出。
    - provisioner (string, 必填): 必填非空，不额外校验格式。
    - reclaimPolicy (string, 可选): 大小写不敏感归一化为 Delete、Recycle 或 Retain；缺失或空白不输出，非法枚举中断。
    - volumeBindingMode (string, 可选): 大小写不敏感归一化为 Immediate 或 WaitForFirstConsumer；缺失或空白不输出，非法枚举中断。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 StorageClass；移除 _pkind，确保 metadata 使用 StorageClass 身份；不输出 status、文档分隔符或其他资源。
    - metadata 的字段内容由 definitions.objectMeta 收口；当前模板校验其解析错误与非空输出，最终 map 类型由 base.map 校验。
    - allowedTopologies 的 term 校验与渲染由 definitions.topologySelectorTerm 收口；字符串条目切分复用 base.env 的 SPLIT.SPACE_COMMA。
    - 本层透传上下文，不解析嵌套键、不合并上下文。

  入参: 可写 map 上下文，包含 definitions.objectMeta 所需字段以及 allowVolumeExpansion、allowedTopologies、mountOptions、parameters、provisioner、reclaimPolicy、volumeBindingMode。

  返回值: 包含 apiVersion、kind 与生效字段的 StorageClass YAML 字符串。

  示例:
    {{- include "storage.storageClass" (dict "name" "standard" "provisioner" "kubernetes.io/no-provisioner") }}
*/ -}}
{{- define "storage.storageClass" -}}
  {{- $_ := set . "_rkind" "StorageClass" -}}
  {{- $_ := set . "_kind" "StorageClass" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：标识资源使用的版本化 Kubernetes API schema。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "storage.k8s.io/v1"

  {{- /* kind（string）：标识该 REST 资源的类型为 StorageClass。 */ -}}
  {{- nindent 0 "" -}}kind: "StorageClass"

  {{- /* allowVolumeExpansion（boolean, 可选）: 先按 YAML 标量语义识别空白字符串并跳过，其余输入交 base.scalar.bool 归一化并由 base.bool 校验，显式 false 也输出。 */ -}}
  {{- $_allowVolumeExpansionRaw := include "base.get" (list . "allowVolumeExpansion") }}
  {{- $_allowVolumeExpansionScalar := include "base.scalar" $_allowVolumeExpansionRaw | fromYaml }}
  {{- if and (ne $_allowVolumeExpansionScalar.kind "invalid") (not (and (eq $_allowVolumeExpansionScalar.kind "string") (eq (trim $_allowVolumeExpansionScalar.value) ""))) }}
    {{- $allowVolumeExpansion := include "base.scalar.bool" $_allowVolumeExpansionRaw }}
    {{- include "base.field" (list "allowVolumeExpansion" $allowVolumeExpansion "base.bool") }}
  {{- end }}

  {{- /* allowedTopologies（TopologySelectorTerm array, 可选）: 缺失、null、空数组或清洗后无有效 term 时不输出；原生 term 与字符串条目混用时逐条归一化后委托 definitions.topologySelectorTerm，有效 term 去重后输出。 */ -}}
  {{- $_const := include "base.env" "" | fromYaml }}
  {{- $_allowedTopologiesParsed := include "base.get" (list . "allowedTopologies") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_allowedTopologiesParsed) "true" }}
    {{- fail "[storage.storageClass] allowedTopologies: must be array type" }}
  {{- end }}
  {{- $allowedTopologies := list }}
  {{- range $_entry := $_allowedTopologiesParsed }}
    {{- $term := dict }}
    {{- if kindIs "string" $_entry }}
      {{- $_text := trim $_entry }}
      {{- if $_text }}
        {{- $_segments := include "base.slice.cleanup" (list $_text $_const.SPLIT.SPACE_COMMA) | fromYamlArray }}
        {{- if lt (len $_segments) 2 }}
          {{- fail (printf "[storage.storageClass] allowedTopologies: string entry '%s' must contain a key and at least one value" $_text) }}
        {{- end }}
        {{- $term = dict "matchLabelExpressions" (list (dict "key" (first $_segments) "values" (rest $_segments))) }}
      {{- end }}

    {{- else if kindIs "map" $_entry }}
      {{- $term = $_entry }}

    {{- else }}
      {{- fail (printf "[storage.storageClass] allowedTopologies: each item must be string or object type, got '%s'" (kindOf $_entry)) }}
    {{- end }}
    {{- if $term }}
      {{- $_rendered := include "definitions.topologySelectorTerm" $term | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail "[storage.storageClass] allowedTopologies: definitions.topologySelectorTerm returned invalid YAML" }}
      {{- end }}
      {{- if $_rendered }}
        {{- $allowedTopologies = mustAppend $allowedTopologies $_rendered }}
      {{- end }}
    {{- end }}
  {{- end }}
  {{- $allowedTopologies = mustUniq $allowedTopologies }}
  {{- if $allowedTopologies }}
    {{- include "base.field" (list "allowedTopologies" $allowedTopologies "base.slice") }}
  {{- end }}

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据；StorageClass 为 cluster-scoped，不输出 namespace。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[storage.storageClass] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[storage.storageClass] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* mountOptions（string array, 可选）: 仅接受 string array；元素必须为 string，trim 后去空并去重，结果非空时以 base.slice 输出。 */ -}}
  {{- $_mountOptionsParsed := include "base.get" (list . "mountOptions") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_mountOptionsParsed) "true" }}
    {{- fail "[storage.storageClass] mountOptions: must be array type" }}
  {{- end }}
  {{- $mountOptions := list }}
  {{- range $_option := $_mountOptionsParsed }}
    {{- if not (kindIs "string" $_option) }}
      {{- fail (printf "[storage.storageClass] mountOptions: each item must be string type, got '%s'" (kindOf $_option)) }}
    {{- end }}
    {{- $_trimmed := trim $_option }}
    {{- if $_trimmed }}
      {{- $mountOptions = mustAppend $mountOptions $_trimmed }}
    {{- end }}
  {{- end }}
  {{- $mountOptions = mustUniq $mountOptions }}
  {{- if $mountOptions }}
    {{- include "base.field" (list "mountOptions" $mountOptions "base.slice") }}
  {{- end }}

  {{- /* parameters（object, 可选）: 解析为 map[string]string；非对象、键或值非 string 时中断，空 map 不输出。 */ -}}
  {{- $parameters := include "base.get" (list . "parameters") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $parameters) "true" }}
    {{- fail "[storage.storageClass] parameters: must be object type" }}
  {{- end }}
  {{- range $key, $value := $parameters }}
    {{- if not (kindIs "string" $key) }}
      {{- fail (printf "[storage.storageClass] parameters: key must be string type, got '%s'" (kindOf $key)) }}
    {{- end }}
    {{- if not (kindIs "string" $value) }}
      {{- fail (printf "[storage.storageClass] parameters.%s: value must be string type, got '%s'" $key (kindOf $value)) }}
    {{- end }}
  {{- end }}
  {{- if $parameters }}
    {{- include "base.field" (list "parameters" $parameters "base.map") }}
  {{- end }}

  {{- /* provisioner（string, 必填）: 必填取值并按 YAML 标量语义解码后 trim，空白时中断；不额外校验格式。 */ -}}
  {{- $provisioner := include "base.string.normalize" (include "base.get" (list . "provisioner" (dict "required" true))) | trim }}
  {{- if not $provisioner }}
    {{- fail "[storage.storageClass] provisioner: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "provisioner" $provisioner "quote") }}

  {{- /* reclaimPolicy（string, 可选）: 大小写不敏感归一化为官方枚举后由 base.field 校验；缺失或空白不输出。 */ -}}
  {{- $reclaimPolicy := include "base.string.normalize" (include "base.get" (list . "reclaimPolicy")) | trim }}
  {{- if $reclaimPolicy }}
    {{- $reclaimPolicyAllows := list "Delete" "Recycle" "Retain" }}
    {{- $reclaimPolicy = include "base.string.enum" (list $reclaimPolicy $reclaimPolicyAllows) }}
    {{- include "base.field" (list "reclaimPolicy" $reclaimPolicy "base.string" $reclaimPolicyAllows) }}
  {{- end }}

  {{- /* volumeBindingMode（string, 可选）: 大小写不敏感归一化为官方枚举后由 base.field 校验；缺失或空白不输出。 */ -}}
  {{- $volumeBindingMode := include "base.string.normalize" (include "base.get" (list . "volumeBindingMode")) | trim }}
  {{- if $volumeBindingMode }}
    {{- $volumeBindingModeAllows := list "Immediate" "WaitForFirstConsumer" }}
    {{- $volumeBindingMode = include "base.string.enum" (list $volumeBindingMode $volumeBindingModeAllows) }}
    {{- include "base.field" (list "volumeBindingMode" $volumeBindingMode "base.string" $volumeBindingModeAllows) }}
  {{- end }}
{{- end }}
