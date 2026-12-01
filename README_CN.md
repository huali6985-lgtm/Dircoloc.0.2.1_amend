# DirColoc 0.2.0 双语桌面版

本项目基于用户提供的 DirColoc 0.1.1 源码包构建，保留核心 `dircoloc_abf()` 统计实现，增加 Shiny 图形界面和 Electron 桌面窗口。

## 功能
- 中文/英文界面
- 导入两个 GWAS CSV/TSV 文件并映射 SNP、beta、SE、EA、OA
- SNP 匹配和保守等位基因协调：等位基因一致则保留，EA/OA 互换则翻转 beta2；排除 A/T、C/G 链不确定位点
- 自定义 prior_sd1、prior_sd2、p1、p2、p12、方向阈值和共享阈值
- 运行 DirColoc，并将 H4C + H4D 合并展示传统五假设比较视图
- 查看效应散点图、SNP 后验权重图、SNP 结果表和数学 QC
- 导出区域 CSV、SNP CSV、TXT 报告和 PDF 图

## 运行要求
- R >= 4.1
- Node.js LTS / npm（Electron 桌面窗口）
- Windows 10/11 或带图形桌面的 Linux

## Windows
1. 安装 R，并确保 `Rscript.exe` 在 PATH 中。
2. 安装 Node.js LTS。
3. 运行 `desktop/setup_windows.bat`。
4. 运行 `desktop/run_windows.bat`。

## Linux
```bash
./desktop/setup_linux.sh
./desktop/run_linux.sh
```

## 重要限制
- 输入 beta 必须对应已协调的效应等位基因。提供 EA/OA 时，程序按一致/互换关系协调；不提供时必须明确确认数据已协调。
- 当前不根据等位基因频率推断链方向。
- 模型沿用 0.1.1 假设：两个性状边际效应后验独立，且每个性状每个区域最多一个因果变异。
- 本版本提供单区域分析；多区域批量编排、LD 感知精细定位尚未实现。
- GUI 中的 coloc 对照是将 DirColoc 的 H4C 与 H4D 合并为 H4 的五假设展示，不是调用独立 `coloc` 包进行第二套独立计算。

本交付为可构建的桌面应用源码项目，当前环境未编译或签名 Windows 安装程序/Linux AppImage。请按上述步骤在目标机器构建。
