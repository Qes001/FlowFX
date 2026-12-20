# FlowFX 参数名汉化（KK / KKS）

给 **Koikatsu（KK）** 和 **Koikatsu Sunshine（KKS）** 的 **MaterialEditor** 面板加中文名的 BepInEx 5 插件：
只翻译 **FlowFX 着色器**的参数行，其它 shader 的标签完全不受影响。

显示格式为 **「中文 (English)」**，例如：

```
主贴图 (MainTex)
流动光颜色 (Flow1Color)
流动坐标模式 (FlowCoordMode)
流动坐标缩放 (FlowCoordScale)
全局动画速度 (TimeScale)
```

## 为什么需要它

MaterialEditor 面板里每一行的标签，就是着色器 manifest 里写的 Property Name，也就是材质属性名（`"_" + Name`）。

而 KK / KKS 用的 Unity 5.6 着色器编译器**不接受中文标识符**，属性名只能写英文，所以 shader 侧没有别的办法写中文——只能在运行时改 UI 上显示出来的那串文字。

本插件就是做这件事：在运行时把已知的 FlowFX 参数名替换成中文，英文原名用括号保留，方便对照和对老教程/老预设。

## 安装

**前置条件**（缺一不可）：

1. 游戏已装 **BepInEx 5（x64）**；
2. 已装 **MaterialEditor**（`KK_MaterialEditor` 或 `KKS_MaterialEditor`）；
3. 已装配套的 **FlowFX 着色器** zipmod（否则面板里没有可翻译的参数行）。

**安装步骤**：

1. 把 DLL 放进 `BepInEx\plugins\` 下任意子目录（例如 `BepInEx\plugins\MUSE\`）：
   * KK → `KK_FlowFX_CN.dll`
   * KKS → `KKS_FlowFX_CN.dll`
   * 两个文件来自同一份源码，只是按对应游戏编译，**按游戏挑一个**即可，文件名仅用于区分。
2. 启动游戏，打开 MaterialEditor → 材质 → Shader 选 FlowFX，参数行应显示为 `主贴图 (MainTex)` 这种格式。
3. 想看是否装好：`BepInEx\LogOutput.log` 里应有 `[FlowFX-CN] 汉化补丁已生效，挂点数量: 2`。

**卸载**：删掉该 DLL 即可。插件没有配置文件，不改材质数据、不写存档，删了立刻恢复英文面板。

配套的着色器工程（shader 源码、manifest、参数说明）在上一层目录的 `KK_FlowFX/`。

## 实现方式

对 MaterialEditor 的标签属性 `LabelText` 打 Harmony 补丁，双向挂接：

| 挂点 | 类型 | 作用 |
|---|---|---|
| `set_LabelText(string)` | prefix | 在标签写入时改名（最可靠，从源头改） |
| `get_LabelText()` | postfix | 在标签读取时改名（兜底，覆盖补丁生效前已经建好的行） |

翻译表是源码里的一个 `Dictionary<string, string>`（当前 **87** 条，与 manifest 一一对应），按「英文属性名 → 中文名」精确匹配；匹配前会去掉可能存在的 `_` 前缀。翻译是幂等的——已经变成 `主贴图 (MainTex)` 的字符串不会被重复包裹。

插件版本 `1.1.1`，随 FlowFX `v1.2.1` 一起发布，已包含 `FlowCoordMode` / `FlowCoordScale` 的中文标签。

**只改显示用的标签文本**，不修改材质属性名、不修改材质数据、不修改序列化结果，也不会影响已保存的卡片和场景。

## 版本适配

MaterialEditor 在 5.0 做过一次大重构，标签所在的类型换了，插件会按版本自动选择挂点：

| 游戏 | MaterialEditor 版本 | 标签类型 |
|---|---|---|
| KK | 3.5 / 4.x | `MaterialEditorAPI.ItemInfo` |
| KK | 5.0+ | `MaterialEditorAPI.RowModel` |
| KKS | 3.7 / 3.12 | `MaterialEditorAPI.ItemInfo` |

几点说明：

- **ME 3.x / 4.x（含 KKS）**：标签在 `ItemInfo` 构造函数中写入，显示端在 `ListEntry.SetItem` 里读取，两个挂点都能命中。
- **ME 5.0**：`LabelText` 只在抽象基类 `RowModel` 上声明（属性访问器是 `internal`），十几个行模型子类都通过构造函数 `RowModel(RowItemType, string label)` 走同一份 setter，所以挂基类即可覆盖全部行；标签来源是 `MaterialEditorPropertyDescriptor.DisplayName`，默认值就是属性名。
- 插件会扫描标签类型的**整个继承族**（子类若用 `new` 隐藏属性也能覆盖），并对同一个方法去重，避免重复打过补丁。
- 找不到新类型时保留 `ItemInfo` 旧路径，反之亦然，因此同一份 DLL 可以直接在 KK / KKS 各版本下使用。

## 加载时机

- 插件 `Awake` 时先尝试安装；成功即结束。
- 若此时 MaterialEditor 尚未加载，则监听 `AppDomain.AssemblyLoad`，等名字包含 `MaterialEditor` 的程序集（`KK_MaterialEditor` / `KKS_MaterialEditor`）出现后再安装。
- 安装失败会打日志，不再静默失效：

```
[FlowFX-CN] 汉化补丁已生效，挂点数量: 2
[FlowFX-CN] 等待 MaterialEditor 加载…
[FlowFX-CN] 找到类型（…）但没挂上，MaterialEditor 版本可能不同
[FlowFX-CN] 挂接失败 Xxx.set_LabelText: …
```

## 翻译范围

覆盖 FlowFX 的各项参数，按功能分组：基础外观、卡通光照、标识发光、多层流动光、脉冲、星点/边缘辉光、渲染与全局控制。

没有列在表里的名字（包括其它 shader 的属性、MaterialEditor 自己的 UI 文案、渲染器行如 `Renderer` / `Enabled`）一律原样显示。

## 与其它汉化插件共存

有些整合包里已经装了专门汉化 MaterialEditor 的插件（例如 `KK_MaterialEditor_ZhNames`，它挂的是 `UnityEngine.UI.Text.set_text` 并按 `MaterialEditorZh.txt` 查表）。

两者可以共存：本插件输出的是 `中文 (English)` 这种带括号原文的整串，对方按整串查表，一般不会命中也不会二次包裹；如果对方把某个属性名漏翻了，会记录到它自己的 `unknown.txt`，可以拿来补充本项目的字典。

## 文件

```
FlowFXChineseLabels.cs   插件全部逻辑（翻译表 + 补丁安装）
build.ps1                本地构建脚本
out/                     构建产物（KK_FlowFX_CN.dll / KKS_FlowFX_CN.dll）
```

插件 GUID：`muse.flowfx.cn`，日志前缀 `[FlowFX-CN]`。
