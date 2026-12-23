# Peridot Battery Limit Overdrive

适用于 Redmi Turbo 3（peridot）的 KernelSU 电池容量限制调整模块。通过开机时临时挂载 OS3.0.5.0 的 ADSP 与 ADSP DTB 固件，让系统使用替换版固件。模块不刷写固件分区。

## 适用范围

- 仅适用于 Redmi Turbo 3（peridot）及 HyperOS 3.0.6 及以上版本，包括 HyperOS 4.x，并非 HyperOS 4.0 专属。
- 其他机型不可使用。安装时会强制校验 `ro.product.device`，不是 `peridot` 将直接中止安装。
- 不强制校验 HyperOS 版本或系统指纹。原厂 ADSP 摘要不匹配时，模块会跳过挂载。
- 测试机用户已确认可用容量限制有所放宽。没有受控的容量增量、长期温升或寿命测试数据。模块不能恢复电池的物理损耗。
- 跨版本固件可能影响充电、音频和启动稳定性。保留原厂恢复途径。出现异常发热、充电异常或反复重启时停止使用并回退。

## 安装与回退

1. 从 [Releases](https://github.com/SuzukiNatsume/Peridot-Battery-Limit-Overdrive/releases/latest) 下载带版本号的模块 ZIP，核对 SHA-256。GitHub 自动生成的 Source code 压缩包缺少固件。
2. 在 KernelSU 管理器中安装并重启。安装重启后自动生效，无需执行 Action 或任何命令。旧版本可直接升级，模块 ID 保持不变。不要同时使用其他 ADSP 替换模块。
3. 需要回退时禁用或卸载本模块并重启。

## 如何判断结果

模块不再提供 Action 入口。每次开机自动运行的结果保存在模块目录的 `last-boot.txt` 中。

| 输出 | 含义 |
| --- | --- |
| SKIPPED | 机型、原厂摘要、加载时机或其他检查未通过，查看具体提示 |
| MOUNTED | 替换目录已挂载，头文件校验通过 |

## 构建

在 Python 3.10 或更高版本中执行 `python build.py /path/to/adsp-files`。输入目录应包含与 replacement.sha256 匹配的 58 个文件。脚本会校验输入和输出。仓库仅保存模块脚本及摘要清单，固件随 Release 安装包提供。第三方固件权利归原权利人所有。
