{{- /*
  渲染 GCP GKE CustomResponseHeaders 字段片段。

  行为:
    - headers (string array, 必填): 非空字符串数组，逐项去除首尾空白后按 `<header-name>:<header-value>` 校验并保持输入顺序输出。

  边界: 只输出当前层字段；headers 缺失、null、空字符串、非数组、空数组、含非字符串元素、首尾空白后为空或格式非法时中断；未定义键忽略。

  入参: CustomResponseHeaders 原生对象 map，包含 headers。

  返回值: CustomResponseHeaders 的 YAML 字段片段。

  示例:
    {{- include "gcp.gke.definitions.customResponseHeaders" (dict "headers" (list "Strict-Transport-Security: max-age=28800; includeSubDomains")) }}
*/ -}}
{{- define "gcp.gke.definitions.customResponseHeaders" -}}
  {{- /* headers (string array, 必填): 自定义响应标头列表。 */ -}}
  {{- $headers := list }}
  {{- $_headersRaw := include "base.get" (list . "headers" (dict "required" true)) }}
  {{- $_headersParsed := $_headersRaw | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_headersParsed) "true" }}
    {{- fail "[gcp.gke.definitions.customResponseHeaders] headers: must be non-empty string array" }}
  {{- end }}
  {{- range $_item := $_headersParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail "[gcp.gke.definitions.customResponseHeaders] headers: each item must be string" }}
    {{- end }}
    {{- $_header := trim $_item }}
    {{- if eq $_header "" }}
      {{- fail "[gcp.gke.definitions.customResponseHeaders] headers: item must not be empty" }}
    {{- end }}
    {{- $_parts := splitList ":" $_header }}
    {{- if lt (len $_parts) 2 }}
      {{- fail "[gcp.gke.definitions.customResponseHeaders] headers: item must match '<header-name>:<header-value>'" }}
    {{- end }}
    {{- if or (eq (trim (first $_parts)) "") (eq (trim (join ":" (mustRest $_parts))) "") }}
      {{- fail "[gcp.gke.definitions.customResponseHeaders] headers: header name and value must not be empty" }}
    {{- end }}
    {{- $headers = mustAppend $headers $_header }}
  {{- end }}
  {{- include "base.field" (list "headers" $headers "base.slice") }}
{{- end }}
