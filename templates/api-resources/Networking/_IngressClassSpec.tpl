{{- /*
  渲染 Kubernetes IngressClassSpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - controller (string, 必填): 缺失、为空或仅由空白组成时中断；非空时以带引号标量输出，不校验格式与长度。
    - parameters (IngressClassParametersReference, 可选): 缺失或为 null 时不输出；对象形态直接委托 definitions.ingressClassParametersReference；字符串形态按空白或逗号分隔的位置简写归一化为对象后委托；空值、空对象、其他类型与段数非法时中断。

  边界:
    - 只输出 controller 与 parameters，不包含 spec 父键与 status。
    - 抽象字符串依次捕获 name、kind、apiGroup、scope、namespace；第 3 段大小写不敏感为 cluster 或 namespace 时视为 scope，第 4 段为 namespace 且不允许第 5 段；否则第 3 段为 apiGroup，第 4 段为 scope，第 5 段为 namespace。
    - 未出现的字段不写入归一化对象；字段校验、scope 规范化与 namespace 互斥由 definitions.ingressClassParametersReference 收口。
    - 除 controller、parameters 及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - controller (string, 必填) 控制器名称
    - parameters (IngressClassParametersReference|string, 可选) 控制器参数引用，对象或 `<name> <kind> [apiGroup] [scope] [namespace]` 简写

  返回值: 可嵌入 IngressClass 的 spec 下的 IngressClassSpec YAML 字段片段；非法入参中断渲染。

  示例:
    {{- include "networking.ingressClassSpec" (dict "controller" "example.com/ingress-controller") }}
    {{- include "networking.ingressClassSpec" (dict "controller" "example.com/ingress-controller" "parameters" "myparams MyKind example.com Namespace default") }}
*/ -}}
{{- define "networking.ingressClassSpec" -}}
  {{- /* controller（string, 必填）: 缺失或为空时中断；非空时以带引号标量输出。 */ -}}
  {{- $controller := include "base.string.normalize" (include "base.get" (list . "controller" (dict "allowEmpty" false "required" true))) | trim }}
  {{- if not $controller }}
    {{- fail "[networking.ingressClassSpec] controller: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "controller" $controller "quote") }}

  {{- /* parameters（IngressClassParametersReference, 可选）: 对象直接委托；字符串按位置简写归一化后委托；空值、空对象与非对象非字符串中断。 */ -}}
  {{- $parametersRaw := include "base.get" (list . "parameters" (dict "allowEmpty" false)) | trim }}
  {{- if $parametersRaw }}
    {{- $parameters := dict }}
    {{- $_parametersParsed := $parametersRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_parametersParsed) "true" }}
      {{- $value := include "base.string.normalize" $parametersRaw | trim }}
      {{- $const := include "base.env" "" | fromYaml }}
      {{- $segments := mustWithout (mustRegexSplit $const.SPLIT.SPACE_COMMA $value -1) "" }}
      {{- if or (lt (len $segments) 2) (gt (len $segments) 5) }}
        {{- fail (printf "[networking.ingressClassSpec] parameters: expected 2 to 5 segments, got '%d'" (len $segments)) }}
      {{- end }}
      {{- $_ := set $parameters "name" (index $segments 0) }}
      {{- $_ := set $parameters "kind" (index $segments 1) }}
      {{- if gt (len $segments) 2 }}
        {{- $third := index $segments 2 }}
        {{- if has (lower $third) (list "cluster" "namespace") }}
          {{- if gt (len $segments) 4 }}
            {{- fail "[networking.ingressClassSpec] parameters: namespace must be the last segment when the third segment is a scope" }}
          {{- end }}
          {{- $_ := set $parameters "scope" $third }}
          {{- if gt (len $segments) 3 }}
            {{- $_ := set $parameters "namespace" (index $segments 3) }}
          {{- end }}
        {{- else }}
          {{- $_ := set $parameters "apiGroup" $third }}
          {{- if gt (len $segments) 3 }}
            {{- $_ := set $parameters "scope" (index $segments 3) }}
          {{- end }}
          {{- if gt (len $segments) 4 }}
            {{- $_ := set $parameters "namespace" (index $segments 4) }}
          {{- end }}
        {{- end }}
      {{- end }}

    {{- else if not $_parametersParsed }}
      {{- fail "[networking.ingressClassSpec] parameters: must not be empty" }}

    {{- else }}
      {{- $parameters = $_parametersParsed }}
    {{- end }}

    {{- $parametersRendered := include "definitions.ingressClassParametersReference" $parameters | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $parametersRendered) "true" }}
      {{- fail "[networking.ingressClassSpec] parameters: definitions.ingressClassParametersReference returned invalid YAML" }}
    {{- end }}
    {{- if not $parametersRendered }}
      {{- fail "[networking.ingressClassSpec] parameters: definitions.ingressClassParametersReference returned empty output" }}
    {{- end }}
    {{- include "base.field" (list "parameters" $parametersRendered "base.map") }}
  {{- end }}
{{- end }}
