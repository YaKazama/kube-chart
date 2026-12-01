# DaemonSetSpec 字段补全任务

## 实施

- [x] T1 `templates/base/_env.tpl`：在 `APPS` 下新增 `DAEMON_SET.UPDATE_STRATEGY` 常量，表达式与 `APPS.DEPLOYMENT.STRATEGY` 同构且 `type` 备选为 `rollingupdate|ondelete`；对应 `字符串简写常量`。
- [x] T2 `templates/api-resources/Apps/_RollingUpdateDaemonSet.tpl`：新建 `apps.rollingUpdateDaemonSet`，按 `maxSurge`、`maxUnavailable` 顺序完成取值校验、双零省略与 `base.field` 渲染；对应 `OnDelete 抑制与双零省略`。
- [x] T3 `templates/api-resources/Definitions/_DaemonSetUpdateStrategy.tpl`：新建 `definitions.daemonSetUpdateStrategy`，完成 `type` 枚举归一化、`OnDelete` 抑制与 `apps.rollingUpdateDaemonSet` 委托；对应 `OnDelete 抑制与双零省略`、`子模板命名与依赖方向`。
- [x] T4 `templates/api-resources/Apps/_DaemonSetSpec.tpl`：按官方顺序插入 `minReadySeconds`、`revisionHistoryLimit` 整数块（保留显式 `0`）与 `updateStrategy` 形态分派块，并更新整体契约注释；对应 `整数字段保留显式 0`、`updateStrategy 形态分派`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小 Chart：只提供 `selector` 与 `template` 调用 `apps.daemonSet`，输出只含 `selector`、`template` 且顺序正确。
- [x] V2 `/tmp/sd-kube-chart/` 最小 Chart：提供 `minReadySeconds: 0`、`revisionHistoryLimit: 0` 与整数字符串，确认渲染 `0` 与对应整数；负数、原生 `2147483648`、`values.yaml` 来源 `1000000` 中断，`values.yaml` 来源 `999999` 与原生 `2147483647` 正常渲染。
- [x] V3 `/tmp/sd-kube-chart/` 最小 Chart：`updateStrategy` 以 map 传入，覆盖 `type` 归一化、`OnDelete` 抑制、`rollingUpdate` 空内容与双零省略、单零保留。
- [x] V4 `/tmp/sd-kube-chart/` 最小 Chart：`updateStrategy` 以字符串简写传入，覆盖空格与逗号分隔、`""` 与 `''` 占位、`OnDelete 1` 抑制与大小写不敏感。
- [x] V5 `/tmp/sd-kube-chart/` 最小 Chart：非法输入中断，覆盖 `1 30%`、`RollingUpdate:1`、`RollingUpdate 1 30% 5`、非 map `rollingUpdate`、`maxUnavailable: "101%"`，确认失败前缀。
- [x] V6 `/tmp/sd-kube-chart/` 最小 Chart：加载本 change 的真实四个模板与 `_env.tpl`，不使用同名 fixture，确认真实调用链输出与失败边界。
