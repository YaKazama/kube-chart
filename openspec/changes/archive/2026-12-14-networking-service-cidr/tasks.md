# networking.serviceCIDR 任务

## 实施

- [x] T1 `templates/api-resources/Definitions/_ObjectMeta.tpl`：在 `definitions.objectMeta` 的 namespace 排除列表新增 `ServiceCIDR`，并同步契约注释与字段注释中的排除说明；对应 `Decision: metadata 集群级排除`。
- [x] T2 `templates/api-resources/Networking/_ServiceCIDRSpec.tpl`：新增 `networking.serviceCIDRSpec`，完成 `cidrs` 必填取值、拆分去空、CIDR 校验规范化、去重、数量与地址族校验及 `base.slice` 渲染；对应 `Decision: cidrs 拆分与规范化`、`Decision: 数量与地址族校验`、`Decision: cidrs 渲染`。
- [x] T3 `templates/api-resources/Networking/_ServiceCIDR.tpl`：新增 `networking.serviceCIDR`，固定 apiVersion 与 kind，并按官方字段顺序渲染 metadata 与 spec；对应 `Decision: 顶层资源模板固定身份`、`Decision: metadata 集群级排除`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/`：以最小有效输入（`name` 与 `10.0.0.0/8`）执行 `helm template`，确认字段顺序为 apiVersion、kind、metadata、spec，且不包含 `status` 与 `metadata.namespace`。
- [x] V2 `/tmp/sd-kube-chart/`：以 IPv4 与 IPv6 各一个、单元素内多项、重复项与 `08` 前缀输入执行 `helm template`，确认规范化、静默去重与输入顺序。
- [x] V3 `/tmp/sd-kube-chart/`：以缺失或空 `cidrs`、仅分隔符、3 个 CIDR、同族 2 个、非法 CIDR、非 string 元素分别执行 `helm template`，确认渲染失败。
