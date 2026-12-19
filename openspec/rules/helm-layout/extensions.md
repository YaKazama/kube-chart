# 扩展项目

`extensions/<Project>/` 使用项目正式名称，同一项目不得因大小写或别名不同而重复建目录。模板必须明确对应的 CRD API group 和 version。

| 目录 | 归属 | 默认模板名 |
|---|---|---|
| `extensions/<Project>/` | 项目资源 | `<小写项目>.<能力>` |
| `extensions/<Project>/Definitions/` | 项目内可跨资源复用的结构 | `<小写项目>.definitions.<能力>` |

## 项目专项规则

仅涉及 `extensions/gateway-api/` 时读取 [Gateway API](extensions/gateway-api.md)，其分组与模板命名遵循该项目规则。
