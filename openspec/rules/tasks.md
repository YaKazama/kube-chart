# 任务规则

## 任务权威

- `tasks.md` 是当前 change 的实施顺序和验证工作的唯一来源，只把 design 转换为可执行步骤，不创建新的行为、设计选择、依赖或文件边界。
- task 文本只由 `/opsx:spec` 创建或校对，或由 `/opsx:sync` 按当前事实同步；`/opsx:code` 和 `/opsx:verify` 只能更新具有当前事实证据的 checkbox，`/opsx:verify` 发现问题时必须停止并回滚本次执行的全部 checkbox 变更。
- `tasks.md` 缺失不影响代码实施或 Helm 渲染验证，只表示没有任务进度载体；相关动作在报告中说明无法记录 checkbox。

## tasks.md 结构

```markdown
# <变更名称>任务

## 实施

- [ ] T1 `<write boundary 路径>`：<精确实施结果>；对应 `<Decision 或 Requirement 名称>`。

## 验证

- [ ] V1 `<验证边界>`：<实际命令或场景及预期结果>。
```

## 任务闭包

- `tasks.md` 存在时，每项 write operation 至少映射到一个实施 task；read boundary 不得产生修改任务。
- 每项实施 task 必须引用 design 中唯一的 write boundary 和 writable scope，不得使用目录、glob、候选路径或自然语言文件占位符。
- task 按依赖顺序排列；共享常量或基础能力的写入先于消费者，消费者实现先于对应验证。
- 每项验证设计至少映射到一个验证 task，明确真实依赖或 `/tmp/sd-kube-chart/` fixture 边界；不得把轻量验证表述为完整发布检查。
- `/opsx:code` 勾选实施 task 必须有已生成的代码结果和通过的明显静态检查；`/opsx:verify` 勾选验证 task 必须在 `/tmp/sd-kube-chart/` 新建的最小 application Chart 中实际执行对应 `helm template` 场景并取得预期结果。失败、跳过或仅推断完成不得勾选。
- 全部 task 勾选只表示任务具有当前证据，不替代 `/opsx:archive` 的轻量核对或 `/opsx:ck:publish` 的发布检查。
