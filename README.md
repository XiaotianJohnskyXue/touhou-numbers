# 东方凑十录

![东方凑十录](touhou-exe/docs/media/cover.png)

把小时候的「碰数／碰手指」改成一场东方Project的数字异变：用鼠标拖动数字、经过四则运算，在符卡与弹幕的干扰下，让双手抵达目标。

这是 JohnskyX 的个人游戏作品归档，当前快照为 **TN-EXE-P0.30.6**。包含可运行的 Godot 工程、设计文档和制作记录摘要。项目采用简体中文，当前提供 Windows x64 版本；不再推进 Steam 上架。

> 本作为《东方Project》的非官方二次创作。原作角色与世界观属于上海アリス幻樂団／ZUN。

![真实游戏中的拖动运算](touhou-exe/docs/media/arithmetic.png)

## 玩法

从一方数字出发，拖过 `+ − × ÷`，落到另一方数字后松手，只改变落点。灵梦通常需要把两只手都凑到10；敌方角色有各自的目标数字。

- 减法一律大减小，除法一律大除小，必须整除且不能除0。
- 敌我各自读条，冷却中可暂存一条算式；新暂存会替换旧暂存。
- 使用BOMB应急，利用封存、分数与奖命推进六章正篇。
- EASY、NORMAL、HARD、LUNATIC四种难度，另有关卡练习和符卡练习。

完整操作见[玩家说明](touhou-exe/docs/PLAYER_GUIDE.md)。Esc暂停，F11切换全屏，点击推进对白，长按Ctrl快进。

## 六章关卡

|章节|主要机制|
|---|---|
|光明与黑暗|明暗交替、亮源借数、鼠标光团照亮黑雾|
|冰冻与烈火|冻结算符、过热加数、抓取飞冰熄灭火球|
|记忆与意识|瞄准记忆炮、操作接管、环绕算符与梦中数字|
|刹那与永恒|时停双操作、药物标记、划断压力线、飞行药瓶|
|境界与式神|画面边缘连接、方向反转、成对传送门、三人六手|
|生存与毁灭|四重分身、曲线弹幕、火鸟与激光、绕山运算和BONUS收币|

正篇共50阶段：25段非符、24张普通符卡和1张BONUS数符。Extra数据仍保留在工程中，本版没有公开游玩入口。

![梦中数字与环绕算符](touhou-exe/docs/media/dream.png)
![境界传送门](touhou-exe/docs/media/boundary.png)

## 游玩与源码运行

若本仓库已发布Release，在右侧Releases下载 `TouhouNumbers-P0.30.6-Windows-x64.zip`，完整解压后运行 `TouhouNumbers.exe`，不要移走同目录的 `TouhouNumbers.pck`。GitHub自动生成的Source code ZIP是工程源码，不是可直接运行的Windows游戏。

源码使用 **Godot 4.7.2 Standard／GDScript／Compatibility渲染器**。在Godot中导入 `touhou-exe/game/project.godot`，等待资源导入后按F5运行。自动化构建与检查还需Python 3.10+及PowerShell 7+，具体命令见[构建说明](touhou-exe/docs/BUILDING.md)。仅Windows x64具有当前导出与同机验证记录；不因此承诺其他系统、手柄或Steam Deck支持。

## 工程阅读

|目录|内容|
|---|---|
|touhou-exe/game/app|页面、暂停、音乐路由和展示时钟|
|touhou-exe/game/core|数式、角色策略、阶段状态、计分和奖命|
|touhou-exe/game/ui、game/vfx、game/audio|输入、界面、程序特效及声音播放|
|touhou-exe/game/content、game/data、game/assets|对白、角色与关卡素材|
|touhou-exe/game/tests|规则与界面的回归用例|
|touhou-exe/tools|资源核验、测试、构建和打包工具|
|touhou-exe/docs|玩家说明、设计和维护文档|

入口可从 `touhou-exe/game/app/main.gd`、`touhou-exe/game/core/tn_battle_service.gd` 和 `touhou-exe/game/core/tn_engine.gd` 读起。`tn_pXX` 是当前关卡数据构造链，数字后缀并不表示文件已废弃。

<details>
<summary>设计资料（包含完整剧情与关卡机制剧透）</summary>

- [完整玩法与关卡](touhou-exe/docs/CURRENT_DESIGN.md)
- [全部对白](touhou-exe/docs/DIALOGUE_SCRIPT.md)
- [计分设计](touhou-exe/docs/SCORE_DESIGN.md)
- [架构整理](touhou-exe/docs/ARCHITECTURE.md)
- [开发回顾](touhou-exe/docs/PROJECT_HISTORY.md)

</details>

## 制作与使用说明

本项目在设计、程序、对白和素材制作中使用了AI辅助。立绘与背景由OpenAI imagegen生成并筛选编辑；七首配乐使用Suno编曲；16个音效由项目程序合成。运行游戏时不调用生成式AI服务。

该仓库用于保留个人作品与实现过程。维护与更新不作固定排期；问题可按仓库开放情况提交Issue。源码公开不等于所有代码、角色、音乐和图片都可自由再利用；授权范围与第三方通知见[素材说明](touhou-exe/docs/ASSETS.md)和[CREDITS](touhou-exe/CREDITS.txt)。

分项授权现状见[LICENSE.md](LICENSE.md)，维护与反馈方式见[CONTRIBUTING.md](CONTRIBUTING.md)。
