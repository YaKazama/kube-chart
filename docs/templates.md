# 模板清单

本 Chart 按来源与能力提供以下顶层命名模板。模板固定输出 `apiVersion` 与 `kind`，输入字段与元数据字段同层书写（除非另有说明）。每个模板的字段级结构、枚举、校验与调用示例见 [`examples/README.md`](../examples/README.md) 和 `examples/` 下的结构参考文件。

## 资源模板

### Kubernetes 官方 API

| 模板 | API 版本 | Kind | 说明 |
|---|---|---|---|
| `core.configMap` | `v1` | `ConfigMap` | 支持 `data` / `binaryData` 及 `dataFileRefs` / `binaryDataFileRefs`，`binaryData` 自动 Base64。 |
| `core.secret` | `v1` | `Secret` | 8 个内置 type、type 必需键校验、`dockerRegistry` 简写，`data` 自动 Base64。 |
| `core.serviceAccount` | `v1` | `ServiceAccount` | 要求 `metadata` 含名称；`secrets` 已弃用并忽略。 |
| `core.namespace` | `v1` | `Namespace` | 名称按 `namespace` > `fullname` > `name` 解析，拒绝 `default` 与 `kube-*` 前缀。 |
| `core.node` | `v1` | `Node` | 集群级；集群级不输出 `namespace`；支持 `podCIDR`、`podCIDRs`、`providerID`、`taints`、`unschedulable`。 |
| `core.limitRange` | `v1` | `LimitRange` | 顶层 `limits` 必填，按 Container / Pod / PersistentVolumeClaim 渲染。 |
| `core.endpoints` | `v1` | `Endpoints` | 支持端点地址与端口字符串简写。 |
| `core.persistentVolume` | `v1` | `PersistentVolume` | 集群级；支持多种卷源与简写。 |
| `core.persistentVolumeClaim` | `v1` | `PersistentVolumeClaim` | 扁平输入；`generateName` 使用规则见样例；`pvcAnnotations` / `pvcLabels` 仅 StatefulSet 嵌入形态使用。 |
| `core.service` | `v1` | `Service` | 支持 `.Context.service` 覆盖合并；`spec` 委托 `core.serviceSpec` 渲染全部 ServiceSpec 字段，`ports` 支持对象与字符串简写混排，`sessionAffinityConfig` 支持整数简写。 |
| `apps.deployment` | `apps/v1` | `Deployment` | 支持 `replicas`、`selector`、`template`、`strategy` 等；`PodSpec` 字段扁平提供。 |
| `apps.daemonSet` | `apps/v1` | `DaemonSet` | `updateStrategy` 支持字符串简写与原生对象。 |
| `apps.replicaSet` | `apps/v1` | `ReplicaSet` | 支持 `minReadySeconds`、`replicas`、`selector`、`template`。 |
| `apps.statefulSet` | `apps/v1` | `StatefulSet` | 支持 `serviceName` 必填、`ordinals`、`volumeClaimTemplates`、`updateStrategy`、PVC 保留策略简写。 |
| `batch.job` | `batch/v1` | `Job` | 支持完整 JobSpec；模板会注入 `restartPolicy: Never`（默认）并按 Job 语义收窄允许值。 |
| `batch.cronJob` | `batch/v1` | `CronJob` | 支持 CronJobSpec；`schedule` 必填（时间宏或 5 字段 crontab），`jobTemplate` 必填。 |
| `autoscaling.horizontalPodAutoscaler` | `autoscaling/v2` | `HorizontalPodAutoscaler` | `maxReplicas`、`scaleTargetRef` 必填；支持 `metrics`、`behavior`、`minReplicas`。 |
| `apiregistration.apiService` | `apiregistration.k8s.io/v1` | `APIService` | 名称要求包含点号；`group`、`groupPriorityMinimum`、`version`、`versionPriority` 必填；`service` 支持字符串简写。 |
| `certificates.certificateSigningRequest` | `certificates.k8s.io/v1` | `CertificateSigningRequest` | 集群级；`request`、`signerName` 必填；`usages` 按官方 KeyUsage 归一化。 |
| `certificates.clusterTrustBundle` | `certificates.k8s.io/v1` 或 `v1beta1`（按 Kubernetes 版本） | `ClusterTrustBundle` | 集群级；`trustBundle` 必填；`signerName` 可选。 |
| `certificates.podCertificateRequest` | `certificates.k8s.io/v1` 或 `v1beta1`（按 Kubernetes 版本） | `PodCertificateRequest` | 命名空间级；多个必填字段；`pkixPublicKey`、`proofOfPossession` 与 `status` 不渲染。 |
| `discovery.endpointSlice` | `discovery.k8s.io/v1` | `EndpointSlice` | `addressType` 与 `endpoints` 必填；`ports` 支持字符串简写。 |
| `networking.ingress` | `networking.k8s.io/v1` | `Ingress` | 支持 `defaultBackend` 与 `rules` 的字符串简写（`<pathType>:<path> -> ...`），`tls` 支持简写。 |
| `networking.ingressClass` | `networking.k8s.io/v1` | `IngressClass` | 集群级；`controller` 必填；`parameters` 支持位置字符串和对象。 |
| `networking.ipAddress` | `networking.k8s.io/v1` | `IPAddress` | 集群级；名称必须为 IPv4/IPv6 字面量；`parentRef` 支持四段路径简写。 |
| `networking.networkPolicy` | `networking.k8s.io/v1` | `NetworkPolicy` | `podSelector` 为空对象时输出 `{}`；`egress`/`ingress` 支持对象与抽象行混排。 |
| `networking.serviceCIDR` | `networking.k8s.io/v1` | `ServiceCIDR` | 集群级；`cidrs` 必填，每个地址族最多 1 项。 |
| `policy.podDisruptionBudget` | `policy/v1` | `PodDisruptionBudget` | `maxUnavailable` 与 `minAvailable` 互斥必填其一；支持百分比与整数。 |
| `rbac.clusterRole` | `rbac.authorization.k8s.io/v1` | `ClusterRole` | 集群级；名称按 RBAC 规则；`aggregationRule` 与 `rules` 支持对象。 |
| `rbac.clusterRoleBinding` | `rbac.authorization.k8s.io/v1` | `ClusterRoleBinding` | 集群级；`roleRef` 必填。 |
| `rbac.role` | `rbac.authorization.k8s.io/v1` | `Role` | 命名空间级；`rules` 可选。 |
| `rbac.roleBinding` | `rbac.authorization.k8s.io/v1` | `RoleBinding` | 命名空间级；`roleRef` 必填。 |
| `rbac.rbacCluster` | 组合资源 | ServiceAccount + ClusterRole + ClusterRoleBinding | 一次输出三个 YAML 文档（`---` 分隔）；顶层通用元数据继承到子资源。 |
| `rbac.rbacNsd` | 组合资源 | ServiceAccount + Role + RoleBinding | 一次输出三个 YAML 文档；程序化生成默认名称、`roleRef` 与 `subjects`。 |
| `scheduling.priorityClass` | `scheduling.k8s.io/v1` | `PriorityClass` | 集群级；`value` 必填且接受带符号整数，范围 `-2147483648..1000000000`。 |
| `storage.storageClass` | `storage.k8s.io/v1` | `StorageClass` | 集群级；`provisioner` 必填；支持 `allowedTopologies` 对象或字符串条目。 |
| `storage.volumeAttributesClass` | `storage.k8s.io/v1` | `VolumeAttributesClass` | 集群级；`driverName` 与 `parameters` 必填，`parameters` 有数量与字节长度限制。 |
| `storagemigration.storageVersionMigration` | `storagemigration.k8s.io/v1` 或 `v1beta1`（按 Kubernetes 版本） | `StorageVersionMigration` | 集群级；`spec` 可选；`resource` 支持对象或两段字符串简写。 |

### 云厂商扩展

| 模板 | API 版本 | Kind | 说明 |
|---|---|---|---|
| `gcp.gke.backendConfig.backendConfig` | `cloud.google.com/v1` | `BackendConfig` | GKE Ingress 后端配置，覆盖 `cdn`、`healthCheck`、`iap`、`logging`、`securityPolicy` 等。 |
| `gcp.gke.frontendConfig.frontendConfig` | `networking.gke.io/v1beta1` | `FrontendConfig` | `sslPolicy`、`redirectToHttps`。 |
| `gcp.gke.managedCertificate.managedCertificate` | `networking.gke.io/v1` | `ManagedCertificate` | `domains` 必填 FQDN 数组。 |
| `tencent.tke.serviceConfig.tkeServiceConfig` | `cloud.tencent.com/v1alpha1` | `TkeServiceConfig` | TKE L7 / L4 监听器配置；支持注解引用示例。 |

### 扩展生态

| 模板 | API 版本 | Kind | 说明 |
|---|---|---|---|
| `metallb.pools.ipAddressPool` | `metallb.io/v1beta1` | `IPAddressPool` | `addresses` 必填；支持 `serviceAllocation`。 |
| `metallb.l2.l2Advertisement` | `metallb.io/v1beta1` | `L2Advertisement` | 支持 `preferredNodeSelectors`。 |
| `metallb.bgp.bgpAdvertisement` | `metallb.io/v1beta1` | `BGPAdvertisement` | 全部字段可选；`serviceSelectors` 非空时聚合长度有约束。 |
| `metallb.bgp.bgpPeer` | `metallb.io/v1beta2` | `BGPPeer` | `myASN` 必填；`peerASN`/`dynamicASN` 互斥；`peerAddress`/`interface` 互斥。 |
| `metallb.bgp.bfdProfile` | `metallb.io/v1beta1` | `BFDProfile` | 全部字段可选，间隔范围校验。 |
| `metallb.bgp.community` | `metallb.io/v1beta1` | `Community` | `communities` 对象数组。 |
| `cilium.loadBalancerIPPool` | `cilium.io/v2` | `CiliumLoadBalancerIPPool` | 集群级；至少一个有效 spec 字段；`blocks` 支持对象/字符串简写。 |
| `cilium.l2AnnouncementPolicy` | `cilium.io/v2alpha1` | `CiliumL2AnnouncementPolicy` | 集群级；全部字段可选。 |
| `cilium.bgpClusterConfig` | `cilium.io/v2` | `CiliumBGPClusterConfig` | 集群级；`bgpInstances` 必填 1–16 项，支持对象/字符串简写。 |
| `cilium.bgpPeerConfig` | `cilium.io/v2` | `CiliumBGPPeerConfig` | 集群级；至少一个有效 spec 字段；`families`、`gracefulRestart`、`timers`、`transport`。 |
| `cilium.bgpAdvertisement` | `cilium.io/v2` | `CiliumBGPAdvertisement` | 集群级；`advertisements` 必填，CEL 互斥约束。 |
| `loxilb.bgpPeerService` | `bgppeer.loxilb.io/v1` | `BGPPeerService` | 集群级；`ipAddress`、`remoteAs` 必填。 |
| `loxilb.bgpPolicyApplyService` | `bgppolicyapply.loxilb.io/v1` | `BGPPolicyApplyService` | 集群级；全部字段可选。 |
| `loxilb.bgpPolicyDefinedSetsService` | `bgppolicydefinedsets.loxilb.io/v1` | `BGPPolicyDefinedSetsService` | 集群级；支持 `List`、`prefixList`。 |
| `loxilb.bgpPolicyDefinitionService` | `bgppolicydefinition.loxilb.io/v1` | `BGPPolicyDefinitionService` | 集群级；`statements` 对象数组。 |
| `loxilb.egress` | `egress.loxilb.io/v1` | `Egress` | 命名空间级；`addresses`、`vip`、`selector`。 |
| `loxilb.jwtAuthProfile` | `jwtauthprofile.loxilb.io/v1` | `JWTAuthProfile` | 集群级；`issuer` 必填且必须以 `http://` 或 `https://` 开头。 |
| `loxilb.loxiURL` | `loxiurl.loxilb.io/v1` | `LoxiURL` | 集群级；`loxiURL` 必填。 |
| `gateway-api.infrastructure.gateway` | `gateway.networking.k8s.io/v1` | `Gateway` | 命名空间级；`gatewayClassName`、`listeners` 必填；支持 v1.7 实验性字段（`allowedListeners`、`defaultScope` 等）。 |
| `gateway-api.infrastructure.gatewayClass` | `gateway.networking.k8s.io/v1` | `GatewayClass` | 集群级；`controllerName` 必填；`parametersRef` 支持字符串简写。 |
| `gateway-api.infrastructure.listenerSet` | `gateway.networking.k8s.io/v1` | `ListenerSet` | 命名空间级；`parentRef`、`listeners` 必填。 |
| `gateway-api.routing.httpRoute` | `gateway.networking.k8s.io/v1` | `HTTPRoute` | `parentRefs`/`rules` 支持字符串简写与对象混写。 |
| `gateway-api.routing.grpcRoute` | `gateway.networking.k8s.io/v1` | `GRPCRoute` | 支持 `ParentReference`、`HTTPHeaderMatch`、过滤器简写等。 |
| `gateway-api.routing.tcpRoute` | `gateway.networking.k8s.io/v1` | `TCPRoute` | `rules` 必填；`parentRefs` 支持后缀简写。 |
| `gateway-api.routing.tlsRoute` | `gateway.networking.k8s.io/v1` | `TLSRoute` | `hostnames` 与 `rules` 必填。 |
| `gateway-api.routing.udpRoute` | `gateway.networking.k8s.io/v1` | `UDPRoute` | `rules` 必填；父引用与后端引用支持后缀简写。 |
| `gateway-api.policySecurity.backendTLSPolicy` | `gateway.networking.k8s.io/v1` | `BackendTLSPolicy` | `targetRefs`、`validation` 必填；`validation` 支持字符串简写。 |
| `gateway-api.policySecurity.referenceGrant` | `gateway.networking.k8s.io/v1` | `ReferenceGrant` | `from`、`to` 各 1–16 项，支持字符串简写。 |
| `traefik.http.ingressRoute` | `traefik.io/v1alpha1` | `IngressRoute` | 命名空间级；`routes` 必填；覆盖 v3.8 HTTP CRD 字段。 |
| `traefik.http.middleware` | `traefik.io/v1alpha1` | `Middleware` | 27 个互斥分支恰选一个，每分支由独立 definitions 模板校验。 |
| `traefik.http.serversTransport` | `traefik.io/v1alpha1` | `ServersTransport` | 至少一个有效 spec 字段。 |
| `traefik.http.traefikService` | `traefik.io/v1alpha1` | `TraefikService` | 4 个互斥分支（`failover`、`highestRandomWeight`、`mirroring`、`weighted`）。 |
| `traefik.tcp.ingressRouteTCP` | `traefik.io/v1alpha1` | `IngressRouteTCP` | `routes` 必填，支持 `proxyProtocol`、`passthrough` 等。 |
| `traefik.tcp.middlewareTCP` | `traefik.io/v1alpha1` | `MiddlewareTCP` | 3 个互斥分支（`inFlightConn`、`ipAllowList`、`ipWhiteList`）。 |
| `traefik.tcp.serversTransportTCP` | `traefik.io/v1alpha1` | `ServersTransportTCP` | 至少一个有效 spec 字段。 |
| `traefik.tls.tlsOption` | `traefik.io/v1alpha1` | `TLSOption` | 至少一个有效 spec 字段。 |
| `traefik.tls.tlsStore` | `traefik.io/v1alpha1` | `TLSStore` | 至少一个有效 spec 字段。 |
| `traefik.udp.ingressRouteUDP` | `traefik.io/v1alpha1` | `IngressRouteUDP` | `routes` 必填。 |
| `nginx-config.config` | nginx 配置文本 | — | 按 `main`、`events`、`http`、`stream`、`mail` 输出 nginx 配置文本；不注入默认值。 |
| `nginx-config.configMap` | `v1` | `ConfigMap` | 将 `files` 中每个配置上下文经 `nginx-config.config` 渲染为 ConfigMap `data`。 |
| `kustomize.kustomization` | `kustomize.config.k8s.io/v1beta1` | `Kustomization` | 只做取值投影与字段级校验，不执行 kustomize 运行期语义。 |

## nginx-config 分段模板

`nginx-config.config` 内部按段调用以下模板；也可在自定义模板中单独调用：

| 模板 | 作用 |
|---|---|
| `nginx-config.main` | main 全局指令（`workerProcesses`、`workerRlimitNofile`、`loadModules`、`custom`）。 |
| `nginx-config.events` | events 块（`workerConnections`、`use`、`multiAccept`、`custom`）。 |
| `nginx-config.http` | http 块，涵盖日志、请求、临时目录、realIp、openFileCache、gzip、限流、SSL、resolver、maps、缓存、upstream、server、`custom`。 |
| `nginx-config.stream` | stream 块，涵盖日志、转发默认值、resolver、限流区域、maps、upstreams、servers、`custom`。 |
| `nginx-config.mail` | mail 块（`authHttp`、`servers`、`custom`，默认不启用）。 |
| `nginx-config.http.*` | server、listen、location、upstream、ssl、gzip、limitReqZone、openFileCache、proxyCachePath、realIp、tempPaths 等细分模板。 |
| `nginx-config.stream.*` | stream 级 listen、server、upstream。 |
| `nginx-config.definitions.*` | authRequest、headers、serverSSL、accessLog、logFormat、errorLog、authBasic、limitConn、upstreamServer、rewrite、proxy、limitReq、map、proxyCache、errorPage、limitConnZone、allowDeny 等共享结构。 |

## kustomize 结构模板

`kustomize.kustomization` 内部调用以下结构模板；也可在自定义模板中单独调用以拼接单个结构片段：

- `kustomize.definitions.metadata`、`openAPI`、`label`、`stringMap`、`patch`、`patchOptions`、`image`、`replacement`、`replacementSource`、`replacementTarget`、`replica`、`var`、`varTarget`、`selector`、`fieldSelector`、`fieldOptions`、`fieldSpec`、`sortOptions`、`legacySortOptions`、`configMapGenerator`、`secretGenerator`、`kvPairSources`、`helmGlobals`、`helmChart`、`generatorOptions`。
