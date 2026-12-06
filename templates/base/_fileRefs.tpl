{{- /*
  从 Chart 内文件读取 FileRefs 并按目标类型与原生字段合并，是 *FileRefs 的唯一对外入口。

  行为:
    - 入参 dict 必须包含 owner、key、type；files 在 fileRefs 非空时必填；fileRefs 与 native 为可空 string。
    - fileRefs 非空时委托 base.fileRefs.read 读取；native 为调用方从 base.get 取得的原始 YAML 文本。
    - 读取结果与 native 交由 base.fileRefs.merge 按 type 完成空来源归一与合并。
    - string: 原生非空值优先，否则使用 FileRefs 非空值；两侧为空时返回空内容；非 string 中断。
    - slice: 原生条目在前，FileRefs 独有条目随后并去重；空结果返回空内容。
    - map: 递归合并，原生键优先；空结果返回空内容。
    - 类型不一致、读取失败、合并冲突或参数非法时中断；字段级失败使用 [owner] key 前缀并附带实际形态，参数错误使用 [base.fileRefs] 前缀。

  边界:
    - 只处理单个字段的读取与合并；不渲染字段，不判断必填语义；必填由调用方处理。
    - 不读取 .Values 或别名；来源文本由调用方通过 base.get 提供。
    - 读取、类型分派、递归校验与 map 合并分别由内部 base.fileRefs.read、base.fileRefs.merge、base.fileRefs.merge.map 与 base.fileRefs.merge.verify 承担；业务模板只调用本模板。

  入参: dict，包含:
    - files    (map, 可空)    Helm .Files 对象；fileRefs 非空时必填
    - fileRefs (string, 可空) <key>FileRefs 原始值
    - native   (string, 可空) 原生字段的 base.get 输出
    - type     (string, 必填) map、slice 或 string
    - owner    (string, 必填) 失败消息前缀
    - key      (string, 必填) 字段名

  返回值: string 类型返回归一化 string；map/slice 类型返回 YAML 文本；合并结果为空时为空内容；失败时中断。

  示例:
    {{- $image := include "base.fileRefs" (dict "files" .Files "fileRefs" (include "base.get" (list . "imageFileRefs")) "native" (include "base.get" (list . "image")) "type" "string" "owner" "definitions.container" "key" "image") }}
*/ -}}
{{- define "base.fileRefs" -}}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[base.fileRefs] parameter: must be dict type, got '%s'" (kindOf .)) }}
  {{- end }}

  {{- $files := get . "files" }}
  {{- $owner := get . "owner" }}
  {{- if not (and (kindIs "string" $owner) (ne $owner "")) }}
    {{- fail "[base.fileRefs] owner: must be non-empty string" }}
  {{- end }}
  {{- $key := get . "key" }}
  {{- if not (and (kindIs "string" $key) (ne $key "")) }}
    {{- fail "[base.fileRefs] key: must be non-empty string" }}
  {{- end }}
  {{- $type := get . "type" }}
  {{- if not (and (kindIs "string" $type) (has $type (list "map" "slice" "string"))) }}
    {{- fail (printf "[base.fileRefs] type: must be one of map, slice, string, got '%v'" $type) }}
  {{- end }}
  {{- $fileRefsRaw := get . "fileRefs" }}
  {{- if kindIs "invalid" $fileRefsRaw }}
    {{- $fileRefsRaw = "" }}
  {{- end }}
  {{- if not (kindIs "string" $fileRefsRaw) }}
    {{- fail (printf "[base.fileRefs] fileRefs: must be string type, got '%s'" (kindOf $fileRefsRaw)) }}
  {{- end }}
  {{- $nativeRaw := get . "native" }}
  {{- if kindIs "invalid" $nativeRaw }}
    {{- $nativeRaw = "" }}
  {{- end }}
  {{- if not (kindIs "string" $nativeRaw) }}
    {{- fail (printf "[base.fileRefs] native: must be string type, got '%s'" (kindOf $nativeRaw)) }}
  {{- end }}

  {{- $fileRefsText := "" }}
  {{- if trim $fileRefsRaw }}
    {{- if not (kindIs "map" $files) }}
      {{- fail (printf "[base.fileRefs] files: must be map type when fileRefs is provided, got '%s'" (kindOf $files)) }}
    {{- end }}
    {{- $fileRefsText = include "base.fileRefs.read" (list $files $fileRefsRaw) }}
  {{- end }}

  {{- include "base.fileRefs.merge" (dict "fileRefsText" $fileRefsText "nativeRaw" $nativeRaw "type" $type "owner" $owner "key" $key) }}
{{- end }}


{{- /*
  从 Chart 内文件按字段路径读取内容并按顺序合并。仅供 base.fileRefs 内部调用。

  行为:
    - fileRefs 入参可为 array 或 map；array 逐元素独立处理，map 视为单元素数组，两者结果等价。
    - filePath 必填，经 base.path 的 rel 模式归一化后读取 Files；绝对路径、空路径与 Chart 根目录逃逸路径中断。
    - filePath 指向的文件必须存在且非空，内容必须可解析为 YAML map。
    - fieldPaths 为点分路径数组，按数组顺序逐个取值；为空时以 filePath 的文件名去掉最后一个扩展名作为唯一路径，文件名不含扩展名时使用完整文件名。
    - 每条路径必须命中且结果可恢复为 YAML 值；未命中或无法恢复时中断。
    - 字段值为 `null` 或 `~` 时中断，不按合法空对象处理。
    - 各项结果按读取顺序累加：两侧均为 map 时递归合并，slice、string 与其他基本类型整体覆盖。

  边界:
    - 只读取 Chart 内文件，不处理远程或绝对路径，不校验字段的业务语义。
    - 路径取值委托 base.map.dig，map 合并委托 mustMergeOverwrite；本模板只负责判定命中与结果恢复，不限定返回类型。
    - 不输出父级键，也不决定调用方如何使用合并结果；无有效项时输出空内容。
    - 失败消息使用公开入口前缀 [base.fileRefs]，不暴露私有模板名。

  入参: list [Files 对象, fileRefs 原始 YAML 字符串]；Files 必须非空。

  返回值: 合并后内容的 YAML 字符串；类型与读取结果一致，可为 map、slice、string 或其他 YAML 值；无有效项时为空内容。

  示例:
    {{- include "base.fileRefs.read" (list .Files "filePath: _configs/resources.yaml") }}
*/ -}}
{{- define "base.fileRefs.read" -}}
  {{- /* Step 1: 参数校验 */ -}}
  {{- if not (kindIs "slice" .) }}
    {{- fail "[base.fileRefs] parameter: must be slice type" }}
  {{- end }}
  {{- if ne (len .) 2 }}
    {{- fail (printf "[base.fileRefs] parameter: must contain 2 elements (Files, raw), got '%d'" (len .)) }}
  {{- end }}

  {{- /* Step 2: 解析参数 */ -}}
  {{- $files := index . 0 }}
  {{- if not $files }}
    {{- fail "[base.fileRefs] parameter 0 (Files): must not be empty" }}
  {{- end }}
  {{- $_raw := index . 1 }}
  {{- if not (kindIs "string" $_raw) }}
    {{- fail (printf "[base.fileRefs] parameter 1 (raw): must be string type, got '%s'" (kindOf $_raw)) }}
  {{- end }}

  {{- /* Step 3: 形态归一: 先按 array 恢复，失败时按 map 恢复为单元素数组；其他形态中断。 */ -}}
  {{- $__items := $_raw | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $__items) "true" }}
    {{- $__items = $_raw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $__items) "true" }}
      {{- fail "[base.fileRefs] parameter 1 (raw): must be array or map type" }}
    {{- end }}
    {{- $__items = list $__items }}
  {{- end }}

  {{- /* Step 4: 逐项读取文件并按顺序合并 */ -}}
  {{- $result := "" }}
  {{- $hasResult := false }}
  {{- range $index, $_item := $__items }}
    {{- if not (kindIs "map" $_item) }}
      {{- fail (printf "[base.fileRefs] items[%d]: must be map type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}

    {{- /* filePath（string, 必填）: 解码后判空；绝对路径由 base.path 的 rel 模式中断，根目录逃逸在此补充拒绝。 */ -}}
    {{- $filePath := include "base.string.normalize" (include "base.get" (list $_item "filePath" (dict "required" true))) | trim }}
    {{- if not $filePath }}
      {{- fail (printf "[base.fileRefs] items[%d].filePath: required field must not be blank" $index) }}
    {{- end }}
    {{- $_path := include "base.path" (list $filePath "rel") }}
    {{- if or (eq $_path "..") (hasPrefix "../" $_path) }}
      {{- fail (printf "[base.fileRefs] items[%d].filePath: must not escape the chart root, got '%s'" $index $filePath) }}
    {{- end }}

    {{- /* fieldPaths（string array, 可选）: 为空时以文件名去掉最后一个扩展名作为唯一路径。 */ -}}
    {{- $_fieldPathsRaw := include "base.get" (list $_item "fieldPaths") | trim }}
    {{- $fieldPaths := list }}
    {{- if $_fieldPathsRaw }}
      {{- $fieldPaths = $_fieldPathsRaw | fromYamlArray }}
      {{- if eq (include "base.isFromYamlArrayError" $fieldPaths) "true" }}
        {{- fail (printf "[base.fileRefs] items[%d].fieldPaths: must be array type" $index) }}
      {{- end }}
    {{- end }}
    {{- if not $fieldPaths }}
      {{- $_fileName := base $_path }}
      {{- $_nameParts := splitList "." $_fileName }}
      {{- if gt (len $_nameParts) 1 }}
        {{- $fieldPaths = list (mustInitial $_nameParts | join ".") }}
      {{- else }}
        {{- $fieldPaths = list $_fileName }}
      {{- end }}
    {{- end }}

    {{- /* 文件内容: 文件缺失、为空或无法解析为 YAML map 时中断。 */ -}}
    {{- $_content := $files.Get $_path }}
    {{- if not (trim $_content) }}
      {{- fail (printf "[base.fileRefs] items[%d].filePath: file must exist and not be empty, got '%s'" $index $_path) }}
    {{- end }}
    {{- $_document := $_content | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_document) "true" }}
      {{- fail (printf "[base.fileRefs] items[%d].filePath: file must be valid YAML mapping, got '%s'" $index $_path) }}
    {{- end }}

    {{- /* 逐路径取值: 委托 base.map.dig 按 `.` 取值，未命中输出空内容。 */ -}}
    {{- range $_fieldPath := $fieldPaths }}
      {{- if not (kindIs "string" $_fieldPath) }}
        {{- fail (printf "[base.fileRefs] items[%d].fieldPaths: each item must be string type, got '%s'" $index (kindOf $_fieldPath)) }}
      {{- end }}

      {{- $_digRaw := include "base.map.dig" (list $_document $_fieldPath "") | trim }}
      {{- if not $_digRaw }}
        {{- fail (printf "[base.fileRefs] items[%d].fieldPaths: '%s' not found in '%s'" $index $_fieldPath $_path) }}
      {{- end }}

      {{- /* 字段值: null 或 ~ 会恢复为空 map，与合法空对象无法区分，必须在恢复前中断。 */ -}}
      {{- if or (eq $_digRaw "null") (eq $_digRaw "~") }}
        {{- fail (printf "[base.fileRefs] items[%d].fieldPaths: '%s' must not be null" $index $_fieldPath) }}
      {{- end }}

      {{- /* 结果恢复: 依次按 sequence、mapping、scalar 恢复；均失败时中断。 */ -}}
      {{- $_node := $_digRaw | fromYamlArray }}
      {{- if eq (include "base.isFromYamlArrayError" $_node) "true" }}
        {{- $_node = $_digRaw | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $_node) "true" }}
          {{- $_scalar := fromYaml (printf "v: %s" $_digRaw) }}
          {{- if eq (include "base.isFromYamlError" $_scalar) "true" }}
            {{- fail (printf "[base.fileRefs] items[%d].fieldPaths: '%s' is not a valid YAML value" $index $_fieldPath) }}
          {{- end }}
          {{- $_node = get $_scalar "v" }}
        {{- end }}
      {{- end }}

      {{- /* 累加: 首个有效结果直接采用；两侧均为 map 时递归合并，其他类型整体覆盖；后出现者优先。 */ -}}
      {{- if not $hasResult }}
        {{- $result = $_node }}
        {{- $hasResult = true }}
      {{- else if and (kindIs "map" $result) (kindIs "map" $_node) }}
        {{- $_ := mustMergeOverwrite $result $_node }}
      {{- else }}
        {{- $result = $_node }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* Step 5: 按实际类型输出结果为 YAML；无有效项时输出空内容 */ -}}
  {{- if $hasResult }}
    {{- toYamlPretty $result }}
  {{- end }}
{{- end }}


{{- /*
  按目标类型合并已读取的 FileRefs 文本与原生字段文本。仅供 base.fileRefs 内部调用。

  行为:
    - 入参 dict 包含 fileRefsText、nativeRaw、type、owner、key；文本由 base.fileRefs 准备并已通过参数校验。
    - 缺失或 trim 后为空的来源按 type 归一为 map {}、array [] 或空 string。
    - string: 两侧先按 YAML 结构拦截 map 与 slice，再委托 base.string.normalize 解码；native 非空优先，否则使用 FileRefs 非空值；两侧为空时返回空内容；非 string 中断。
    - slice: 两侧恢复为 array 后执行 concat native fileRefs | mustUniq；空结果返回空内容。
    - map: 委托 base.fileRefs.merge.map；空结果返回空内容。
    - 类型不一致、恢复失败时中断；字段级失败使用 [owner] key 前缀并附带实际形态，被委托模板失败保留其自身前缀。

  边界:
    - 只处理单个字段的类型分派与合并；不读取文件、不渲染字段、不重复入口参数校验。
    - string 的结构拦截只识别 map 与 slice；其他非 string 标量由 base.string.normalize 报告。
    - map 的递归校验与覆盖规则由 base.fileRefs.merge.map 负责。

  入参: dict，包含:
    - fileRefsText (string, 可空) base.fileRefs.read 的结果
    - nativeRaw    (string, 可空) 原生字段的 base.get 输出
    - type         (string, 必填) map、slice 或 string
    - owner        (string, 必填) 失败消息前缀
    - key          (string, 必填) 字段名

  返回值: string 类型返回归一化 string；map/slice 类型返回 YAML 文本；合并结果为空时为空内容；失败时中断。

  示例:
    {{- include "base.fileRefs.merge" (dict "fileRefsText" $fileRefsText "nativeRaw" $nativeRaw "type" "map" "owner" "core.configMap.entries" "key" "data") }}
*/ -}}
{{- define "base.fileRefs.merge" -}}
  {{- $fileRefsText := .fileRefsText }}
  {{- $nativeRaw := .nativeRaw }}
  {{- $type := .type }}
  {{- $owner := .owner }}
  {{- $key := .key }}

  {{- if eq $type "string" }}
    {{- /* 两侧必须是标量 string：map 与 slice 的 YAML 文本先于解码拦截，避免结构内容进入字段值。 */ -}}
    {{- $values := dict }}
    {{- range $_side := list (dict "key" "fileRefs" "label" "fileRefs result" "text" $fileRefsText) (dict "key" "native" "label" "native field" "text" $nativeRaw) }}
      {{- if trim $_side.text }}
        {{- if ne (include "base.isFromYamlError" (fromYaml $_side.text)) "true" }}
          {{- fail (printf "[%s] %s: %s must be string type, got object" $owner $key $_side.label) }}
        {{- end }}
        {{- if ne (include "base.isFromYamlArrayError" (fromYamlArray $_side.text)) "true" }}
          {{- fail (printf "[%s] %s: %s must be string type, got array" $owner $key $_side.label) }}
        {{- end }}
        {{- $_ := set $values $_side.key (include "base.string.normalize" $_side.text | trim) }}
      {{- end }}
    {{- end }}
    {{- if get $values "native" }}
      {{- get $values "native" }}
    {{- else }}
      {{- get $values "fileRefs" }}
    {{- end }}
  {{- else if eq $type "slice" }}
    {{- $fileRefsValue := list }}
    {{- if $fileRefsText }}
      {{- $fileRefsValue = $fileRefsText | fromYamlArray }}
      {{- if eq (include "base.isFromYamlArrayError" $fileRefsValue) "true" }}
        {{- $_shape := ternary "scalar" "object" (eq (include "base.isFromYamlError" (fromYaml $fileRefsText)) "true") }}
        {{- fail (printf "[%s] %s: fileRefs result must be array type, got %s" $owner $key $_shape) }}
      {{- end }}
    {{- end }}
    {{- $nativeValue := list }}
    {{- if trim $nativeRaw }}
      {{- $nativeValue = $nativeRaw | fromYamlArray }}
      {{- if eq (include "base.isFromYamlArrayError" $nativeValue) "true" }}
        {{- $_shape := ternary "scalar" "object" (eq (include "base.isFromYamlError" (fromYaml $nativeRaw)) "true") }}
        {{- fail (printf "[%s] %s: native field must be array type, got %s" $owner $key $_shape) }}
      {{- end }}
    {{- end }}
    {{- $merged := concat $nativeValue $fileRefsValue | mustUniq }}
    {{- if $merged }}
      {{- toYamlPretty $merged }}
    {{- end }}
  {{- else }}
    {{- $fileRefsValue := dict }}
    {{- if $fileRefsText }}
      {{- $fileRefsValue = $fileRefsText | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $fileRefsValue) "true" }}
        {{- $_shape := ternary "scalar" "array" (eq (include "base.isFromYamlArrayError" (fromYamlArray $fileRefsText)) "true") }}
        {{- fail (printf "[%s] %s: fileRefs result must be object type, got %s" $owner $key $_shape) }}
      {{- end }}
    {{- end }}
    {{- $nativeValue := dict }}
    {{- if trim $nativeRaw }}
      {{- $nativeValue = $nativeRaw | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $nativeValue) "true" }}
        {{- $_shape := ternary "scalar" "array" (eq (include "base.isFromYamlArrayError" (fromYamlArray $nativeRaw)) "true") }}
        {{- fail (printf "[%s] %s: native field must be object type, got %s" $owner $key $_shape) }}
      {{- end }}
    {{- end }}
    {{- $merged := include "base.fileRefs.merge.map" (dict "native" $nativeValue "fileRefs" $fileRefsValue "owner" $owner "key" $key) }}
    {{- if $merged }}
      {{- $merged }}
    {{- end }}
  {{- end }}
{{- end }}


{{- /*
  合并两个 map，原生键优先。

  行为:
    - 先委托 base.fileRefs.merge.verify 递归校验两侧 map。
    - 使用 mustMergeOverwrite 把 native 合并到 fileRefs 的 mustDeepCopy 上；同名键由 native 覆盖，嵌套 map 递归合并，array 与标量整体覆盖。
    - 合并结果为空时返回空内容。

  边界:
    - 只处理已恢复的 map；不负责 YAML 恢复、空来源归一或字段渲染。
    - null、对象与非对象冲突、非对象类型不一致由 base.fileRefs.merge.verify 中断。

  入参: dict，包含 native (map)、fileRefs (map)、owner (string)、key (string)。

  返回值: 合并后的 map YAML 文本；空 map 返回空内容；校验失败时中断。

  示例:
    {{- $merged := include "base.fileRefs.merge.map" (dict "native" $native "fileRefs" $fileRefs "owner" "core.configMap.entries" "key" "data") }}
*/ -}}
{{- define "base.fileRefs.merge.map" -}}
  {{- $native := .native }}
  {{- $fileRefs := .fileRefs }}
  {{- $owner := .owner }}
  {{- $key := .key }}

  {{- $_ := include "base.fileRefs.merge.verify" (dict "native" $native "fileRefs" $fileRefs "owner" $owner "key" $key "path" $key) -}}
  {{- $merged := mustMergeOverwrite (mustDeepCopy $fileRefs) $native }}
  {{- if $merged }}
    {{- toYamlPretty $merged }}
  {{- end }}
{{- end }}


{{- /*
  递归校验两个 map 是否可按 FileRefs 规则合并。

  行为:
    - 逐层遍历两侧 map；同名键两侧均为 map 时递归。
    - 同名键一侧为 map、另一侧为 null、空字符串或其他非 map 时中断。
    - 任一层级出现 null 时中断，包括只在一侧出现的键。
    - 同名键两侧均为非 map 且 kindOf 不同时中断；两侧同类型时允许原生覆盖。
    - 只在一侧出现的 map 继续递归校验其内部 null。

  边界:
    - 只校验，不产生合并结果，不修改输入 map。
    - 失败消息使用 [owner] key.path 前缀。

  入参: dict，包含 native (map)、fileRefs (map)、owner (string)、key (string)、path (string)。

  返回值: 无有效输出；校验失败时中断。

  示例:
    {{- $_ := include "base.fileRefs.merge.verify" (dict "native" $native "fileRefs" $fileRefs "owner" "core.configMap.entries" "key" "data" "path" "data") -}}
*/ -}}
{{- define "base.fileRefs.merge.verify" -}}
  {{- $native := .native }}
  {{- $fileRefs := .fileRefs }}
  {{- $owner := .owner }}
  {{- $key := .key }}
  {{- $path := .path }}

  {{- range $k, $nv := $native }}
    {{- $pathKey := printf "%s.%s" $path $k }}
    {{- if hasKey $fileRefs $k }}
      {{- $fv := get $fileRefs $k }}
      {{- if and (kindIs "map" $nv) (kindIs "map" $fv) }}
        {{- $_ := include "base.fileRefs.merge.verify" (dict "native" $nv "fileRefs" $fv "owner" $owner "key" $key "path" $pathKey) -}}
      {{- else if or (kindIs "map" $nv) (kindIs "map" $fv) }}
        {{- fail (printf "[%s] %s: '%s' cannot merge %s with %s" $owner $key $pathKey (kindOf $nv) (kindOf $fv)) }}
      {{- else if or (kindIs "invalid" $nv) (kindIs "invalid" $fv) }}
        {{- fail (printf "[%s] %s: '%s' must not be null" $owner $key $pathKey) }}
      {{- else if ne (kindOf $nv) (kindOf $fv) }}
        {{- fail (printf "[%s] %s: '%s' type mismatch (%s vs %s)" $owner $key $pathKey (kindOf $nv) (kindOf $fv)) }}
      {{- end }}
    {{- else if kindIs "invalid" $nv }}
      {{- fail (printf "[%s] %s: '%s' must not be null" $owner $key $pathKey) }}
    {{- else if kindIs "map" $nv }}
      {{- $_ := include "base.fileRefs.merge.verify" (dict "native" $nv "fileRefs" (dict) "owner" $owner "key" $key "path" $pathKey) -}}
    {{- end }}
  {{- end }}

  {{- range $k, $fv := $fileRefs }}
    {{- if not (hasKey $native $k) }}
      {{- $pathKey := printf "%s.%s" $path $k }}
      {{- if kindIs "invalid" $fv }}
        {{- fail (printf "[%s] %s: '%s' must not be null" $owner $key $pathKey) }}
      {{- else if kindIs "map" $fv }}
        {{- $_ := include "base.fileRefs.merge.verify" (dict "native" (dict) "fileRefs" $fv "owner" $owner "key" $key "path" $pathKey) -}}
      {{- end }}
    {{- end }}
  {{- end }}
{{- end }}
