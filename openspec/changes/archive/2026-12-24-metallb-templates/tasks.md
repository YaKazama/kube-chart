# MetalLB 模板支持任务

## 实施

- [x] T1 `templates/base/_env.tpl`：在 `base.env` 返回 Map 中新增 `METALLB.BGP.CONNECT_TIME` 常量。
- [x] T2 `templates/extensions/metallb/Definitions/_ServiceAllocation.tpl`：新增 `metallb.definitions.serviceAllocation`。
- [x] T3 `templates/extensions/metallb/Definitions/_PreferredNodeSelector.tpl`：新增 `metallb.definitions.preferredNodeSelector`。
- [x] T4 `templates/extensions/metallb/Definitions/_CommunityAlias.tpl`：新增 `metallb.definitions.communityAlias`。
- [x] T5 `templates/extensions/metallb/Pools/_IPAddressPoolSpec.tpl`：新增 `metallb.pools.ipAddressPoolSpec`。
- [x] T6 `templates/extensions/metallb/Pools/_IPAddressPool.tpl`：新增 `metallb.pools.ipAddressPool`。
- [x] T7 `templates/extensions/metallb/L2/_L2AdvertisementSpec.tpl`：新增 `metallb.l2.l2AdvertisementSpec`。
- [x] T8 `templates/extensions/metallb/L2/_L2Advertisement.tpl`：新增 `metallb.l2.l2Advertisement`。
- [x] T9 `templates/extensions/metallb/BGP/_BGPAdvertisementSpec.tpl`：新增 `metallb.bgp.bgpAdvertisementSpec`。
- [x] T10 `templates/extensions/metallb/BGP/_BGPAdvertisement.tpl`：新增 `metallb.bgp.bgpAdvertisement`。
- [x] T11 `templates/extensions/metallb/BGP/_BGPPeerSpec.tpl`：新增 `metallb.bgp.bgpPeerSpec`。
- [x] T12 `templates/extensions/metallb/BGP/_BGPPeer.tpl`：新增 `metallb.bgp.bgpPeer`。
- [x] T13 `templates/extensions/metallb/BGP/_BFDProfileSpec.tpl`：新增 `metallb.bgp.bfdProfileSpec`。
- [x] T14 `templates/extensions/metallb/BGP/_BFDProfile.tpl`：新增 `metallb.bgp.bfdProfile`。
- [x] T15 `templates/extensions/metallb/BGP/_CommunitySpec.tpl`：新增 `metallb.bgp.communitySpec`。
- [x] T16 `templates/extensions/metallb/BGP/_Community.tpl`：新增 `metallb.bgp.community`。
- [x] T17 `templates/extensions/README.md`：新增 MetalLB 小节与 API 参考链接。

## 验证

- [x] V1 `metallb 最小渲染`：最小 application Chart 渲染 6 个资源最小合法输入，预期全部成功。
- [x] V2 `metallb 必填与范围`：覆盖 IPAddressPool `addresses` 缺失/空、L2 `weight` 越界、BGPAdvertisement 聚合长度与 asPathPrepend、BGPPeer 端口/ASN/localASN、BFDProfile 各范围，预期合法通过、越界中断。
- [x] V3 `metallb 互斥与枚举`：覆盖 BGPPeer 两组二选一与 dynamicASN、BGPAdvertisement `serviceSelectors` 与聚合长度冲突，预期正确归一或中断。
- [x] V4 `metallb duration`：覆盖 BGPPeer `connectTime` 合法与非法（`0s`、`1500ms`、`65535s`），预期合法通过、非法中断。
- [x] V5 `metallb 文档`：检查 `templates/extensions/README.md` 包含 MetalLB 与 API 链接。
