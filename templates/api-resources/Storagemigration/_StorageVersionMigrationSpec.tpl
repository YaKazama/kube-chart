{{- /*
  渲染 Kubernetes StorageVersionMigrationSpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - resource (GroupResource, 可选): 支持原生 GroupResource map 或 `<resource> <group>` 字符串简写。缺失、null、空字符串或仅空白时返回空内容且不失败；非空原生 map 委托 definitions.groupResource，空 map `{}` 中断；字符串按 YAML 标量语义解码并 trim，按空格或逗号拆分为恰好 2 段（资源在前、API group 在后），空段仅接受 `""` 或 `''`，非空段不得包含单引号或双引号，非法段数、未加引号空段或带引号非空段中断；解析结果委托 definitions.groupResource，子模板返回无效 YAML 或空内容时中断，非空时以 resource 字段输出。

  边界:
    - 只输出 resource，不包含 spec 父键与 status；除 resource 及其同级别名外的入参字段静默忽略。
    - base.get 默认开启别名识别，因此 resourceAlias 隐式生效。
    - resource 为非 map 且非 string 的类型时由 base.string.normalize 中断。
    - 本模板自身失败消息使用 [storagemigration.storageVersionMigrationSpec] 前缀；委托 base.* 与 definitions.* 时保留其自身前缀。

  入参: 上下文 map，可包含以下字段:
    - resource (GroupResource|string, 可选) 待迁移资源，原生 map 或 `<resource> <group>` 简写

  返回值: 可嵌入 spec 下的 StorageVersionMigrationSpec YAML 字段片段；resource 未设置或为空白时为空内容，非法入参中断渲染。

  示例:
    {{- include "storagemigration.storageVersionMigrationSpec" (dict "resource" (dict "group" "apps" "resource" "deployments")) }}
    {{- include "storagemigration.storageVersionMigrationSpec" (dict "resource" "deployments apps") }}
*/ -}}
{{- define "storagemigration.storageVersionMigrationSpec" -}}
  {{- /* resource（GroupResource, 可选）: base.get 取值并 trim；空输出直接跳过；fromYaml 区分非空原生 map 与字符串简写，简写按空格或逗号拆 2 段且空段仅接受 "" 或 ''，归一化后统一委托 definitions.groupResource 并检查解析错误与非空。 */ -}}
  {{- $_resourceRaw := include "base.get" (list . "resource") | trim }}
  {{- if $_resourceRaw }}
    {{- $_resourceParsed := $_resourceRaw | fromYaml }}
    {{- $groupResource := dict }}
    {{- if and (ne (include "base.isFromYamlError" $_resourceParsed) "true") (kindIs "map" $_resourceParsed) }}
      {{- if not $_resourceParsed }}
        {{- fail "[storagemigration.storageVersionMigrationSpec] resource: must not be empty" }}
      {{- end }}
      {{- $groupResource = $_resourceParsed }}

    {{- else }}
      {{- $resourceText := include "base.string.normalize" $_resourceRaw | trim }}
      {{- if $resourceText }}
        {{- $_const := include "base.env" "" | fromYaml }}
        {{- $_segments := mustRegexSplit $_const.SPLIT.SPACE_COMMA $resourceText -1 }}
        {{- if ne (len $_segments) 2 }}
          {{- fail (printf "[storagemigration.storageVersionMigrationSpec] resource: shorthand must contain exactly 2 segments '<resource> <group>', got '%d'" (len $_segments)) }}
        {{- end }}
        {{- $_resourceSegment := trim (index $_segments 0) }}
        {{- $_groupSegment := trim (index $_segments 1) }}
        {{- if mustHas $_resourceSegment (list "\"\"" "''") }}
          {{- $_resourceSegment = "" }}
        {{- else if or (eq $_resourceSegment "") (or (contains "'" $_resourceSegment) (contains "\"" $_resourceSegment)) }}
          {{- fail (printf "[storagemigration.storageVersionMigrationSpec] resource: invalid resource segment '%s'" $_resourceSegment) }}
        {{- end }}
        {{- if mustHas $_groupSegment (list "\"\"" "''") }}
          {{- $_groupSegment = "" }}
        {{- else if or (eq $_groupSegment "") (or (contains "'" $_groupSegment) (contains "\"" $_groupSegment)) }}
          {{- fail (printf "[storagemigration.storageVersionMigrationSpec] resource: invalid group segment '%s'" $_groupSegment) }}
        {{- end }}
        {{- $groupResource = dict "resource" $_resourceSegment "group" $_groupSegment }}
      {{- end }}
    {{- end }}

    {{- if $groupResource }}
      {{- $_resourceRendered := include "definitions.groupResource" $groupResource | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_resourceRendered) "true" }}
        {{- fail "[storagemigration.storageVersionMigrationSpec] resource: definitions.groupResource returned invalid YAML" }}
      {{- end }}
      {{- if empty $_resourceRendered }}
        {{- fail "[storagemigration.storageVersionMigrationSpec] resource: definitions.groupResource returned empty output" }}
      {{- end }}
      {{- include "base.field" (list "resource" $_resourceRendered "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
