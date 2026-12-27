# 扩展项目文档参考

## Gateway API

- 版本：1.7
- [Gateway API](https://gateway-api.sigs.k8s.io/)
- [Gateway API v1.7 API 规格](https://gateway-api.sigs.k8s.io/reference/api-spec/1.7/spec/)
- [Gateway API v1.7.0 发布说明](https://github.com/kubernetes-sigs/gateway-api/releases/tag/v1.7.0)

## MetalLB

- [MetalLB API 参考](https://metallb.universe.tf/apis/)

## Cilium

- [Cilium CRD schema](https://github.com/cilium/cilium/tree/main/pkg/k8s/apis/cilium.io/client/crds)
- [LB-IPAM](https://docs.cilium.io/en/stable/network/lb-ipam/)
- [L2 Announcements](https://docs.cilium.io/en/stable/network/l2-announcements/)
- [BGP Control Plane](https://docs.cilium.io/en/stable/network/bgp-control-plane/bgp-control-plane/)
- [BGP Control Plane v2](https://docs.cilium.io/en/stable/network/bgp-control-plane/bgp-control-plane-v2/)

## loxilb

- [kube-loxilb CRD schema](https://github.com/loxilb-io/kube-loxilb/tree/main/manifest/crds)
- [loxilb 文档](https://docs.loxilb.io/)

## Traefik

- 版本：3.8（Kubernetes CRD `traefik.io/v1alpha1`）
- [Traefik 文档](https://doc.traefik.io/traefik/v3.8/)
- [Kubernetes CRD 路由配置](https://doc.traefik.io/traefik/v3.8/reference/routing-configuration/kubernetes/crd/)
- [HTTP IngressRoute](https://doc.traefik.io/traefik/v3.8/reference/routing-configuration/kubernetes/crd/http/ingressroute/)
- [HTTP Middleware](https://doc.traefik.io/traefik/v3.8/reference/routing-configuration/kubernetes/crd/http/middleware/)
- [HTTP ServersTransport](https://doc.traefik.io/traefik/v3.8/reference/routing-configuration/kubernetes/crd/http/serverstransport/)
- [HTTP TraefikService](https://doc.traefik.io/traefik/v3.8/reference/routing-configuration/kubernetes/crd/http/traefikservice/)
- [TCP IngressRouteTCP](https://doc.traefik.io/traefik/v3.8/reference/routing-configuration/kubernetes/crd/tcp/ingressroutetcp/)
- [TCP MiddlewareTCP](https://doc.traefik.io/traefik/v3.8/reference/routing-configuration/kubernetes/crd/tcp/middlewaretcp/)
- [TCP ServersTransportTCP](https://doc.traefik.io/traefik/v3.8/reference/routing-configuration/kubernetes/crd/tcp/serverstransporttcp/)
- [TLS TLSOption](https://doc.traefik.io/traefik/v3.8/reference/routing-configuration/kubernetes/crd/tls/tlsoption/)
- [TLS TLSStore](https://doc.traefik.io/traefik/v3.8/reference/routing-configuration/kubernetes/crd/tls/tlsstore/)
- [UDP IngressRouteUDP](https://doc.traefik.io/traefik/v3.8/reference/routing-configuration/kubernetes/crd/udp/ingressrouteudp/)
- 结构参考与示例：[`examples/traefik/`](../../examples/traefik/)

## nginx-config

- 开源 Nginx 配置生成，非 Kubernetes CRD API。
- [Nginx 官方文档](https://nginx.org/en/docs/)
- [指令索引](https://nginx.org/en/docs/dirindex.html)
- [core / events 模块](https://nginx.org/en/docs/ngx_core_module.html)
- [http core 模块](https://nginx.org/en/docs/http/ngx_http_core_module.html)
- [http proxy 模块](https://nginx.org/en/docs/http/ngx_http_proxy_module.html)
- [http upstream 模块](https://nginx.org/en/docs/http/ngx_http_upstream_module.html)
- [stream core 模块](https://nginx.org/en/docs/stream/ngx_stream_core_module.html)
- [stream proxy 模块](https://nginx.org/en/docs/stream/ngx_stream_proxy_module.html)
- 模板：`nginx-config.config`、`nginx-config.configMap`、`nginx-config.main`、`nginx-config.events`、`nginx-config.http`、`nginx-config.stream`、`nginx-config.mail` 及 `nginx-config.definitions.*`
- 结构参考与示例：[`examples/nginx-config/ConfigMap.yaml`](../../examples/nginx-config/ConfigMap.yaml)

## kustomize

- [Kustomize Kustomization 参考](https://kubectl.docs.kubernetes.io/references/kustomize/kustomization/)
- [Kustomize 内置生成器与转换器参考](https://kubectl.docs.kubernetes.io/references/kustomize/builtins/)
- 模板：`kustomize.kustomization` 及 `kustomize.definitions.*`
- 结构参考与示例：[`examples/kustomize/Kustomization.yaml`](../../examples/kustomize/Kustomization.yaml)
