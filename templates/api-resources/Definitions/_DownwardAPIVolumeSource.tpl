{{- /*
  渲染 Kubernetes DownwardAPIVolumeSource 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - defaultMode (integer, 可选): 接受八进制 0000-0777 或十进制 0-511 的数值/字符串，归一化为十进制 int 输出；缺失或 null 时省略，显式空字符串与仅空白字符串中断。
    - items       (DownwardAPIVolumeFile array, 可选): 接受 map 数组、string 数组或两者混合；空白 string 跳过；每个非空元素原样委托 definitions.downwardAPIVolumeFile，由其解析字段 map 或 item 简写；空数组或全空白省略。

  边界:
    - 只读取 defaultMode 与 items，其他字段静默忽略；按 API 顺序输出已生效字段。
    - string item 的 field/resource 形态识别、`<path> [mode]` 与 `*Ref` 串拆分、内部字段校验和互斥判定全部由 definitions.downwardAPIVolumeFile 负责；本层只跳过空白项。
    - map 与 string 之外的元素类型中断；子模板输出为空时跳过该元素，非法 YAML 时中断。

  入参: map，形如 `{defaultMode: "0644", items: ["meta 0400 field metadata.name"]}`。

  返回值: 可嵌入 Volume.downwardAPI 位置的 YAML 字段片段。

  示例:
    {{- include "definitions.downwardAPIVolumeSource" (dict "defaultMode" "0644" "items" (list "meta field metadata.name")) }}
      // defaultMode: 420
      // items:
      //   - ...
*/ -}}
{{- define "definitions.downwardAPIVolumeSource" -}}
  {{- $_ := "" }}

  {{- /* defaultMode（integer, 可选）: 按 YAML 标量语义归一化后归一化为十进制 int，显式 0 有效；缺失或 null 时省略，显式空字符串与仅空白字符串中断。 */ -}}
  {{- $_defaultModeRaw := include "base.get" (list . "defaultMode" (dict "allowEmpty" false)) | trim }}
  {{- if $_defaultModeRaw }}
    {{- $defaultMode := (include "base.scalar" $_defaultModeRaw | fromYaml).value | trim }}
    {{- if $defaultMode }}
      {{- include "base.field" (list "defaultMode" (include "base.fileMode" $defaultMode) "base.int") }}
    {{- end }}
  {{- end }}

  {{- /* items（DownwardAPIVolumeFile array, 可选）: map 与 string 元素原样委托 definitions.downwardAPIVolumeFile；空白 string 跳过，空数组或全空白省略。 */ -}}
  {{- $_items := fromYamlArray (include "base.get" (list . "items")) }}
  {{- if eq (include "base.isFromYamlArrayError" $_items) "true" }}
    {{- fail "[definitions.downwardAPIVolumeSource] items: must be array type" }}
  {{- end }}
  {{- $items := list }}
  {{- range $_element := $_items }}
    {{- $itemContext := $_element }}
    {{- if kindIs "string" $_element }}
      {{- if not (trim $_element) }}
        {{- continue }}
      {{- end }}
    {{- else if not (kindIs "map" $_element) }}
      {{- fail (printf "[definitions.downwardAPIVolumeSource] items: each item must be object or string type, got '%s'" (kindOf $_element)) }}
    {{- end }}

    {{- /* 字符串 item 由 definitions.downwardAPIVolumeFile 解析 field/resource 形态；本层只跳过空白项。 */ -}}
    {{- $_parsed := fromYaml (include "definitions.downwardAPIVolumeFile" $itemContext) }}
    {{- if eq (include "base.isFromYamlError" $_parsed) "true" }}
      {{- fail "[definitions.downwardAPIVolumeSource] items: definitions.downwardAPIVolumeFile rendered invalid YAML" }}
    {{- end }}
    {{- if $_parsed }}
      {{- $items = mustAppend $items $_parsed }}
    {{- end }}
  {{- end }}
  {{- if $items }}
    {{- include "base.field" (list "items" $items "base.slice") }}
  {{- end }}
{{- end }}
