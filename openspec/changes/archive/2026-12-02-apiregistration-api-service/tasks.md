# APIService 模板任务

## 实施

- [x] T1 `templates/base/_env.tpl`：在 `K8S` 段新增 `SERVICE_REFERENCE` 正则常量；对应 `Decision: 正则常量归属`。
- [x] T2 `templates/api-resources/Old/_ServiceReference.tpl`：新增 `old.serviceReference`，按 `name`、`namespace`、`port` 顺序渲染；`name` 按 RFC1035 校验，`namespace` 以标量委托 `base.namespace` 并按 RFC1123 校验，`port` 按 1–65535 校验；对应 `Decision: ServiceReference 字段渲染`。
- [x] T3 `templates/api-resources/Apiregistration/_APIServiceSpec.tpl`：新增 `apiregistration.apiServiceSpec`，按官方顺序处理字段并归一化 `service`；对应 `Decision: APIServiceSpec 字段边界`、`Decision: service 多形态归一化`。
- [x] T4 `templates/api-resources/Apiregistration/_APIService.tpl`：新增 `apiregistration.apiService`，固定资源身份并委托 `metadata` 与 `spec`；对应 `Decision: APIService 资源骨架`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小有效输入：仅提供 `metadata.name`（非点号，或同时提供 `labels`）与四个必填 spec 字段，实际执行 `helm template`；断言固定 `apiVersion`/`kind`、`apiVersion`/`kind`/`metadata`/`spec` 顺序、无 `status`，且 `caBundle`、`insecureSkipTLSVerify`、`service` 不输出。
- [x] V2 `/tmp/sd-kube-chart/` 完整有效输入：增加 `caBundle`、`insecureSkipTLSVerify`、`service` map，`service.namespace` 使用混合大小写值，实际执行 `helm template`；断言 APIServiceSpec 与 ServiceReference 按官方字段顺序输出且 namespace 归一化为小写。
- [x] V3 `/tmp/sd-kube-chart/` `service` 字符串简写：覆盖仅 `name`、`name` + `namespace`、`name` + `namespace` + `port` 以及逗号、空格和混合分隔，并覆盖空字符串；实际执行 `helm template`；断言各场景输出正确、空字符串不输出且与等价 map 一致。
- [x] V4 `/tmp/sd-kube-chart/` 关键失败输入：覆盖缺失 `spec`、缺失任一必填 spec 字段、`versionPriority` 为 0/负数/非整数、`service` 非法字符串、空 map、`service` 为 map/string 之外类型、`port` 越界、`name` 缺失；断言 `helm template` 失败并包含对应字段信息。
- [x] V5 `/tmp/sd-kube-chart/` ServiceReference 名称与命名空间：验证 `name` 非 RFC1035 失败、`namespace` 非 RFC1123 失败、`namespace` 缺失不输出 `default`；断言 `helm template` 结果符合预期。
