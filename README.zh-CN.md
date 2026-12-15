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

## 许可证

本框架及全部五个 Skill 统一采用 [MIT License](LICENSE)。再分发副本或实质性部分时须保留版权和许可声明。第三方工具及依赖遵循各自的许可条款。自行添加的资料和笔记由使用者负责管理授权。
