{{- /*
  渲染 allow / deny 访问控制指令。

  行为: allow、deny 可选数组；元素为 all 或合法 IP/CIDR；按 allow 后 deny 顺序输出。
  边界: 只输出 allow/deny 指令；非法地址中断。
  入参: map，包含可选 allow、deny 数组。
  返回值: 若干行 nginx 指令或空输出。
  示例: {{- include "nginx-config.definitions.allowDeny" (dict "allow" (list "10.0.0.0/8") "deny" (list "all")) }}
*/ -}}
{{- define "nginx-config.definitions.allowDeny" -}}
  {{- $rootCtx := . }}
  {{- if not (kindIs "map" .) }}
    {{- fail (printf "[nginx-config.definitions.allowDeny] context: expected map type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $lines := list }}
  {{- range $directive := list "allow" "deny" }}
    {{- $items := include "base.get" (list $rootCtx $directive) | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $items) "true" }}
      {{- fail (printf "[nginx-config.definitions.allowDeny] %s: must be array type" $directive) }}
    {{- end }}
    {{- range $item := $items }}
      {{- if not (kindIs "string" $item) }}
        {{- fail (printf "[nginx-config.definitions.allowDeny] %s: items must be string type" $directive) }}
      {{- end }}
      {{- $v := trim $item }}
      {{- if ne $v "all" }}
        {{- if contains "/" $v }}
          {{- $v = include "base.net.cidr" $v }}
        {{- else if not (or (mustRegexMatch $const.NET.IPV4 $v) (mustRegexMatch $const.NET.IPV6 $v)) }}
          {{- fail (printf "[nginx-config.definitions.allowDeny] %s: invalid IP or CIDR '%s'" $directive $v) }}
        {{- end }}
      {{- end }}
      {{- $lines = append $lines (printf "%s %s;" $directive $v) }}
    {{- end }}
  {{- end }}
  {{- join "\n" $lines }}
{{- end }}
