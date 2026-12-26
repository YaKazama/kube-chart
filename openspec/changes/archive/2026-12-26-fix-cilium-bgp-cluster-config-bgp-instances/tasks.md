# 修正 CiliumBGPClusterConfig bgpInstances peers 分隔符任务

## 实施

- [x] T1 `templates/base/_env.tpl`：移除 `CILIUM.BGP.PEER_SEPARATOR` 并同步紧邻注释，新增 `CILIUM.BGP.PEER_ITEM` 为 `[^\s,]+\s*->\s*[^\s,]+`，用于匹配 `peers (...)` 括号内完整 peer 条目。
- [x] T2 `templates/extensions/cilium/Definitions/_CiliumBGPInstance.tpl`：更新 `cilium.definitions.bgpInstance` 的 string 分支，改用 `PEER_ITEM` 提取完整 peer 条目、复用 `SPLIT.SPACE_COMMA` 校验去除条目后仅剩空白或逗号，并将 trim 后的条目交给 `cilium.definitions.bgpPeer`，同步整体契约注释中 `peers (...)` 分隔符描述。
- [x] T3 `examples/cilium/CiliumBGPClusterConfig.yaml`：更新 `bgpInstances` 字符串简写注释中的 `peers (...)` 分隔符描述与末尾字符串简写示例，体现空格或逗号分隔语义。
- [x] T4 `examples/README.md`：更新 `cilium.bgpClusterConfig` 小节中实例字符串简写的条目分隔符描述为空格或逗号。

## 验证

- [x] V1 `templates/base/_env.tpl`：在 `/tmp/sd-kube-chart/fix-cilium-bgp-cluster-config-bgp-instances/` 最小 application Chart 中挂载真实 library Chart 并从真实 `base.env` 读取 `CILIUM.BGP.PEER_ITEM` 与复用的 `SPLIT.SPACE_COMMA`（不使用同名 fixture），确认 `CILIUM.BGP.PEER_SEPARATOR` 已移除，覆盖典型匹配、边界匹配（紧凑 `peer-a->target`、`->` 前后多空格）、不匹配与非法输入类型，并确认两常量无捕获组且 `CILIUM.BGP.INSTANCE` 可选捕获为空回归不变；预期常量加载成功且提取结果符合定义。
- [x] V2 `templates/extensions/cilium`：加载真实 library Chart 源码渲染 `cilium.definitions.bgpInstance` 与 `cilium.bgpClusterConfig` 的 valid 输入：既有 `, ` 分隔回归、纯空格分隔两个 peer、空格与逗号混用、`->` 前后任意数量空格、括号内首尾空白与多个 peer；预期每条 peer 正确输出且 `->` 不出现在取值中，对应规格 `peers 括号内空格或逗号分隔`、`-> 作为整体不参与取值` 与 `原有逗号分隔输入兼容`。
- [x] V3 `templates/extensions/cilium`：加载真实 library Chart 源码渲染 failure 输入：`peers ()` 空内容、条目缺少 `->`、括号内残留非法 token（如 `"peer-a -> DefaultGateway-ipv4 peer-b"`）、单条 peer 目标非法；预期 `helm template` 非零退出且失败信息指向对应字段或格式约束，对应规格 `peers 括号内残留非法内容` 与 `范围、数量与格式校验`。
- [x] V4 `examples/cilium`：核对 `examples/cilium/CiliumBGPClusterConfig.yaml` 与 `examples/README.md` 的 `peers (...)` 分隔符描述与示例一致，并可用示例中的字符串简写成功渲染；预期与空格或逗号分隔语义一致，对应规格 `样例与说明同步`。
