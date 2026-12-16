# Peridot Battery Limit Overdrive

适用于 Redmi Turbo 3（peridot）的 KernelSU 电池容量限制调整模块。通过开机时临时挂载 OS3.0.5.0 的 ADSP 与 ADSP DTB 固件，让系统使用替换版固件。模块不刷写固件分区。

## 适用范围

- 仅匹配 Android 17、`Redmi/peridot/peridot`、`OS4.0.3.0.XNPCNXM` 正式版。安装前请核对完整版本。
- 测试机用户已确认可用容量限制有所放宽。没有受控的容量增量、长期温升或寿命测试数据。模块不能恢复电池的物理损耗。
- 跨版本固件可能影响充电、音频和启动稳定性。保留原厂恢复途径。出现异常发热、充电异常或反复重启时停止使用并回退。

## 安装与回退

1. 从 [Releases](https://github.com/SuzukiNatsume/Peridot-Battery-Limit-Overdrive/releases/latest) 下载带版本号的模块 ZIP，核对 SHA-256。GitHub 自动生成的 Source code 压缩包缺少固件。
2. 在 KernelSU 管理器中安装并重启。0.5 用户可直接升级，模块 ID 保持不变。不要同时使用其他 ADSP 替换模块。
3. 在模块页执行操作，查看本次启动的结果。需要回退时禁用或卸载本模块并重启。

## 如何判断结果

| 输出 | 含义 |
| --- | --- |
| SKIPPED | 机型、原厂摘要、加载时机或其他检查未通过，查看具体提示 |
| MOUNTED | 替换目录已挂载，头文件校验通过 |
| ADSP state: running | 查询时 ADSP 正在运行 |
| ueventd found replacement-only adsp.b25 | 加载器找到了替换版独有的分段 |

测试机禁用模块时也记录了 220 次直接读取拒绝和 55 次直接加载未找到文件。随后 ueventd 找到了全部 55 个文件。若出现类似记录，请结合回退加载计数和最终状态判断。挂载结果本身无法衡量容量变化。

## 构建

在 Python 3.10 或更高版本中执行 `python build.py /path/to/adsp-files`。输入目录应包含与 replacement.sha256 匹配的 58 个文件。脚本会校验输入和输出。仓库仅保存模块脚本及摘要清单，固件随 Release 安装包提供。第三方固件权利归原权利人所有。
