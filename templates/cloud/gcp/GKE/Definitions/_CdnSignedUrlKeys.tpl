{{- /*
  渲染 GCP GKE SignedUrlKeys 字段片段。

  行为 (按字段顺序):
    - keyName (string, 可选): 签名网址密钥名称，非空时去除首尾空白输出。
    - keyValue (string, 可选): 签名网址密钥值，非空时去除首尾空白输出。
    - secretName (string, 可选): 保存签名网址密钥的 Secret 名称，非空时去除首尾空白输出。

  边界: 只输出当前层字段；字段类型非法时中断；缺失、null、空字符串或仅空白省略；未定义键忽略。

  入参: SignedUrlKeys 原生对象 map，可包含 keyName、keyValue 与 secretName。

  返回值: SignedUrlKeys 的 YAML 字段片段。

  示例:
    {{- include "gcp.gke.definitions.cdnSignedUrlKeys" (dict "keyName" "my-key" "secretName" "my-secret") }}
*/ -}}
{{- define "gcp.gke.definitions.cdnSignedUrlKeys" -}}
  {{- /* keyName (string, 可选): 签名网址密钥名称。 */ -}}
  {{- $keyName := include "base.string.normalize" (include "base.get" (list . "keyName")) | trim }}
  {{- if $keyName }}
    {{- include "base.field" (list "keyName" $keyName "base.rawString") }}
  {{- end }}

  {{- /* keyValue (string, 可选): 签名网址密钥值。 */ -}}
  {{- $keyValue := include "base.string.normalize" (include "base.get" (list . "keyValue")) | trim }}
  {{- if $keyValue }}
    {{- include "base.field" (list "keyValue" $keyValue "base.rawString") }}
  {{- end }}

  {{- /* secretName (string, 可选): 保存签名网址密钥的 Secret 名称。 */ -}}
  {{- $secretName := include "base.string.normalize" (include "base.get" (list . "secretName")) | trim }}
  {{- if $secretName }}
    {{- include "base.field" (list "secretName" $secretName "base.rawString") }}
  {{- end }}
{{- end }}
