# APIService 点号名称与标签校验任务

## 实施

- [x] T1 `templates/base/_env.tpl`：在 `RFC` 段新增 `LABEL_VALUE` 常量，并把 `APISERVICE` 替换为强制点号版本；对应 `Decision: 标签值正则常量`、`Decision: APIService 名称正则收窄`。
- [x] T2 `templates/base/_k8s.tpl`：在 `base.name` 的 mode 分派新增 `label` 模式（读取 `RFC.LABEL_VALUE`，不匹配时返回空串），并在 `base.labels` 中移除 `justNameLabel` 分支的直接写入与末尾兜底名称调用，改为标签集合判空后单次委托 `base.name` 的 `label` 模式，按返回的空串或非空值决定省略或写入 `name` 标签；同步 `base.name` 与 `base.labels` 契约注释，`base.rfc` 保持不变；对应 `Decision: label 模式以空串表达不匹配`、`Decision: 默认 name 标签单次派生`、`Decision: 不引入名称模式控制键`、`Decision: APIService 名称正则收窄`。
- [x] T3 `examples/APIService.yaml`、`examples/Deployment.yaml`、`examples/DaemonSet.yaml`、`examples/ReplicaSet.yaml`、`examples/StatefulSet.yaml`：删除 `examples/APIService.yaml` 中「名称含 `.` 时必须提供 labels」的旧约束并改为描述名称点号要求与标签省略行为；五个文件的 `labels` 说明改为回退为派生 name 标签且名称不满足标签值规则时不输出；对应 `Decision: 稳定样例同步到当前行为`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小有效输入：`apiregistration.apiService` 名称为 `v1beta1.metrics.k8s.io`，实际执行 `helm template`；断言成功且同时输出 `metadata.name: "v1beta1.metrics.k8s.io"` 与 `labels.name: v1beta1.metrics.k8s.io`。
- [x] V2 `/tmp/sd-kube-chart/` 标签路径矩阵：63 字符与 64 字符 APIService 名称、66 字符 APIService 名称、核心组名称 `v1.`、`labels: {}`、`justNameLabel=true`、`helmLabels=true`、显式合法 `labels`，实际执行 `helm template`；断言 63 字符输出 `labels.name`，64 字符与 66 字符渲染成功且 `metadata` 不含 `labels` 键，`v1.` 经 `base.labels` 直接调用渲染成功且返回空字符串（`apiregistration.apiService` 无法覆盖该形态，`group` 为空时先被 `base.get` 必填校验中断），`labels: {}` 与 `justNameLabel=true` 输出 `labels.name`，仅 `helmLabels=true` 时只输出 Helm 标准标签，显式标签场景以用户标签为准。
- [x] V3 `/tmp/sd-kube-chart/` 名称失败输入：APIService 名称 `v1beta1`（无点号）、含下划线、某个点分段超过 63 字符，实际执行 `helm template`；断言失败且错误信息指向 `base.name` 的 `APISERVICE` 校验。
- [x] V4 `/tmp/sd-kube-chart/` 既有行为回归：`Deployment` 使用 RFC1035 合法名称、`base.rfc` 的 `1035`、`1123`、`1123sub`、`rbac` 四个模式合法与非法取值、`base.rfc` 以 `label` 作为 mode 时的行为，实际执行 `helm template`；断言四个模式结果与失败消息均与改造前一致，`label` 仍按未知 mode 中断且合法集合不含 `label`。
- [x] V5 `/tmp/sd-kube-chart/` 资源身份映射：`ClusterRole` 名称 `role:admin`、`1role`、`role.admin` 与 `_admin`，`Deployment` 名称 `my-app`；实际执行 `helm template`；断言 `role:admin` 渲染成功且无 `labels.name`，`1role` 与 `role.admin` 渲染成功且输出 `labels.name`，`_admin` 中断，`Deployment` 输出 `labels.name: my-app`。
- [x] V6 `/tmp/sd-kube-chart/` 名称标签值模式：`base.name` 的 `label` 模式对 `my-app`、`v1beta1.metrics.k8s.io`、`My-App`（标准化后合法）返回非空值，对 `v1.`、`role:admin`、64 字符值返回空串；另断言名称缺失或为空时仍按 `base.name` 既有规则中断；实际执行 `helm template`。
- [x] V7 `/tmp/sd-kube-chart/` 稳定样例一致性：以 `examples/APIService.yaml` 的等价具体值渲染 `apiregistration.apiService`，并按文件内容断言五个样例不含「必须提供 labels」与「回退为 name 标签」的旧措辞，实际执行 `helm template` 与文件检查。
