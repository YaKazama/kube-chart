# rbac 组合资源组模板任务

## 实施

- [x] T1 `templates/api-resources/Rbac/_RbacGroup.tpl`：新建文件，添加 `rbac.rbacGroup.compose`、`rbac.rbacNsd`、`rbac.rbacCluster` 及紧邻的中文整体契约注释，实现输入隔离、跨资源标识与 namespace 计算、roleRef/subjects 默认值、固定顺序 3 文档输出。

## 验证

- [x] V1 `/tmp/sd-kube-chart/rbac-rbac-groups`：构造最小 application Chart 装载当前变更模板与真实依赖，执行 `/opt/homebrew/bin/helm template` 覆盖验证设计中的最小有效、较完整有效与关键失败场景，预期全部符合 spec；全部使用真实既有依赖，无 fixture。
