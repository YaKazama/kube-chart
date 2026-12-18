# 重构 Ingress rules 字符串简写任务

## 实施

- [x] T1 `templates/base/_env.tpl`：在 `K8S` 下新增 `INGRESS_RULE` 正则常量及注释，覆盖资源与服务两种条目形式、大小写不敏感与捕获组；对应 `Decision: rules 条目专用正则`。
- [x] T2 `templates/api-resources/Networking/_IngressSpec.tpl`：更新 `networking.ingressSpec.rule` 及契约注释，使用 `K8S.INGRESS_RULE`。保留 `kind`、`path` 及聚合时的 `host`。仅对提供的 `apiGroup`、资源名、服务名和端口名转小写，省略空组名，区分数字与命名端口，按枚举归一 `pathType`，省略时写入 `Prefix`。对应 `Decision: 条目解析与归一化边界`、`Decision: 既有规则形态与下游委托保持`。
- [x] T3 `examples/Ingress.yaml`：更新 `rules` 对象写法注释与示例为新条目格式及 `host` 原样保留的归一化说明；对应 `Decision: 示例与说明更新`。
- [x] T4 `examples/README.md`：在 `networking.ingress` 的 `rules` 说明中保留两种新格式及 `kind`、`path`、`host` 原样保留的说明，移除旧 rules 语法示意，保留 `defaultBackend` 的关键字写法。对应 `Decision: 示例与说明更新`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/perf-ingress-rules/`：创建最小 application Chart，加载真实 `base.env`、`_IngressSpec.tpl` 及必要依赖，执行 `helm template perf-ingress-rules /tmp/sd-kube-chart/perf-ingress-rules`。按验证设计核对最小及较完整场景，断言 `ConfigMap`、`HTTPBackend`、`/API` 和 `host` 原样保留，省略组名时不输出 `apiGroup`，检查默认值、三种枚举、名称与端口类型、箭头空白边界、多路径聚合及原生数组、`defaultBackend`、`tls` 回归。
- [x] V2 在 V1 的最小 Chart 中使用相同真实依赖，逐例执行 `helm template perf-ingress-rules /tmp/sd-kube-chart/perf-ingress-rules`。旧格式、缺段或多余段、分隔符缺失或违规空白、非法路径或枚举、空对象、host 值为空数组或非数组、非字符串元素和大写 host 均应中断并报错。
