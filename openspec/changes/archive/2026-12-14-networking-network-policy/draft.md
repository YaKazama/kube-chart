---
change-id: networking-network-policy
updated_at: "2026-12-14T03:11:53Z"
---

# networking.networkPolicy

## 目标

- 为 library Chart 增加 `networking.networkPolicy` 能力：顶层 `NetworkPolicy` 模板及其依赖模板，覆盖 `metadata`、`spec` 与全部子结构。

## 需求

- 顶层模板渲染 `networking.k8s.io/v1` 的 `NetworkPolicy`，`metadata` 与 `spec` 均以 `.` 透传。
- 一并创建以下模板：
  - `spec` → `networking.networkPolicySpec`
  - `egress` → `definitions.networkPolicyEgressRule`，其 `ports` → `definitions.networkPolicyPort`，其 `to` → `definitions.networkPolicyPeer`
  - `ingress` → `definitions.networkPolicyIngressRule`，其 `from` → `definitions.networkPolicyPeer`，其 `ports` → `definitions.networkPolicyPort`
  - `definitions.networkPolicyPeer` 的 `ipBlock` → `definitions.ipBlock`，`namespaceSelector` → `definitions.labelSelector`，`podSelector` → `definitions.labelSelector`
  - `spec.podSelector` → `definitions.labelSelector`
- `podSelector` 与 `namespaceSelector` 的非空 map 取值委托 `definitions.labelSelector`，两者取值只接受 map 格式。
- peer 中空 map 的 `namespaceSelector` / `podSelector` 直接渲染 `{}`，非空时才委托 `definitions.labelSelector`；`NetworkPolicySpec.podSelector` 缺失、`null` 或空 map 时省略，由 API 默认为空选择器；不改动 `definitions.labelSelector` 现有行为。
- `NetworkPolicySpec.podSelector` 可选；`egress`、`ingress`、`policyTypes` 可选。
- array 型字段负责回收数据并去重去空，去重去空使用 Helm 函数完成。
- `egress`、`ingress`、`policyTypes`、`ports`、`to`、`from`、`except` 解析后为空列表时省略该键。
- `egress` / `ingress` 规则按归一化后的 YAML 全等去重。
- 字段按官方文档顺序渲染：
  - `NetworkPolicySpec`：`egress`、`ingress`、`podSelector`、`policyTypes`。
  - `NetworkPolicyEgressRule`：`ports`、`to`。
  - `NetworkPolicyIngressRule`：`from`、`ports`。
  - `NetworkPolicyPeer`：`ipBlock`、`namespaceSelector`、`podSelector`。
  - `NetworkPolicyPort`：`endPort`、`port`、`protocol`。
  - `IPBlock`：`cidr`、`except`。
- 上下文支持原生 map 与抽象格式两种形态，见「期望输入格式」。
- 抽象格式只用于 `egress` / `ingress` 数组的字符串元素，map 元素一律为原生对象；不支持在原生 map 内混用抽象字符串。
- 抽象行语法为 `[to] -> [ports]`，`[to]`、`[ports]` 是占位符；`->` 固定且必须出现，左右两侧可分别为空，两侧皆空时整条规则丢弃。
- 抽象行左侧一条行只允许一个 `ipBlock`，多 peer 用多条规则表达；形式为 `<cidr> [except...]`，`cidr` 与 `except` 之间、`except` 多项之间用逗号或空格分隔（参考 `SPLIT.SPACE_COMMA`）。
- 抽象行右侧 `ports` 形式为 `[port-endPort][/protocol]`，多项用逗号或空格分隔。
- 抽象格式 `ports`：
  - `port`、`endPort` 只接受数字并校验 `1-65535`。
  - `endPort` 必须 `>= port`；设置 `endPort` 时 `port` 与 `endPort` 必须同时存在。
  - 未指定 `/protocol` 时省略 `protocol`；`protocol` 限定 `TCP|UDP|SCTP`，匹配不区分大小写，渲染时归一化为大写。
- 抽象格式 `to` / `from` 只支持 `ipBlock`，与 `namespaceSelector` / `podSelector` 互斥；后两者没有抽象格式，仍使用原生 map。
- 抽象格式文法错误、CIDR 非法、端口越界、互斥冲突等一律 `fail` 中断渲染。
- `policyTypes` 只接受 `Ingress` / `Egress`，匹配不区分大小写并归一化为 `Ingress` / `Egress`；去重后按固定顺序输出，为空时省略该键，含非法值时 `fail`。
- 原生 `to` / `from` 元素中的 `ipBlock`、`namespaceSelector`、`podSelector` 互斥，出现多个时 `fail`。

## 期望输入格式

原生 map：

```yaml
egress:
  - ports:
      - endPort: integer
        port: integer or string
        protocol: string
    to:
      - ipBlock:
          cidr: string
          except:
            - string
        namespaceSelector: {}
        podSelector: {}
ingress:
  - from:
      - ipBlock:
          cidr: string
          except:
            - string
        namespaceSelector: {}
        podSelector: {}
    ports:
      - endPort: integer
        port: integer or string
        protocol: string
podSelector: {}
policyTypes:
  - string
```

抽象格式：

```yaml
egress:
  - <cidr> [except...] -> [port-endPort][/protocol] [port-endPort][/protocol]
ingress:
  - <cidr> [except...] -> 80/TCP, 443
  - -> 53/UDP
  - 10.0.0.0/8 ->
podSelector: object
policyTypes:
  - string
```

- `->` 左右任一侧可空，两侧皆空时该行丢弃。
- 左侧首项为 `cidr`，其余项一律解释为 `except`；因此 `10.0.0.0/8 10.1.0.0/16 ->` 表示 `cidr: 10.0.0.0/8` 与 `except: [10.1.0.0/16]`，而非两个 peer。
- 抽象行只表达 `ipBlock`；`namespaceSelector` / `podSelector` 必须使用原生 map 元素。

## 约束

- 仅使用 Helm 内置函数、Go Template、Sprig 与 Helm 特有函数。
- `podSelector` / `namespaceSelector` 的值必须是 map，不接受字符串或其他标量。
- `ipBlock` 与 `namespaceSelector` / `podSelector` 互斥。
- `cidr` 与 `except` 元素必须带 `/prefix`，裸 IP `fail`；前缀范围 IPv4 `0-32`、IPv6 `0-128`。
- `except` 必须落在 `cidr` 范围内：IPv4 精确校验，IPv6 只校验语法与前缀范围，越界交由 API server 拒绝。
- 原生 `to` / `from` 元素为 `{}`（`ipBlock`、`namespaceSelector`、`podSelector` 全缺）时 `fail`。
- 原生 `ports` 元素为 `{}`（`endPort`、`port`、`protocol` 全缺）时 `fail`。
- 原生规则元素为 `{}`（`ports` 与 `to` / `from` 全缺）时 `fail`。
- 原生命名端口按 `IANA_SVC_NAME` 校验，超过 15 字符或不匹配时 `fail`。
- 原生 `policyTypes` 与 `except` 的元素允许把多项写进单个字符串，按 `SPLIT.SPACE_COMMA` 拆分后再去重。
- `policyTypes` 归一化后固定按 `Ingress` → `Egress` 顺序输出。
- 原生 `ports[]`：`port` 可缺失；纯数字字符串归一化为 int；`endPort` 必须 `>= port`；`port` 为命名端口或缺失时 `endPort` 非法并 `fail`；`protocol` 归一化为 `TCP` / `UDP` / `SCTP`，非法值 `fail`。
- 原生 `ipBlock.cidr` 必填并校验；`except` 可省略或为空数组，为空时省略该键。
- 新增 `base.net.cidr` 与 `base.net.cidr.contains` 到 `templates/base/_validate.tpl`：按 `/` 拆分并复用既有 `NET.IPV4` / `NET.IPV6`，不新增 CIDR 正则常量，也不改动既有常量键。
- IPv4 `except` 归属校验通过 `base.net.cidr.contains` 完成；跨地址族的 `except` 直接 `fail`。

## 非目标

- 不新增 `NetworkPolicy` 之外的 Kubernetes 资源。
- 不改变既有 `networking` 与 `definitions` 模板的现有行为，包括 `definitions.labelSelector` 的 `matchLabels` 必填语义。
- 不实现 IPv6 `except` 的归属范围校验。

## 验收

- 原生 map 输入可渲染出与输入一致的 `NetworkPolicy`，字段顺序符合官方文档。
- 抽象格式输入可正确转换为对应的 `ingress` / `egress` 结构，`ports` 与 `ipBlock.except` 解析正确。
- 重复项与空项在 `egress`、`ingress`、`policyTypes`、`ports`、`to`、`from`、`except` 中被去除。
- `egress`、`ingress`、`policyTypes`、`ports`、`to`、`from`、`except` 为空时不渲染对应键。
- `NetworkPolicySpec.podSelector` 缺失、`null` 或空 map 时不渲染；四个 spec 字段全空时不渲染 `spec` 键；`podSelector` 非 map 时 `fail`。
- 抽象行两侧皆空时该行被丢弃，全部丢弃时不渲染 `egress` / `ingress`。
- 非法输入一律 `fail` 中断渲染，覆盖文法错误、非数字端口、端口越界、`endPort < port`、`endPort` 独占、裸 IP CIDR、非法 protocol、`ipBlock` 与 selector 并存、`policyTypes` 非法值、原生空规则对象、原生空端口对象、原生空 peer、非法命名端口、跨地址族 `except`。
- IPv4 `except` 越界 `fail`；IPv6 `except` 越界不在本层校验。
- 抽象与原生两种输入在同一语义上渲染结果一致，例如 `10.0.0.0/8 -> 80/TCP` 与等价的原生 map。

## 开放问题

- 无。
