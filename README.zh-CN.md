# Obsidian 知识库框架

[English](README.md) · [简体中文](README.zh-CN.md)

面向长期学习、文献研究和工程项目的 Obsidian 知识库模板。每个重要判断都能回查来源，验证计划与实际结果分开记录，同一份详细分析只维护一处。

## 从一份资料开始

1. 在独立的私人目录中复制框架，用 Obsidian 打开该目录。公开仓库只保存通用框架。
2. 阅读 [AGENTS.md](AGENTS.md)。尚未分类的资料可暂存于 `inbox/`。将原件保存在 `raw/`，导入后逐份核对副本。
3. 原件清晰时可以直接阅读。扫描件或复杂排版资料可单独处理，确认来源后再把可读副本导入 `derived/`。无需强制转换全部资料。
4. 选择合适的[页面模板](docs/architecture.md#page-and-template-guide)，只写证据能够支持的内容。通过[总索引](wiki/index.md)或可达的分区索引链接页面，成功写入后追加[维护日志](wiki/log.md)。

公开框架默认忽略实际资料和普通笔记。总索引和日志仍由 Git 跟踪，分享前请核对[发布边界](docs/publishing.md)。如需对私人笔记进行版本管理，请在私人副本中另行调整忽略规则。

## 四个内容分区

| Wiki 目录 | 页面职责 |
| --- | --- |
| `01-learning/` 学习笔记 | 可复用的解释、方法、推导与局部疑问 |
| `02-projects/` 实验项目 | 项目决策、准备工作、实际运行结果及失败诊断 |
| `03-literature/` 文献 | 每篇论文或每件专利申请维护一篇主笔记，记录实际阅读范围 |
| `04-synthesis/` 综合 | 跨来源比较、可比条件、分歧和结论边界 |

设计阶段即可建立项目笔记。实际执行后才能形成实验记录，简短结果可留在主笔记，独立记录通过链接关联。仅在明确要求时形成综合页。已有知识库可继续使用原有目录和命名。[架构与迁移指南](docs/architecture.md)提供了完整示例及原九分区映射。

## 可选 Wiki 浏览视图

在**独立的私人练习副本**中启用 Obsidian 核心插件 **Bases（数据库）**，打开 [templates/wiki-browser.base](templates/wiki-browser.base)。把[虚构文献笔记](examples/tank-level-source.md)复制到 `wiki/03-literature/`，把[学习笔记](examples/tank-level-learning.md)复制到 `wiki/01-learning/`，分别切到 **Active literature** 和 **Learning**。每篇示例应在对应视图出现一次，模板和留在 `examples/` 下的原件不会混入。无需向正式库导入演示内容。

视图使用框架现有目录。可选文本属性 `preview` 写速览，可选列表属性 `keywords` 单列关键词；没有这两项的旧笔记仍然显示，相应单元格留空。文献目录中的笔记可设复选属性 `archived: true` 进入 **Archived literature**；已在 `archive/` 下且类型为 `source-note` 的文献也会进入该视图。视图不移动文件，不设置阅读阶段，也不构成写入授权。自定义目录的用户在私人副本中调整筛选条件即可。不启用 Bases 时，仍可从 [Wiki 索引](wiki/index.md)浏览并照常 ingest。

## 可选 Codex Skills

知识库可以手工维护。`skills/` 用于分发，克隆仓库不会自动安装其中的 Skill。按需复制完整的 Skill 子目录，选择一个 [Codex 支持的安装位置](https://learn.chatgpt.com/docs/build-skills)。

| 范围 | 目标目录示例 |
| --- | --- |
| 当前用户 | `$HOME/.agents/skills/obsidian-raw-import/` |
| 单个仓库 | `<repository>/.agents/skills/obsidian-raw-import/` |

复制前检查已有版本，避免在两处重复安装同名 Skill。需要模型包校验时，将相关 Skill 安装在同一父目录下。各 Skill 的命令相对于自身目录执行。本框架默认通过 Git 忽略本地 `.agents/` 配置。

| 核心 Skill | 用途 |
| --- | --- |
| [obsidian-raw-import](skills/obsidian-raw-import/SKILL.md) | 制定原件导入计划，核对文件长度及 SHA-256 |
| [obsidian-derived-import](skills/obsidian-derived-import/SKILL.md) | 匹配来源并校验已复制的派生资料文件树 |
| [obsidian-ingest-to-wiki](skills/obsidian-ingest-to-wiki/SKILL.md) | 按资料类型阅读，确认具体修改并验证写入边界 |
| [obsidian-vault-lint](skills/obsidian-vault-lint/SKILL.md) | 检查指定页面或全库，另行确认并验证修复 |

例如，可以提出“使用 $obsidian-ingest-to-wiki 阅读选中的论文，给出现有主笔记的增量更新计划，暂不写入”。网页剪藏可以入库，目前尚无专用的知识整理流程。

### 可选 Simulink 专业扩展

[obsidian-simulink-extract](skills/obsidian-simulink-extract/SKILL.md) 指导将静态提取结果写入库外暂存目录，提供加载前检查、源文件保护及[共享模型包校验器](skills/obsidian-simulink-extract/references/simulink-package-v1.md)。读取模型内部结构需要具备 MATLAB/Simulink 能力的环境。实际仿真需另行确认具体工况。模型包完整不能证明模型运行成功。

| 操作 | 依赖 |
| --- | --- |
| 核心脚本和 Wiki 扫描 | 使用 PowerShell。完整流程建议采用 Windows 与 PowerShell 7.5 及以上版本。普通资料处理无需 Python 或 MATLAB。 |
| 已声明的 Simulink 包导入、阅读和扫描 | 同级安装的专业扩展、Python 3，以及 `python -I -B` 能导入的 PyYAML。仅校验模型包无需启动 MATLAB。 |
| 模型源文件保护 | 源文件验证脚本要求 PowerShell 7.5 及以上版本 |
| 全套自动化测试 | Windows、PowerShell 7.5 及以上版本、五个 Skill 及模型包校验依赖。部分测试还会调用可用的 Windows PowerShell。 |

缺少校验依赖时，暂停受影响的模型包导入，说明哪些判断尚未核实。Full 或 Simulink 扫描遇到已声明的模型包时会报告失败。普通资料导入和 Wiki 范围扫描仍可独立运行。尚未验证 macOS 和 Linux 兼容性。

处理模型包前，在运行脚本的同一终端检查当前 Python 解释器。

```powershell
python -I -B -c "import yaml; print(yaml.__version__)"
```

Python 的[隔离模式](https://docs.python.org/3/using/cmdline.html#cmdoption-I)会忽略用户级 site-packages。若导入失败，请激活已安装 PyYAML 的独立虚拟环境并重新检查。普通 Wiki 扫描可跳过此步骤。

### 只读检查

在仓库根目录打开 PowerShell，执行以下命令。检查私人库时，可将 `-VaultRoot` 指向相应的根目录。

```powershell
./skills/obsidian-vault-lint/scripts/scan-vault-structure.ps1 -VaultRoot . -Scope Wiki -Compact
```

分别查看 `scan_status` 和 `findings`。扫描完成仍可能存在缺陷。测试步骤见[本地验证指南](docs/publishing.md#verify-locally)。

## 可选配置：跨项目引用知识库

要在其他项目中复用已有笔记，可将下方规则追加到所用 Agent 的个人全局指令中。Codex 默认使用 `~/.codex/AGENTS.md`。如果设置了 `CODEX_HOME`，请使用该目录。目录中的非空 `AGENTS.override.md` 优先生效。详见 [Codex 官方指令指南](https://learn.chatgpt.com/docs/agent-configuration/agents-md)。

**仅在本机个人配置中**将 `<VAULT_ROOT>` 替换为私人知识库的绝对路径。Agent 仍需具备该目录的读取权限。只读查阅无需安装 Skill。

```markdown
## 跨项目参考知识库

本地知识库位于 `<VAULT_ROOT>`。

我明确要求参考知识库，或已有资料有望实质性帮助当前任务时，可以主动只读查阅。
典型场景包括延续已有研究、核对建模约定、参考同平台实现、复用实验工况和验证方法。

1. 先读库内 `AGENTS.md` 和 `wiki/index.md`，只打开相关页面，必要时按库内规则回查原始证据。
2. 实际采用笔记时说明出处和用途。公开交付物中不要包含私人路径或笔记内容。
3. 当前工程的版本、参数、实现及运行状态以当前文件和实际运行证据为准。
   如与历史记录冲突，先说明差异再判断能否复用。
4. 知识库不可访问或未找到有用资料时，基于现有证据继续处理。若影响结论，说明限制。
5. 任何知识库写入或维护均需另行授权，并遵循库内规则。
```

可通过[跨项目引用示例](docs/architecture.md#cross-project-reference)了解三层指令如何配合。

## 许可证

本框架及随附的五个 Skill 采用源码可见的 [MIT + NO CLAUDE 许可证（MITNC-1.0）](LICENSE)，标识为 `LicenseRef-MITNC-1.0`。它允许未被排除的主体商用，不是标准 MIT，也不是通用的非商业许可证。第 2 条列明了针对 Anthropic 的排除范围，并区分了独立用户为自身目的选择工具的情形。

再分发时保留完整许可文本；单独复制 Skill 目录时也须保留其中的 `LICENSE`。此次换证自 v0.3.0 系列起生效，已按 MIT 许可发布的旧版（包括 v0.2.0 以及其后换证前的提交）仍适用原许可。第三方工具和依赖保留各自的许可。使用者自己的资料与笔记不会自动采用框架许可证。见[上游许可原文](https://github.com/the-shop/mitnc/blob/c60939f/LICENSE)。
