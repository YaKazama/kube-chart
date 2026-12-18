---
change-id: fix-base-render-layer
updated_at: "2026-12-18T06:13:42Z"
---

# 修正 base.render 模板分层归属

## 目标

- 修正 `base.render` 位于 `templates/base/_render.tpl` 与[helm-templates.md](../../rules/helm-templates.md)「分层与依赖」条款的冲突：`base` 只能依赖自身且公共模板只处理数据，不渲染结果。
- 使 `base.render` 的物理位置与命名空间符合其「父 Chart 跨目录调度入口」的实际职责。

## 需求

- 将 `base.render` 迁移到 `templates/_render.tpl`，define 名称改为 `chart.render`。
- 失败信息前缀同步改为 `[chart.render]`。
- 删除旧名称 `base.render`，不保留兼容别名。
- 同步更新 [examples/README.md](../../examples/README.md) 中的名称、示例与失败前缀说明。
- 修订 [helm-templates.md](../../rules/helm-templates.md)，补充 `templates/` 根目录模板的 `chart.<能力>` 命名空间与依赖边界（可调用平级目录，不被 `base` 调用）。

## 期望输入格式

<!-- 只填写用户明确指定的本次特殊限制。 -->

## 约束

- 仅使用 Helm 内置函数、Go Template、Sprig 与 Helm 特有函数。
- `base.render` 属已发布调用契约，改为 `chart.render` 后不保留旧名或复用为其他语义。

## 非目标

- 不改变 `chart.render` 的入参、`.Context` 注入语义与其余失败边界。
- 不回写已归档 change `2026-12-18-base-render` 的路径引用，归档保持只读。

## 验收

- `templates/_render.tpl` 中存在 `chart.render` 模板，`templates/base/_render.tpl` 不再存在。
- 失败信息前缀为 `[chart.render]`，现有调用方式与失败边界保持不变。
- [examples/README.md](../../examples/README.md) 与 [helm-templates.md](../../rules/helm-templates.md) 已按上述需求更新。

## 开放问题

- 无
