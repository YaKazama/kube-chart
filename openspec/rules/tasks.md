# 任务规则

## 任务权威

- `tasks.md` 是当前 change 的实施顺序和验证工作的唯一来源，只把 design 转换为可执行步骤，不创建新的行为、设计选择、依赖或文件边界。
- task 文本与 checkbox 的创建、同步和回写授权遵循 [`change-documents.md`](change-documents.md)；`tasks.md` 缺失只表示没有任务进度载体。

## tasks.md 结构

```markdown
# <变更名称>任务

## 实施

- [ ] T1 `<write boundary 路径>`：<精确实施结果>。

## 验证

- [ ] V1 `<验证边界>`：<实际命令或场景及预期结果>。
```

## 任务闭包

- `tasks.md` 存在时，每项 write operation 至少映射到一个实施 task；read boundary 不得产生修改任务。
- 每项实施 task 必须以 design 中唯一的 write boundary 文件路径开头，改动落在其 writable scope 内；不得使用目录、glob、候选路径或自然语言文件占位符。
- task 按依赖顺序排列；共享常量或基础能力的写入先于消费者，消费者实现先于对应验证。
- 每项验证设计至少映射到一个验证 task，明确真实依赖或 `/tmp/sd-kube-chart/` fixture 边界；验证 task 可按场景组概述并引用对应 Requirement 或验证设计，不必逐项复述输入矩阵，但必须给出实际命令或场景、预期结果和 fixture 边界；不得把轻量验证表述为完整发布检查。
- `/opsx:code` 勾选实施 task 必须有已生成的代码结果；`/opsx:verify` 勾选验证 task 必须在 `/tmp/sd-kube-chart/` 下当前 change 的最小 application Chart 中实际执行对应 `helm template` 场景并取得预期结果。失败、跳过、未覆盖或仅推断完成不得勾选。
- 全部 task 勾选只表示任务具有当前证据，不替代 `/opsx:archive` 的轻量核对或 `/opsx:ck:publish` 的发布检查。
