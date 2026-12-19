# 运行、构建与测试

本快照使用 **Godot 4.7.2 Standard（非.NET）**、GDScript和Compatibility渲染。已提供的程序是Windows x64版本；没有据此承诺其他平台兼容。

## 只想游玩

使用仓库Releases中发布的 `TouhouNumbers-P0.30.6-Windows-x64.zip`。解压后双击EXE，保持PCK、玩家说明与许可证同目录。GitHub的Source code下载项不含可执行程序。

## 从源码运行

1. 获取本仓库，保留 `touhou-exe/` 的完整目录结构。
2. 从[Godot官方4.7.2归档](https://godotengine.org/download/archive/4.7.2-stable/)下载Windows Standard版本。
3. 在Godot项目管理器导入 `touhou-exe/game/project.godot`；等待首次资源导入完成，按F6运行当前场景或F5运行项目（通常直接使用F5）。

无需安装Python包或在线游戏服务即可运行编辑器内的游戏。仓库包含当前运行素材、字体、Godot的导入设置与脚本UID；`.godot`缓存由本机重新生成。MP3/WAV制作母带、个人素材凭证和Steam提交材料不属于运行依赖。

## 静态检查与回归

自动化工具使用Python 3.10及以上标准库。以下命令在 `touhou-exe/` 下执行：

```powershell
python tools/verify_project.py --runtime-only
python tools/run_tests.py behavior-trace core-contracts routes --godot 'D:/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe'
```

将示例Godot路径换为自己下载的console程序。`--runtime-only`明确略过未公开的音频母带，仍检查运行素材哈希、静态代码依赖和规则指纹。作者完整工作区不加此参数时还会校验母带。

去掉三个套件名即可执行默认全部22组回归。真实渲染检查可用 `python tools/run_tests.py visual-runtime --gpu --godot '实际Godot路径'`。脚本会在干净工程上先导入资源，报告生成于 `verification/`，不提交Git。GPU／窗口测试应在可用桌面环境中顺序执行。测试通过不等于所有硬件流畅或真人通关率保证。

## Windows完整导出

可复现的发布脚本要求PowerShell 7，并固定使用下面的工具位置。将官方Windows编辑器ZIP和Standard导出模板下载后手动解压；`.tpz`可以作为ZIP打开。工具链不纳入仓库。

```text
touhou-exe/toolchain/godot-4.7.2/
  Godot_v4.7.2-stable_win64.exe
  Godot_v4.7.2-stable_win64_console.exe
  templates/
    windows_debug_x86_64.exe
    windows_release_x86_64.exe
```

这与 `game/export_presets.cfg` 中的相对模板路径一致。脚本锁定引擎版本 `4.7.2.stable.official.ed1daf0bf` 及release模板SHA256 `d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562`；不匹配会停止，不应为绕过验证任意删除检查。

在 `touhou-exe/` 中依次执行：

```powershell
python tools/verify_project.py --runtime-only
python tools/run_tests.py
python tools/render_docs.py
pwsh -File tools/build_current.ps1
python tools/package_current.py
```

产物为 `releases/current/` 和 `releases/current-Windows-x64.zip`。构建脚本检查PCK内容并进行原生启动验证；打包器只带游戏、玩家说明和许可证。报告在 `verification/build/`。不要使用 `-SkipSmoke` 后声称构建已通过完整启动验证。

编辑器的Export也可导出程序，但手动导出不会自动生成上述构建验证报告，不能直接代替严格打包流程。更新玩法或素材后应重新构建与测试，不能继续使用旧版本报告。

## 仓库与本地文件

根目录 `.gitignore`采用公开文件白名单。`toolchain/`、`releases/`、`verification/`、`source/`、`steam/`、`workstreams/`及编辑器缓存保留本地，不进入Git。`.gitattributes`禁用换行自动转换以保留此历史快照的素材校验字节；不要批量转码或改写资源文件。

本版单个运行资源无需Git LFS；新增大文件前按[GitHub文件限制](https://docs.github.com/en/repositories/working-with-files/managing-large-files/about-large-files-on-github)重新检查。EXE/PCK压缩包通过Releases分发，不提交到源码历史。
