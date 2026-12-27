{{- /*
  渲染 MiddlewareSpec 字段片段。

  行为 (按 CRD schema 字段顺序):
    - addPrefix (AddPrefix, 可选): addPrefix 中间件配置；在转发请求前更新请求路径。
    - basicAuth (BasicAuth, 可选): basicAuth 中间件配置；把服务访问限制为已知用户。
    - buffering (Buffering, 可选): buffering 中间件配置；对可转发到后端的请求进行重试或大小限制。
    - chain (Chain, 可选): chain 中间件配置；用于定义可复用的中间件组合。
    - circuitBreaker (CircuitBreaker, 可选): 熔断器配置。
    - compress (Compress, 可选): compress 中间件配置；使用 gzip、brotli 或 zstd 压缩后发送响应。
    - contentType (ContentType, 可选): contentType 中间件配置；在默认行为可变更前的兼容性开关。
    - digestAuth (DigestAuth, 可选): digestAuth 中间件配置；把服务访问限制为已知用户。
    - encodedCharacters (encodedCharacters, 可选): 请求路径中允许编码字符的配置。
    - errors (ErrorPage, 可选): errorPage 中间件配置；按 HTTP 状态码区间返回自定义错误页。
    - forwardAuth (ForwardAuth, 可选): forwardAuth 中间件配置；把请求认证委托给某个 Service。
    - grpcWeb (GrpcWeb, 可选): grpcWeb 中间件配置；把 gRPC Web 请求转换为 HTTP/2 gRPC 请求。
    - headers (Headers, 可选): 发送到健康检查端点的自定义请求头。
    - inFlightReq (InFlightReq, 可选): inFlightReq 中间件配置；限制并发处理请求数。
    - ipAllowList (IPAllowList, 可选): ipAllowList 中间件配置；按客户端 IP 限制允许的请求。
    - ipWhiteList (ipWhiteList, 可选): 已弃用：请改用 ipAllowList。
    - passTLSClientCert (PassTLSClientCert, 可选): passTLSClientCert 中间件配置；把客户端 TLS 证书中选定的数据加入请求头。
    - plugin (object, 可选): 中间件插件配置。
    - rateLimit (RateLimit, 可选): 限流配置；确保服务收到的请求量公平，并可自行定义公平标准。
    - redirectRegex (RedirectRegex, 可选): redirectRegex 中间件配置；基于正则匹配与替换进行重定向。
    - redirectScheme (RedirectScheme, 可选): redirectScheme 中间件配置；把请求从一种协议/端口重定向到另一种。
    - replacePath (ReplacePath, 可选): replacePath 中间件配置；替换请求 URL 路径，并把原路径保存到 X-Replaced-Path 头。
    - replacePathRegex (ReplacePathRegex, 可选): replacePathRegex 中间件配置；用正则匹配与替换修改 URL 路径。
    - retry (Retry, 可选): retry 中间件配置；在服务器未响应时按给定次数重新发起请求，服务器一旦响应即停止重试（与响应状态无关）。
    - stripPrefix (StripPrefix, 可选): stripPrefix 中间件配置；从 URL 路径中移除指定前缀。
    - stripPrefixRegex (StripPrefixRegex, 可选): stripPrefixRegex 中间件配置；从 URL 路径中移除匹配的前缀。
    - tap (Tap, 可选): tap 中间件配置；把经过的请求与响应副本发送到 Kubernetes Service。

  边界:
    - 只输出 Middleware 的 Spec 字段片段，不输出 apiVersion、kind、metadata 与 status；未知字段忽略。
    - 互斥分支必须恰好设置一个：addPrefix、basicAuth、buffering、chain、circuitBreaker、compress、contentType、digestAuth、encodedCharacters、errors、forwardAuth、grpcWeb、headers、inFlightReq、ipAllowList、ipWhiteList、passTLSClientCert、plugin、rateLimit、redirectRegex、redirectScheme、replacePath、replacePathRegex、retry、stripPrefix、stripPrefixRegex、tap。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.http.middlewareSpec] 前缀；委托 base.* 或 traefik.definitions.* 时保留其自身前缀。

  入参: MiddlewareSpec 的字段上下文 map（不包含 spec 外层键）。

  返回值: MiddlewareSpec 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.http.middlewareSpec" (dict "addPrefix" (dict "prefix" "/api")) }}
*/ -}}
{{- define "traefik.http.middlewareSpec" -}}
  {{- $present := 0 }}
  {{- $_addPrefixRaw := include "base.get" (list . "addPrefix") | trim }}
  {{- if $_addPrefixRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_basicAuthRaw := include "base.get" (list . "basicAuth") | trim }}
  {{- if $_basicAuthRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_bufferingRaw := include "base.get" (list . "buffering") | trim }}
  {{- if $_bufferingRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_chainRaw := include "base.get" (list . "chain") | trim }}
  {{- if $_chainRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_circuitBreakerRaw := include "base.get" (list . "circuitBreaker") | trim }}
  {{- if $_circuitBreakerRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_compressRaw := include "base.get" (list . "compress") | trim }}
  {{- if $_compressRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_contentTypeRaw := include "base.get" (list . "contentType") | trim }}
  {{- if $_contentTypeRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_digestAuthRaw := include "base.get" (list . "digestAuth") | trim }}
  {{- if $_digestAuthRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_encodedCharactersRaw := include "base.get" (list . "encodedCharacters") | trim }}
  {{- if $_encodedCharactersRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_errorsRaw := include "base.get" (list . "errors") | trim }}
  {{- if $_errorsRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_forwardAuthRaw := include "base.get" (list . "forwardAuth") | trim }}
  {{- if $_forwardAuthRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_grpcWebRaw := include "base.get" (list . "grpcWeb") | trim }}
  {{- if $_grpcWebRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_headersRaw := include "base.get" (list . "headers") | trim }}
  {{- if $_headersRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_inFlightReqRaw := include "base.get" (list . "inFlightReq") | trim }}
  {{- if $_inFlightReqRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_ipAllowListRaw := include "base.get" (list . "ipAllowList") | trim }}
  {{- if $_ipAllowListRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_ipWhiteListRaw := include "base.get" (list . "ipWhiteList") | trim }}
  {{- if $_ipWhiteListRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_passTLSClientCertRaw := include "base.get" (list . "passTLSClientCert") | trim }}
  {{- if $_passTLSClientCertRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_pluginRaw := include "base.get" (list . "plugin") | trim }}
  {{- if $_pluginRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_rateLimitRaw := include "base.get" (list . "rateLimit") | trim }}
  {{- if $_rateLimitRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_redirectRegexRaw := include "base.get" (list . "redirectRegex") | trim }}
  {{- if $_redirectRegexRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_redirectSchemeRaw := include "base.get" (list . "redirectScheme") | trim }}
  {{- if $_redirectSchemeRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_replacePathRaw := include "base.get" (list . "replacePath") | trim }}
  {{- if $_replacePathRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_replacePathRegexRaw := include "base.get" (list . "replacePathRegex") | trim }}
  {{- if $_replacePathRegexRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_retryRaw := include "base.get" (list . "retry") | trim }}
  {{- if $_retryRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_stripPrefixRaw := include "base.get" (list . "stripPrefix") | trim }}
  {{- if $_stripPrefixRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_stripPrefixRegexRaw := include "base.get" (list . "stripPrefixRegex") | trim }}
  {{- if $_stripPrefixRegexRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_tapRaw := include "base.get" (list . "tap") | trim }}
  {{- if $_tapRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- if ne (int $present) 1 }}
    {{- fail (printf "[traefik.http.middlewareSpec] spec: exactly one of the branches must be set, got '%d'" $present) }}
  {{- end }}

  {{- /* addPrefix（AddPrefix, 可选）: addPrefix 中间件配置；在转发请求前更新请求路径。 */ -}}
  {{- if $_addPrefixRaw }}
    {{- $_addPrefixParsed := $_addPrefixRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_addPrefixParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] addPrefix: must be object type" }}
    {{- end }}
    {{- $_addPrefixRendered := include "traefik.definitions.addPrefix" $_addPrefixParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_addPrefixRendered) "true" }}
      {{- fail "[traefik.http.middlewareSpec] addPrefix: traefik.definitions.addPrefix returned invalid YAML" }}
    {{- end }}
    {{- if $_addPrefixRendered }}
      {{- include "base.field" (list "addPrefix" $_addPrefixRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* basicAuth（BasicAuth, 可选）: basicAuth 中间件配置；把服务访问限制为已知用户。 */ -}}
  {{- if $_basicAuthRaw }}
    {{- $_basicAuthParsed := $_basicAuthRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_basicAuthParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] basicAuth: must be object type" }}
    {{- end }}
    {{- $_basicAuthRendered := include "traefik.definitions.basicAuth" $_basicAuthParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_basicAuthRendered) "true" }}
      {{- fail "[traefik.http.middlewareSpec] basicAuth: traefik.definitions.basicAuth returned invalid YAML" }}
    {{- end }}
    {{- if $_basicAuthRendered }}
      {{- include "base.field" (list "basicAuth" $_basicAuthRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* buffering（Buffering, 可选）: buffering 中间件配置；对可转发到后端的请求进行重试或大小限制。 */ -}}
  {{- if $_bufferingRaw }}
    {{- $_bufferingParsed := $_bufferingRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_bufferingParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] buffering: must be object type" }}
    {{- end }}
    {{- $_bufferingRendered := include "traefik.definitions.buffering" $_bufferingParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_bufferingRendered) "true" }}
      {{- fail "[traefik.http.middlewareSpec] buffering: traefik.definitions.buffering returned invalid YAML" }}
    {{- end }}
    {{- if $_bufferingRendered }}
      {{- include "base.field" (list "buffering" $_bufferingRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* chain（Chain, 可选）: chain 中间件配置；用于定义可复用的中间件组合。 */ -}}
  {{- if $_chainRaw }}
    {{- $_chainParsed := $_chainRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_chainParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] chain: must be object type" }}
    {{- end }}
    {{- $_chainRendered := include "traefik.definitions.chain" $_chainParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_chainRendered) "true" }}
      {{- fail "[traefik.http.middlewareSpec] chain: traefik.definitions.chain returned invalid YAML" }}
    {{- end }}
    {{- if $_chainRendered }}
      {{- include "base.field" (list "chain" $_chainRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* circuitBreaker（CircuitBreaker, 可选）: 熔断器配置。 */ -}}
  {{- if $_circuitBreakerRaw }}
    {{- $_circuitBreakerParsed := $_circuitBreakerRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_circuitBreakerParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] circuitBreaker: must be object type" }}
    {{- end }}
    {{- $_circuitBreakerRendered := include "traefik.definitions.circuitBreaker" $_circuitBreakerParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_circuitBreakerRendered) "true" }}
      {{- fail "[traefik.http.middlewareSpec] circuitBreaker: traefik.definitions.circuitBreaker returned invalid YAML" }}
    {{- end }}
    {{- if $_circuitBreakerRendered }}
      {{- include "base.field" (list "circuitBreaker" $_circuitBreakerRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* compress（Compress, 可选）: compress 中间件配置；使用 gzip、brotli 或 zstd 压缩后发送响应。 */ -}}
  {{- if $_compressRaw }}
    {{- $_compressParsed := $_compressRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_compressParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] compress: must be object type" }}
    {{- end }}
    {{- $_compressRendered := include "traefik.definitions.compress" $_compressParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_compressRendered) "true" }}
      {{- fail "[traefik.http.middlewareSpec] compress: traefik.definitions.compress returned invalid YAML" }}
    {{- end }}
    {{- if $_compressRendered }}
      {{- include "base.field" (list "compress" $_compressRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* contentType（ContentType, 可选）: contentType 中间件配置；在默认行为可变更前的兼容性开关。 */ -}}
  {{- if $_contentTypeRaw }}
    {{- $_contentTypeParsed := $_contentTypeRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_contentTypeParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] contentType: must be object type" }}
    {{- end }}
    {{- $_contentTypeRendered := include "traefik.definitions.contentType" $_contentTypeParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_contentTypeRendered) "true" }}
      {{- fail "[traefik.http.middlewareSpec] contentType: traefik.definitions.contentType returned invalid YAML" }}
    {{- end }}
    {{- if $_contentTypeRendered }}
      {{- include "base.field" (list "contentType" $_contentTypeRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* digestAuth（DigestAuth, 可选）: digestAuth 中间件配置；把服务访问限制为已知用户。 */ -}}
  {{- if $_digestAuthRaw }}
    {{- $_digestAuthParsed := $_digestAuthRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_digestAuthParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] digestAuth: must be object type" }}
    {{- end }}
    {{- $_digestAuthRendered := include "traefik.definitions.digestAuth" $_digestAuthParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_digestAuthRendered) "true" }}
      {{- fail "[traefik.http.middlewareSpec] digestAuth: traefik.definitions.digestAuth returned invalid YAML" }}
    {{- end }}
    {{- if $_digestAuthRendered }}
      {{- include "base.field" (list "digestAuth" $_digestAuthRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* encodedCharacters（encodedCharacters, 可选）: 请求路径中允许编码字符的配置。 */ -}}
  {{- if $_encodedCharactersRaw }}
    {{- $_encodedCharactersParsed := $_encodedCharactersRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_encodedCharactersParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] encodedCharacters: must be object type" }}
    {{- end }}
    {{- $_encodedCharactersRendered := include "traefik.definitions.encodedCharacters" $_encodedCharactersParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_encodedCharactersRendered) "true" }}
      {{- fail "[traefik.http.middlewareSpec] encodedCharacters: traefik.definitions.encodedCharacters returned invalid YAML" }}
    {{- end }}
    {{- if $_encodedCharactersRendered }}
      {{- include "base.field" (list "encodedCharacters" $_encodedCharactersRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* errors（ErrorPage, 可选）: errorPage 中间件配置；按 HTTP 状态码区间返回自定义错误页。 */ -}}
  {{- if $_errorsRaw }}
    {{- $_errorsParsed := $_errorsRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_errorsParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] errors: must be object type" }}
    {{- end }}
    {{- $_errorsRendered := include "traefik.definitions.errorPage" $_errorsParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_errorsRendered) "true" }}
      {{- fail "[traefik.http.middlewareSpec] errors: traefik.definitions.errorPage returned invalid YAML" }}
    {{- end }}
    {{- if $_errorsRendered }}
      {{- include "base.field" (list "errors" $_errorsRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* forwardAuth（ForwardAuth, 可选）: forwardAuth 中间件配置；把请求认证委托给某个 Service。 */ -}}
  {{- if $_forwardAuthRaw }}
    {{- $_forwardAuthParsed := $_forwardAuthRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_forwardAuthParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] forwardAuth: must be object type" }}
    {{- end }}
    {{- $_forwardAuthRendered := include "traefik.definitions.forwardAuth" $_forwardAuthParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_forwardAuthRendered) "true" }}
      {{- fail "[traefik.http.middlewareSpec] forwardAuth: traefik.definitions.forwardAuth returned invalid YAML" }}
    {{- end }}
    {{- if $_forwardAuthRendered }}
      {{- include "base.field" (list "forwardAuth" $_forwardAuthRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* grpcWeb（GrpcWeb, 可选）: grpcWeb 中间件配置；把 gRPC Web 请求转换为 HTTP/2 gRPC 请求。 */ -}}
  {{- if $_grpcWebRaw }}
    {{- $_grpcWebParsed := $_grpcWebRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_grpcWebParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] grpcWeb: must be object type" }}
    {{- end }}
    {{- $_grpcWebRendered := include "traefik.definitions.grpcWeb" $_grpcWebParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_grpcWebRendered) "true" }}
      {{- fail "[traefik.http.middlewareSpec] grpcWeb: traefik.definitions.grpcWeb returned invalid YAML" }}
    {{- end }}
    {{- if $_grpcWebRendered }}
      {{- include "base.field" (list "grpcWeb" $_grpcWebRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* headers（Headers, 可选）: headers 中间件配置；管理请求头与响应头。 */ -}}
  {{- if $_headersRaw }}
    {{- $_headersParsed := $_headersRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_headersParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] headers: must be object type" }}
    {{- end }}
    {{- $_headersRendered := include "traefik.definitions.headers" $_headersParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_headersRendered) "true" }}
      {{- fail "[traefik.http.middlewareSpec] headers: traefik.definitions.headers returned invalid YAML" }}
    {{- end }}
    {{- if $_headersRendered }}
      {{- include "base.field" (list "headers" $_headersRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* inFlightReq（InFlightReq, 可选）: inFlightReq 中间件配置；限制并发处理请求数。 */ -}}
  {{- if $_inFlightReqRaw }}
    {{- $_inFlightReqParsed := $_inFlightReqRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_inFlightReqParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] inFlightReq: must be object type" }}
    {{- end }}
    {{- $_inFlightReqRendered := include "traefik.definitions.inFlightReq" $_inFlightReqParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_inFlightReqRendered) "true" }}
      {{- fail "[traefik.http.middlewareSpec] inFlightReq: traefik.definitions.inFlightReq returned invalid YAML" }}
    {{- end }}
    {{- if $_inFlightReqRendered }}
      {{- include "base.field" (list "inFlightReq" $_inFlightReqRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* ipAllowList（IPAllowList, 可选）: ipAllowList 中间件配置；按客户端 IP 限制允许的请求。 */ -}}
  {{- if $_ipAllowListRaw }}
    {{- $_ipAllowListParsed := $_ipAllowListRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_ipAllowListParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] ipAllowList: must be object type" }}
    {{- end }}
    {{- $_ipAllowListRendered := include "traefik.definitions.middlewareIPAllowList" $_ipAllowListParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_ipAllowListRendered) "true" }}
      {{- fail "[traefik.http.middlewareSpec] ipAllowList: traefik.definitions.middlewareIPAllowList returned invalid YAML" }}
    {{- end }}
    {{- if $_ipAllowListRendered }}
      {{- include "base.field" (list "ipAllowList" $_ipAllowListRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* ipWhiteList（ipWhiteList, 可选）: 已弃用：请改用 ipAllowList。 */ -}}
  {{- if $_ipWhiteListRaw }}
    {{- $_ipWhiteListParsed := $_ipWhiteListRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_ipWhiteListParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] ipWhiteList: must be object type" }}
    {{- end }}
    {{- $_ipWhiteListRendered := include "traefik.definitions.middlewareIPWhiteList" $_ipWhiteListParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_ipWhiteListRendered) "true" }}
      {{- fail "[traefik.http.middlewareSpec] ipWhiteList: traefik.definitions.middlewareIPWhiteList returned invalid YAML" }}
    {{- end }}
    {{- if $_ipWhiteListRendered }}
      {{- include "base.field" (list "ipWhiteList" $_ipWhiteListRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* passTLSClientCert（PassTLSClientCert, 可选）: passTLSClientCert 中间件配置；把客户端 TLS 证书中选定的数据加入请求头。 */ -}}
  {{- if $_passTLSClientCertRaw }}
    {{- $_passTLSClientCertParsed := $_passTLSClientCertRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_passTLSClientCertParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] passTLSClientCert: must be object type" }}
    {{- end }}
    {{- $_passTLSClientCertRendered := include "traefik.definitions.passTLSClientCert" $_passTLSClientCertParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_passTLSClientCertRendered) "true" }}
      {{- fail "[traefik.http.middlewareSpec] passTLSClientCert: traefik.definitions.passTLSClientCert returned invalid YAML" }}
    {{- end }}
    {{- if $_passTLSClientCertRendered }}
      {{- include "base.field" (list "passTLSClientCert" $_passTLSClientCertRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* plugin（object, 可选）: 插件配置，任意结构。 */ -}}
  {{- if $_pluginRaw }}
    {{- $_pluginParsed := $_pluginRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_pluginParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] plugin: must be object type" }}
    {{- end }}
    {{- if $_pluginParsed }}
      {{- $_pluginRendered := include "traefik.definitions.plugin" $_pluginParsed | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_pluginRendered) "true" }}
        {{- fail "[traefik.http.middlewareSpec] plugin: traefik.definitions.plugin returned invalid YAML" }}
      {{- end }}
      {{- if $_pluginRendered }}
        {{- include "base.field" (list "plugin" $_pluginRendered "base.map") }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* rateLimit（RateLimit, 可选）: 限流配置；确保服务收到的请求量公平，并可自行定义公平标准。 */ -}}
  {{- if $_rateLimitRaw }}
    {{- $_rateLimitParsed := $_rateLimitRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rateLimitParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] rateLimit: must be object type" }}
    {{- end }}
    {{- $_rateLimitRendered := include "traefik.definitions.rateLimit" $_rateLimitParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rateLimitRendered) "true" }}
      {{- fail "[traefik.http.middlewareSpec] rateLimit: traefik.definitions.rateLimit returned invalid YAML" }}
    {{- end }}
    {{- if $_rateLimitRendered }}
      {{- include "base.field" (list "rateLimit" $_rateLimitRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* redirectRegex（RedirectRegex, 可选）: redirectRegex 中间件配置；基于正则匹配与替换进行重定向。 */ -}}
  {{- if $_redirectRegexRaw }}
    {{- $_redirectRegexParsed := $_redirectRegexRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_redirectRegexParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] redirectRegex: must be object type" }}
    {{- end }}
    {{- $_redirectRegexRendered := include "traefik.definitions.redirectRegex" $_redirectRegexParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_redirectRegexRendered) "true" }}
      {{- fail "[traefik.http.middlewareSpec] redirectRegex: traefik.definitions.redirectRegex returned invalid YAML" }}
    {{- end }}
    {{- if $_redirectRegexRendered }}
      {{- include "base.field" (list "redirectRegex" $_redirectRegexRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* redirectScheme（RedirectScheme, 可选）: redirectScheme 中间件配置；把请求从一种协议/端口重定向到另一种。 */ -}}
  {{- if $_redirectSchemeRaw }}
    {{- $_redirectSchemeParsed := $_redirectSchemeRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_redirectSchemeParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] redirectScheme: must be object type" }}
    {{- end }}
    {{- $_redirectSchemeRendered := include "traefik.definitions.redirectScheme" $_redirectSchemeParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_redirectSchemeRendered) "true" }}
      {{- fail "[traefik.http.middlewareSpec] redirectScheme: traefik.definitions.redirectScheme returned invalid YAML" }}
    {{- end }}
    {{- if $_redirectSchemeRendered }}
      {{- include "base.field" (list "redirectScheme" $_redirectSchemeRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* replacePath（ReplacePath, 可选）: replacePath 中间件配置；替换请求 URL 路径，并把原路径保存到 X-Replaced-Path 头。 */ -}}
  {{- if $_replacePathRaw }}
    {{- $_replacePathParsed := $_replacePathRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_replacePathParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] replacePath: must be object type" }}
    {{- end }}
    {{- $_replacePathRendered := include "traefik.definitions.replacePath" $_replacePathParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_replacePathRendered) "true" }}
      {{- fail "[traefik.http.middlewareSpec] replacePath: traefik.definitions.replacePath returned invalid YAML" }}
    {{- end }}
    {{- if $_replacePathRendered }}
      {{- include "base.field" (list "replacePath" $_replacePathRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* replacePathRegex（ReplacePathRegex, 可选）: replacePathRegex 中间件配置；用正则匹配与替换修改 URL 路径。 */ -}}
  {{- if $_replacePathRegexRaw }}
    {{- $_replacePathRegexParsed := $_replacePathRegexRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_replacePathRegexParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] replacePathRegex: must be object type" }}
    {{- end }}
    {{- $_replacePathRegexRendered := include "traefik.definitions.replacePathRegex" $_replacePathRegexParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_replacePathRegexRendered) "true" }}
      {{- fail "[traefik.http.middlewareSpec] replacePathRegex: traefik.definitions.replacePathRegex returned invalid YAML" }}
    {{- end }}
    {{- if $_replacePathRegexRendered }}
      {{- include "base.field" (list "replacePathRegex" $_replacePathRegexRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* retry（Retry, 可选）: retry 中间件配置；在服务器未响应时按给定次数重新发起请求，服务器一旦响应即停止重试（与响应状态无关）。 */ -}}
  {{- if $_retryRaw }}
    {{- $_retryParsed := $_retryRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_retryParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] retry: must be object type" }}
    {{- end }}
    {{- $_retryRendered := include "traefik.definitions.retry" $_retryParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_retryRendered) "true" }}
      {{- fail "[traefik.http.middlewareSpec] retry: traefik.definitions.retry returned invalid YAML" }}
    {{- end }}
    {{- if $_retryRendered }}
      {{- include "base.field" (list "retry" $_retryRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* stripPrefix（StripPrefix, 可选）: stripPrefix 中间件配置；从 URL 路径中移除指定前缀。 */ -}}
  {{- if $_stripPrefixRaw }}
    {{- $_stripPrefixParsed := $_stripPrefixRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_stripPrefixParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] stripPrefix: must be object type" }}
    {{- end }}
    {{- $_stripPrefixRendered := include "traefik.definitions.stripPrefix" $_stripPrefixParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_stripPrefixRendered) "true" }}
      {{- fail "[traefik.http.middlewareSpec] stripPrefix: traefik.definitions.stripPrefix returned invalid YAML" }}
    {{- end }}
    {{- if $_stripPrefixRendered }}
      {{- include "base.field" (list "stripPrefix" $_stripPrefixRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* stripPrefixRegex（StripPrefixRegex, 可选）: stripPrefixRegex 中间件配置；从 URL 路径中移除匹配的前缀。 */ -}}
  {{- if $_stripPrefixRegexRaw }}
    {{- $_stripPrefixRegexParsed := $_stripPrefixRegexRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_stripPrefixRegexParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] stripPrefixRegex: must be object type" }}
    {{- end }}
    {{- $_stripPrefixRegexRendered := include "traefik.definitions.stripPrefixRegex" $_stripPrefixRegexParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_stripPrefixRegexRendered) "true" }}
      {{- fail "[traefik.http.middlewareSpec] stripPrefixRegex: traefik.definitions.stripPrefixRegex returned invalid YAML" }}
    {{- end }}
    {{- if $_stripPrefixRegexRendered }}
      {{- include "base.field" (list "stripPrefixRegex" $_stripPrefixRegexRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* tap（Tap, 可选）: tap 中间件配置；把经过的请求与响应副本发送到 Kubernetes Service。 */ -}}
  {{- if $_tapRaw }}
    {{- $_tapParsed := $_tapRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_tapParsed) "true" }}
      {{- fail "[traefik.http.middlewareSpec] tap: must be object type" }}
    {{- end }}
    {{- $_tapRendered := include "traefik.definitions.tap" $_tapParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_tapRendered) "true" }}
      {{- fail "[traefik.http.middlewareSpec] tap: traefik.definitions.tap returned invalid YAML" }}
    {{- end }}
    {{- if $_tapRendered }}
      {{- include "base.field" (list "tap" $_tapRendered "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
