# DirColoc 0.2.1 — 本地 Windows 自动构建说明（无需 GitHub）

## 这是什么
`BUILD_DIRCOLOC_WINDOWS.bat` 是本地一键构建入口。双击后，它会检查构建电脑是否已安装 R 和 Node.js，然后自动调用项目内的构建脚本。用户不需要手动打开 PowerShell 或输入命令，也不需要上传 GitHub。

## 构建电脑需要什么
本地构建电脑需要：
- Windows 10/11 x64
- 64 位 R（用于把 R 运行环境和 R 包依赖一起打入最终安装程序）
- Node.js LTS（含 npm，用于构建 Electron 桌面外壳）
- 首次构建时可访问 CRAN 和 npm registry 下载依赖

如果电脑尚未安装 R：
https://cran.r-project.org/bin/windows/base/

如果电脑尚未安装 Node.js LTS：
https://nodejs.org/

安装完成后重新双击 `BUILD_DIRCOLOC_WINDOWS.bat`。

## 一键构建
1. 解压整个 `DirColoc_0.2.1` 项目文件夹。
2. 在 Windows 10/11 x64 上双击 `BUILD_DIRCOLOC_WINDOWS.bat`。
3. 等待依赖安装和 Electron 打包完成。
4. 成功后会自动打开 `desktop\\dist` 文件夹。
5. 预期安装文件名：
   `DirColoc-Setup-0.2.1-x64.exe`

## 最终用户如何安装
把生成的 EXE 复制给专利公司或其他实验室。对方双击安装即可。最终安装包将内置 R 运行时及私有 R 包库，最终用户不需要单独安装 R、RStudio、Node.js 或 GitHub。

## 重要区别
- 构建电脑：需要 R 和 Node.js，因其要完成打包工作。
- 最终用户电脑：不需要 R 或 Node.js，前提是构建脚本成功打入运行时，并通过干净 Windows 电脑测试。
- GitHub：完全可选；本地构建不需要上传任何源码。

## 构建后必须进行的验收
在一台未安装 R、RStudio、Node.js 的 Windows 10/11 x64 电脑上安装并测试：
1. 启动 DirColoc。
2. 导入两份小型 GWAS CSV。
3. 验证 SNP 匹配及等位基因协调。
4. 运行 DirColoc。
5. 检查 PP.H4、PP.H4C、PP.H4D。
6. 检查 QC。
7. 导出 CSV、TXT 和 PDF。

## 当前交付状态
本项目包含本地一键构建入口和构建脚本，但此对话运行环境不是 Windows，不能在这里实际执行 Windows 编译，也不能声称已经生成或验证了 EXE。必须在 Windows 构建电脑上双击 BAT 完成首次构建。
