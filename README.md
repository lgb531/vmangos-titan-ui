# TitanUI

TitanUI 是面向 World of Warcraft 1.12 / 5875 客户端的现代化界面插件。当前主要服务于 vmangos-titan 相关测试环境，包含动作条、单位框架、小地图、增益/减益、背包、聊天、施法条、商人价格与调试工具等模块。

## 目录结构

```text
TitanUI/                  正式插件源码目录
  TitanUI.toc             插件入口文件
  Core/                   核心、配置、RPC、诊断
  Data/                   静态数据与价格/图标映射
  UI/                     各界面模块
  media/                  插件自带贴图资源
tools/                    本地开发与发布辅助脚本
```

## 分支约定

- `main`：正式源码分支，用于稳定整理和发布。
- `test`：本机测试分支，用于临时 UI 调整和游戏内验证。

测试分支部署到客户端时，插件目录会叫 `TitanUI-test`，这样可以和正式发布版 `TitanUI` 分开启用/禁用。

## 本机测试

在任意分支上执行：

```bash
tools/deploy-test-addon.sh
```

默认会把当前分支的 `TitanUI/` 复制到：

```text
/Volumes/Mac SSD/Games/World of Warcraft/Interface/AddOns/TitanUI-test
```

脚本会自动处理：

- `TitanUI.toc` -> `TitanUI-test.toc`
- TOC 标题和版本元数据中的插件名
- `Core/Titan_Core.lua` 里的 `addonName`
- Lua 中 `Interface\\AddOns\\TitanUI` 媒体路径

如果客户端路径不同，可以设置：

```bash
WOW_DIR="/path/to/World of Warcraft" tools/deploy-test-addon.sh
```

## MPQ 发布

生成正式 `TitanUI` 插件 staging：

```bash
tools/stage-mpq-addon.sh
```

默认输出到：

```text
output/titanui-mpq-addon/Interface/AddOns/TitanUI
```

该目录用于合入客户端滚动补丁包，例如 `patch-3.MPQ`。正式发布版目录名保持 `TitanUI`，测试版目录名才是 `TitanUI-test`。

## 注意事项

- `TitanUI` 和 `TitanUI-test` 都使用同一套内部 Lua 全局对象与框体名前缀，游戏内不要同时启用两者。
- 如果在游戏里看不到测试改动，先确认插件列表启用的是 `TitanUI-test`，并执行 `/reload` 或重新进入角色。
- 静态数据脚本默认写入 `TitanUI/Data/`，更新后需要重新部署或重新打包。
