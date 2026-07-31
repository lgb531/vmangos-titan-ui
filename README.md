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

## 存放方式

TitanUI 已从 VMangos 主项目拆分为独立插件仓库，后续 UI 源码只放在本仓库：

```text
TitanUI/
```

VMangos 主项目不再保存 UI 源码副本，也不要重新创建以下目录：

```text
client/TTRL
client/TitanUI
output/ttrl-mpq-addon
```

实际使用时分四层：

- 源码层：本仓库的 `TitanUI/`，插件名固定为 `TitanUI`。
- 测试层：执行 `tools/deploy-test-addon.sh` 后复制到客户端 `Interface/AddOns/TitanUI-test`，用于本机 AddOns 测试。
- MPQ 主体层：执行 `tools/stage-mpq-addon.sh` 后生成 `output/titanui-mpq-addon/Interface/AddOns/TitanUI`，再合入客户端滚动补丁 `patch-4.MPQ`。
- 物理入口层：正式客户端的 `Interface/AddOns/TitanUI/` 只放一个极小的 `TitanUI.toc`，用于让客户端插件列表发现并启用正式版；Lua 和贴图主体仍由 `patch-4.MPQ` 提供。

客户端补丁包约定：

- `patch-3.MPQ`：基础资源包，放不常修改的大型稳定资源。
- `patch-4.MPQ`：滚动更新包，放 TitanUI、完整 DBC、小图标和少量经常更新的界面资源。

所以 TitanUI 正式发布时只合入 `patch-4.MPQ`，不要合入 `patch-3.MPQ`；本机调 UI 时只部署 `TitanUI-test`，不要把测试目录复制回主项目。

## 本机测试

在任意分支上执行：

```bash
tools/deploy-test-addon.sh
```

默认会把当前分支的 `TitanUI/` 复制到：

```text
<客户端根目录>/Interface/AddOns/TitanUI-test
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

该目录用于合入客户端滚动补丁包 `patch-4.MPQ`。正式发布版目录名保持 `TitanUI`，测试版目录名才是 `TitanUI-test`。

为了让 1.12 客户端发现 MPQ 里的正式插件，正式客户端还需要保留一个物理 TOC 入口：

```text
<客户端根目录>/Interface/AddOns/TitanUI/TitanUI.toc
```

这个物理目录只放 `TitanUI.toc`，不要复制 `Core/`、`Data/`、`UI/`、`media/`。首次准备客户端时可以从源码目录复制：

```bash
mkdir -p "<客户端根目录>/Interface/AddOns/TitanUI"
cp TitanUI/TitanUI.toc "<客户端根目录>/Interface/AddOns/TitanUI/TitanUI.toc"
```

角色启用清单也需要启用正式插件：

```text
TitanUI: enabled
TitanUI-test: disabled
```

## 注意事项

- `TitanUI` 和 `TitanUI-test` 都使用同一套内部 Lua 全局对象与框体名前缀，游戏内不要同时启用两者。
- 如果在游戏里看不到测试改动，先确认插件列表启用的是 `TitanUI-test`，并执行 `/reload` 或重新进入角色。
- 如果正式版已合入 `patch-4.MPQ` 但游戏内没有加载，检查角色的 `WTF/Account/<账号>/<服务器>/<角色>/AddOns.txt`，需要有 `TitanUI: enabled`。
- 静态数据脚本默认写入 `TitanUI/Data/`，更新后需要重新部署或重新打包。
