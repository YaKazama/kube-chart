{{- /*
  渲染 Kubernetes core/v1 Secret。

  行为 (按 K8s API 参考字段顺序，apiVersion/kind 置前):
    - apiVersion (string): 固定渲染为 v1。
    - kind (string): 固定渲染为 Secret。
    - data (object, 可选): 字符串键值对；键必须匹配 Secret 键字符集，值必须为 string，最终按 Base64 输出；dataFileRefs 有有效结果时优先。
    - immutable (boolean, 可选): 按布尔值输出，显式 false 也输出。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta 渲染；name、fullname、generateName 与通用字段由该共享能力处理。
    - stringData (object, 可选): 字符串键值对；键必须匹配 Secret 键字符集，值必须为 string，按明文输出；stringDataFileRefs 有有效结果时优先。
    - type (string, 可选): 仅接受 8 个内置值；大小写不敏感归一化为官方拼写；缺失时输出 Opaque。

  引用字段优先级:
    - dataFileRefs、stringDataFileRefs 的条目语义与 containers 的 *FileRefs 一致。
    - 同类 *FileRefs 有有效结果时取代对应内联字段，无有效结果时回退内联字段。
    - 空对象结果视为有效结果并省略字段，不回退内联字段。
    - 配置级不引入 key 语义。

  类型规则:
    - 同一个 Secret 只应用一种 type；额外数据键保留。
    - Opaque 无必需数据键；service-account-token 要求 metadata.annotations["kubernetes.io/service-account.name"]。
    - dockercfg、dockerconfigjson、ssh-auth 分别要求 .dockercfg、.dockerconfigjson、ssh-privatekey。
    - basic-auth 要求 username、password 至少一个；tls 要求 tls.crt、tls.key；bootstrap.kubernetes.io/token 要求 token-id、token-secret。

  dockerRegistry 简写:
    - 仅 type 为 kubernetes.io/dockercfg 或 kubernetes.io/dockerconfigjson 时处理；其他 type 忽略该字段。
    - registry、username、password 为必填非空 string；email 为可选 string，缺失时使用空字符串。
    - dockerRegistry 与 .dockercfg、.dockerconfigjson 互斥，同时出现时中断。
    - dockercfg 生成不带 auths 包裹的 registry map；dockerconfigjson 生成带 auths 包裹的配置；auth 为 base64(username:password)。

  边界:
    - 只输出当前 Secret，不输出 status、文档分隔符或其他资源。
    - 固定资源身份并将 _kind、_rkind 设置为 Secret，移除 _pkind；控制键不进入输出。
    - metadata 的 name、fullname、generateName、labels、annotations 与 namespace 规则由 definitions.objectMeta 负责；该能力返回非法 YAML 或空输出时中断。
    - data / stringData 缺失、为 null 或空字符串时按未提供处理；非 null 非对象或值非 string 时中断。
    - 空 data / stringData 对象不输出；data 与 stringData 同名键时中断。
    - data / stringData 的键为空或包含非法字符时中断；允许 .、.. 与 ..foo 等字符集内键。
    - type 为空字符串、null、非 string 或不在 8 个内置值内时中断。
    - 缺失 type 的必需数据键、缺失 service-account-token annotation 时中断。
    - dockerRegistry 非 object、缺少 registry/username/password，或与 .dockercfg / .dockerconfigjson 同时出现时中断。
    - 文件引用路径、文件内容、字段路径或解析结果不满足 base.fileRefs 契约时中断。
    - 不校验 JSON 内容、TLS 证书与私钥匹配、bootstrap token 值格式、1MiB 限制、服务端 apply 合并语义或 Secret 是否存在于集群。

  入参: 可写 map 上下文，包含 name 以及可选 fullname、generateName、labels、annotations、namespace、type、data、stringData、dataFileRefs、stringDataFileRefs、dockerRegistry、immutable。

  返回值: 单个 core/v1 Secret YAML 字符串。

  示例:
    {{- include "core.secret" (dict "name" "demo" "type" "Opaque" "data" (dict "key" "value")) }}
*/ -}}
{{- define "core.secret" -}}
  {{- /* _rkind / _kind（string）: 固定资源身份；_pkind 为用户数据中的兼容键，委托 metadata 前移除。 */ -}}
  {{- $_ := set . "_rkind" "Secret" -}}
  {{- $_ := set . "_kind" "Secret" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* data / stringData（object, 可选）: 提前解析来源并校验条目，供 type 专属必需键与同名键检查使用，随后按字段顺序渲染。 */ -}}
  {{- $data := include "core.secret.entries" (dict "ctx" . "field" "data" "fileRefs" "dataFileRefs") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $data) "true" }}
    {{- fail "[core.secret] data: core.secret.entries returned invalid YAML" }}
  {{- end }}

  {{- $stringData := include "core.secret.entries" (dict "ctx" . "field" "stringData" "fileRefs" "stringDataFileRefs") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $stringData) "true" }}
    {{- fail "[core.secret] stringData: core.secret.entries returned invalid YAML" }}
  {{- end }}

  {{- /* type（string, 可选）: 缺失时默认 Opaque；存在时读取、解码并归一化为 8 个官方值之一；渲染在字段末尾。 */ -}}
  {{- $typeAllows := list
    "Opaque"
    "kubernetes.io/service-account-token"
    "kubernetes.io/dockercfg"
    "kubernetes.io/dockerconfigjson"
    "kubernetes.io/basic-auth"
    "kubernetes.io/ssh-auth"
    "kubernetes.io/tls"
    "bootstrap.kubernetes.io/token"
  }}
  {{- $typePresent := or (hasKey . "type") (hasKey . "typeAlias") }}
  {{- $type := "Opaque" }}
  {{- if $typePresent }}
    {{- $_typeRaw := include "base.get" (list . "type") | trim }}
    {{- if not $_typeRaw }}
      {{- fail (printf "[core.secret] type: must be one of %v" $typeAllows) }}
    {{- end }}
    {{- $type = include "base.string.enum" (list (include "base.string.normalize" $_typeRaw | trim) $typeAllows) }}
  {{- end }}

  {{- /* data / stringData 同名键: 冲突时在类型校验和渲染前中断。 */ -}}
  {{- $allKeys := dict }}
  {{- range $key, $_value := $data }}
    {{- if hasKey $stringData $key }}
      {{- fail (printf "[core.secret] data/stringData: key '%s' is defined in both fields" $key) }}
    {{- end }}
    {{- $_ := set $allKeys $key true }}
  {{- end }}
  {{- range $key, $_value := $stringData }}
    {{- $_ := set $allKeys $key true }}
  {{- end }}

  {{- /* dockerRegistry（object, 可选）: dockercfg / dockerconfigjson 的凭据简写；生成对应默认键并与两个默认键互斥。 */ -}}
  {{- if or (eq $type "kubernetes.io/dockercfg") (eq $type "kubernetes.io/dockerconfigjson") }}
    {{- $dockerRegistry := include "base.get" (list . "dockerRegistry") | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $dockerRegistry) "true" }}
      {{- fail "[core.secret] dockerRegistry: must be object type" }}
    {{- end }}
    {{- if $dockerRegistry }}
      {{- if or (hasKey $allKeys ".dockercfg") (hasKey $allKeys ".dockerconfigjson") }}
        {{- fail "[core.secret] dockerRegistry: cannot be combined with '.dockercfg' or '.dockerconfigjson'" }}
      {{- end }}

      {{- $registry := include "base.string.normalize" (include "base.get" (list $dockerRegistry "registry")) | trim }}
      {{- if eq $registry "" }}
        {{- fail "[core.secret] dockerRegistry.registry: required field is missing or empty" }}
      {{- end }}
      {{- $username := include "base.string.normalize" (include "base.get" (list $dockerRegistry "username")) | trim }}
      {{- if eq $username "" }}
        {{- fail "[core.secret] dockerRegistry.username: required field is missing or empty" }}
      {{- end }}
      {{- $password := include "base.string.normalize" (include "base.get" (list $dockerRegistry "password")) }}
      {{- if eq (trim $password) "" }}
        {{- fail "[core.secret] dockerRegistry.password: required field is missing or empty" }}
      {{- end }}
      {{- $email := include "base.string.normalize" (include "base.get" (list $dockerRegistry "email")) | trim }}

      {{- $auth := printf "%s:%s" $username $password | b64enc }}
      {{- $authEntry := dict "username" $username "password" $password "email" $email "auth" $auth }}
      {{- $registryKey := ".dockercfg" }}
      {{- $registryValue := dict $registry $authEntry | toJson }}
      {{- if eq $type "kubernetes.io/dockerconfigjson" }}
        {{- $registryKey = ".dockerconfigjson" }}
        {{- $registryValue = dict "auths" (dict $registry $authEntry) | toJson }}
      {{- end }}
      {{- $_ := set $data $registryKey $registryValue }}
      {{- $_ := set $allKeys $registryKey true }}
    {{- end }}
  {{- end }}

  {{- /* type 专属必需键: 数据类必需键按 data / stringData 合并键集合校验，annotation 单独校验。 */ -}}
  {{- $requiredKeys := list }}
  {{- if eq $type "kubernetes.io/service-account-token" }}
    {{- $annotations := include "base.get" (list . "annotations") | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $annotations) "true" }}
      {{- fail "[core.secret] annotations: must be object type" }}
    {{- end }}
    {{- if not (hasKey $annotations "kubernetes.io/service-account.name") }}
      {{- fail "[core.secret] type: 'kubernetes.io/service-account-token' requires annotation 'kubernetes.io/service-account.name'" }}
    {{- end }}
    {{- $serviceAccountName := get $annotations "kubernetes.io/service-account.name" }}
    {{- if not (kindIs "string" $serviceAccountName) }}
      {{- fail "[core.secret] annotations['kubernetes.io/service-account.name']: expected string type" }}
    {{- end }}
    {{- if eq (trim $serviceAccountName) "" }}
      {{- fail "[core.secret] annotations['kubernetes.io/service-account.name']: must not be empty" }}
    {{- end }}

  {{- else if eq $type "kubernetes.io/basic-auth" }}
    {{- if not (or (hasKey $allKeys "username") (hasKey $allKeys "password")) }}
      {{- fail "[core.secret] data/stringData: type 'kubernetes.io/basic-auth' requires at least one of 'username', 'password'" }}
    {{- end }}

  {{- else if eq $type "kubernetes.io/dockercfg" }}
    {{- $requiredKeys = list ".dockercfg" }}

  {{- else if eq $type "kubernetes.io/dockerconfigjson" }}
    {{- $requiredKeys = list ".dockerconfigjson" }}

  {{- else if eq $type "kubernetes.io/ssh-auth" }}
    {{- $requiredKeys = list "ssh-privatekey" }}

  {{- else if eq $type "kubernetes.io/tls" }}
    {{- $requiredKeys = list "tls.crt" "tls.key" }}

  {{- else if eq $type "bootstrap.kubernetes.io/token" }}
    {{- $requiredKeys = list "token-id" "token-secret" }}
  {{- end }}
  {{- range $requiredKey := $requiredKeys }}
    {{- if not (hasKey $allKeys $requiredKey) }}
      {{- fail (printf "[core.secret] data/stringData: type '%s' requires key '%s'" $type $requiredKey) }}
    {{- end }}
  {{- end }}

  {{- /* data（object, 可选）: 条目已校验；统一 Base64 编码。 */ -}}
  {{- $dataEncoded := dict }}
  {{- if $data }}
    {{- $dataEncoded = include "base.map.b64enc" $data | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $dataEncoded) "true" }}
      {{- fail "[core.secret] data: base.map.b64enc returned invalid YAML" }}
    {{- end }}
  {{- end }}

  {{- /* immutable（boolean, 可选）: 按 YAML 标量语义归一化后交 base.bool 做布尔类型门禁，显式 false 也输出。 */ -}}
  {{- $immutable := include "base.scalar.bool" (include "base.get" (list . "immutable") | trim) }}

  {{- /* metadata（ObjectMeta, 必填）: 委托 definitions.objectMeta 渲染，name/fullname/generateName 与通用字段由该共享能力处理。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[core.secret] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if not $metadata }}
    {{- fail "[core.secret] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}


  {{- /* apiVersion（string）：固定使用 core/v1。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "v1"

  {{- /* kind（string）：固定资源类型为 Secret。 */ -}}
  {{- nindent 0 "" -}}kind: "Secret"

  {{- /* data（object, 可选）: 已完成 Base64 编码，按 map 输出。 */ -}}
  {{- if $dataEncoded }}
    {{- include "base.field" (list "data" $dataEncoded "base.map") }}
  {{- end }}

  {{- /* immutable（boolean, 可选）: 显式 false 也输出。 */ -}}
  {{- if $immutable }}
    {{- include "base.field" (list "immutable" $immutable "base.bool") }}
  {{- end }}

  {{- /* metadata（ObjectMeta, 必填）: 共享能力已校验，按固定位置输出。 */ -}}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* stringData（object, 可选）: 条目已校验；按明文输出。 */ -}}
  {{- if $stringData }}
    {{- include "base.field" (list "stringData" $stringData "base.map") }}
  {{- end }}

  {{- /* type（string, 可选）: 缺失时为 Opaque；始终输出官方拼写并按字符串引号渲染。 */ -}}
  {{- include "base.field" (list "type" $type "quote" $typeAllows) }}
{{- end }}

{{- /*
  解析 Secret data 或 stringData 的来源并校验条目。

  行为:
    - 优先读取 *FileRefs 并委托 base.fileRefs；输出非空字符串时使用，否则回退内联字段。
    - 来源恢复为 YAML map；无来源时返回空内容，空对象返回 "{}"。
    - 逐项校验键必须为 string 且匹配 K8S.DATA_KEY，值必须为 string。
    - 不输出父级字段，不执行 Base64 编码。

  边界:
    - 只处理 data 或 stringData 的单个字段来源；不决定最终字段是否输出。
    - 文件引用路径、文件内容、字段提取和合并失败由 base.fileRefs 中断。
    - 不引入配置级 key 语义。

  入参: map，恒含以下字段:
    - ctx      (map, 必填)    当前 Secret 上下文
    - field    (string, 必填) data 或 stringData
    - fileRefs (string, 必填) dataFileRefs 或 stringDataFileRefs

  返回值: 已校验对象 YAML 字符串；无来源时为空内容，空对象返回 "{}"。

  示例:
    {{- include "core.secret.entries" (dict "ctx" . "field" "data" "fileRefs" "dataFileRefs") }}
*/ -}}
{{- define "core.secret.entries" -}}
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
      {{- fail (printf "[core.secret.entries] %s: must be object type" $field) }}
    {{- end }}

    {{- $const := include "base.env" "" | fromYaml }}
    {{- range $key, $value := $entries }}
      {{- if not (kindIs "string" $key) }}
        {{- fail (printf "[core.secret.entries] %s: key must be string type, got '%s'" $field (kindOf $key)) }}
      {{- end }}
      {{- if not (mustRegexMatch $const.K8S.DATA_KEY $key) }}
        {{- fail (printf "[core.secret.entries] %s: '%s' is not a valid Secret key" $field $key) }}
      {{- end }}
      {{- if not (kindIs "string" $value) }}
        {{- fail (printf "[core.secret.entries] %s.%s: expected string type, got '%s'" $field $key (kindOf $value)) }}
      {{- end }}
    {{- end }}

    {{- toYamlPretty $entries }}
  {{- end }}
{{- end }}
