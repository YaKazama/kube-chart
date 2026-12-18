# 统一 Ingress 后端简写任务

## 实施

- [x] T1 `templates/base/_env.tpl` 更新 `K8S.INGRESS_BACKEND` 和 `K8S.INGRESS_RULE` 及注释，分别按设计捕获五个后端字段和三个规则字段。
- [x] T2 `templates/api-resources/Networking/_IngressSpec.tpl` 更新 `networking.ingressSpec.backend` 和默认后端字符串入口及对应注释、示例。移除旧关键字和路径捕获处理，统一资源、名称与端口归一化，保留原生对象分支。
- [x] T3 `templates/api-resources/Networking/_IngressSpec.tpl` 更新 `networking.ingressSpec.rule` 及契约注释，保留路径行为，改用共用后端模板并检查 YAML 解析错误，删除重复的后端构造逻辑。
- [x] T4 `examples/Ingress.yaml` 替换默认后端旧简写说明与示例，覆盖两种后端、可选组名与端口写法。
- [x] T5 `examples/README.md` 同步 Ingress 默认后端格式与归一化说明，将 TLS 的既有分隔符说明独立保留。

## 验证

- [x] V1 `/tmp/sd-kube-chart/perf-ingress-default-backend/` 按验证设计创建最小 application Chart，使用真实模板和依赖执行 `helm template`。最小输入成功，四组双入口后端对象均相等，字段及类型符合规格。
- [x] V2 在同一真实依赖 Chart 逐例执行 `helm template`，核对验证设计 V2 的空白、路径、枚举、原生形态和 TLS 回归输出。
- [x] V3 在同一真实依赖 Chart 逐例执行 `helm template`，覆盖验证设计 V3 的全部失败场景，确认每例在预期校验处中断。
