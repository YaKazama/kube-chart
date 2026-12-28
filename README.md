# kube-chart

`kube-chart` 是面向 Kubernetes `>= 1.36.0` 的 Helm library Chart，使用 Helm `>= 4.0.0`，通过命名模板为父 Chart 提供可组合的 Kubernetes 资源渲染能力。用户文档见 [docs/](docs/README.md)，字段级结构参考见 [examples/README.md](examples/README.md)。

## 安装或导入

本 Chart 必须作为父 Chart 的 dependency 导入。使用本地目录时，父 Chart 的 `Chart.yaml` 声明：

```yaml
dependencies:
  - name: kube-chart
    version: "v1.36.0"
    repository: "file://../kube-chart"
```

然后在父 Chart 目录执行 `helm dependency update`；发布到 Chart 仓库后，将 `repository` 替换为实际仓库地址。更多导入与调用方式见 [快速开始](docs/getting-started.md)。

## 核心原则

- 父 Chart 负责构造独立的局部 map 上下文和跨资源编排；library 模板每次只渲染单个资源，`rbac.rbacCluster` 与 `rbac.rbacNsd` 按契约输出固定顺序的多文档组合资源。
- 资源模板固定输出 `apiVersion` 与 `kind`，资源字段与元数据字段同层扁平书写，不需要 Kubernetes 原生清单外层包装。
- 字段统一经 `base.get` 取值，并按字段契约完成类型与枚举归一化。
- 必填缺失、类型非法或子模板输出非法时尽早终止渲染，失败消息带 `[模板名]` 前缀。
- 抽象简写只做可逆、确定的无损投影；来源优先级在单一边界解析，显式对象合并由高优先级值覆盖低优先级值。
- 取值优先级、别名、类型与空值约定见 [快速开始](docs/getting-started.md)，公共模板契约见 [核心模板与公共能力](docs/core-templates.md)。

## 可用模板

完整清单（API 版本、Kind、必填与特殊行为）见 [模板清单](docs/templates.md)，每个模板的字段结构与调用示例见 [examples/README.md](examples/README.md)。按分类概览：

| 分类 | 模板 |
|---|---|
| 工作负载 | `apps.deployment`、`apps.daemonSet`、`apps.replicaSet`、`apps.statefulSet` |
| 批处理 | `batch.job`、`batch.cronJob` |
| 核心资源 | `core.configMap`、`core.secret`、`core.serviceAccount`、`core.namespace`、`core.node`、`core.limitRange`、`core.endpoints`、`core.persistentVolume`、`core.persistentVolumeClaim`、`core.service` |
| 配置与调度 | `autoscaling.horizontalPodAutoscaler`、`apiregistration.apiService`、`policy.podDisruptionBudget`、`scheduling.priorityClass` |
| 证书与迁移 | `certificates.certificateSigningRequest`、`certificates.clusterTrustBundle`、`certificates.podCertificateRequest`、`storagemigration.storageVersionMigration` |
| 网络与 RBAC | `networking.ingress`、`networking.ingressClass`、`networking.ipAddress`、`networking.networkPolicy`、`networking.serviceCIDR`、`discovery.endpointSlice`、`rbac.clusterRole`、`rbac.clusterRoleBinding`、`rbac.role`、`rbac.roleBinding`、`rbac.rbacCluster`、`rbac.rbacNsd` |
| 存储 | `storage.storageClass`、`storage.volumeAttributesClass` |
| 云厂商 | `gcp.gke.backendConfig.backendConfig`、`gcp.gke.frontendConfig.frontendConfig`、`gcp.gke.managedCertificate.managedCertificate`、`tencent.tke.serviceConfig.tkeServiceConfig` |
| 网关与路由 | `gateway-api.infrastructure.gateway`、`gateway-api.infrastructure.gatewayClass`、`gateway-api.infrastructure.listenerSet`、`gateway-api.policySecurity.backendTLSPolicy`、`gateway-api.policySecurity.referenceGrant`、`gateway-api.routing.httpRoute`、`gateway-api.routing.grpcRoute`、`gateway-api.routing.tcpRoute`、`gateway-api.routing.tlsRoute`、`gateway-api.routing.udpRoute` |
| 负载均衡与网络扩展 | `metallb.*`、`cilium.*`、`loxilb.*`、`traefik.*` |
| 配置生成 | `nginx-config.config`、`nginx-config.configMap`、`kustomize.kustomization` |

## 最小示例

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- include "chart.render" (list "core.configMap" $ctx .Values.ConfigMap) -}}
```

```yaml
ConfigMap:
  name: demo-config
  data:
    key: value
```

`chart.render` 不拷贝上下文，会把值写入传入 map 的 `.Context`；同一模板文件内连续渲染多个资源时，请为每次调用准备独立的局部上下文。其余调用方式见 [快速开始](docs/getting-started.md)。

## 常见问题

完整问答见 [常见问题](docs/faq.md)，常见主题包括：

- `core.service` 的 `ports` 字符串简写与 `sessionAffinityConfig` 简写。
- 渲染输出没有 `metadata.namespace`，或容器出现 Pod 级字段。
- 显式 `false` 被输出而 `null` / 空字符串被省略。
- `_alias` 未生效、FileRefs 读取失败与渲染失败定位。

## 迁移说明

- `base.render` 已更名为 `chart.render`，旧名称不再提供。
- `definitions.quantity` 已移除，Quantity 统一由 `base.quantity` 校验；`definitions.endpointPort` 已迁移为 `old.endpointPort`，旧名称不可调用。
- `networking.ingress` 的 `defaultBackend` 与 `rules` 统一使用 `[pathType:]<path> -> <backend>` 与 `<name>:<port>` 后端格式；`definitions.container` 的 `imageRefs` 已移除，统一使用 `imageFileRefs` 或 `image`（原生字段优先，FileRefs 补充缺失值）。
- `base.get` 只接受 `list [上下文, 点分路径, (dict 选项)]`，旧位置式可选参数不再合法。

旧文档或样例与当前实现不一致时，以当前模板契约、[结构参考](examples/README.md) 与 [用户文档](docs/README.md) 为准。
