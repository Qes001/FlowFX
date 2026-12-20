# FlowFX —— KK / KKS 动效着色器

一个给 **MaterialEditor** 用的可动画着色器，专门补足现有 shader 做不了的两类效果：

1. **衣服标识 / 贴花上叠加半透明流动光**（图案发光 + 流动光只覆盖在图案范围内）
2. **尾巴、饰品上从上到下循环推进的脉冲光带**（可带拖尾、可换轴向）

以及参考图那种「等离子流体 + 星点闪烁 + 边缘辉光」的整体观感。

> **先看 [`参数说明.md`](参数说明.md)** —— 87 个参数的中文名、取值范围、作用、怎么调，以及四套现成配方（含 UV 接缝飘带配方）。

---

## 1. FlowFX着色器

FlowFX 把这些通道补齐（全部为一个 shader 内的多个可独立开关的层）：

* 静态自发光层：`EmissiveMap × EmissiveColor × EmissivePower`
* 流动光层：程序化条纹或 Flow 贴图，双层反向滚动，可限制在 Emissive 遮罩内；`FlowCoordMode` 可选 UV 或物体空间投影，绕开 UV 接缝
* 脉冲层：沿 UV.y / UV.x / 物体 Y / 物体 Z / 径向 循环推进，带拖尾与软边
* 星点层：按哈希网格闪烁，坐标与流动层一致
* 边缘辉光层：Fresnel（法线突变处自动淡出，避免换角度出现接缝线）
* 卡通光照（Shade Color / Shift / Toony）+ 屏幕空间阴影，衣服上不会变成纯白板

---

## 2. 目录结构

```
KK_FlowFX/
├─ manifest.xml                          ← zipmod 清单（MaterialEditor 靠它注册 shader 与参数）
├─ build.ps1                             ← 一键：Unity 批处理打包 + 生成 zipmod
├─ abdata/chara/flowfx.unity3d           ← 打包产物（需要先用 Unity 生成）
└─ UnityProject/                         ← Unity 5.6.2f1 工程
   ├─ ProjectSettings/ProjectVersion.txt
   └─ Assets/
      ├─ Shaders/FlowFX.shader           ← 着色器源码
      └─ Editor/BuildFlowFX.cs           ← 菜单 FlowFX / Build Shader Bundle
```

---

## 3. 编译（唯一必须在你机器上做的一步）

Koikatsu 本体是 **Unity 5.6.2f1 / 64 位**，所以 shader 必须用 5.6.2f1 编译（KKS 用 2019.4 LTS，ShaderLab 语法一致）。SB3UGS 只能搬运/另存已编译的 Shader 资产，不能编译源码，所以这一步躲不开。

### 3.1 安装 Unity 5.6.2f1

> **本机已装好**：`E:\Unity\5.6.2f1\Editor\Unity.exe`（5.6.2f1，Personal 已激活）。下面的安装/激活步骤仅换机时参考。
> 安装包 `E:\Unity\setup\UnitySetup64-5.6.2f1.exe`（525 MB）确认无误后可以删掉。
> 直链：`https://download.unity3d.com/download_unity/a2913c821e27/Windows64EditorInstaller/UnitySetup64-5.6.2f1.exe`

1. 打开 Unity 官网 **Download Archive**（`unity.com/releases/editor/archive`）→ 选 `5.x` → **5.6.2f1** → 下载 **Unity Editor (64-bit)**（Windows 版约 1.2 GB）。
   * 国内直连 `unity.com` 会被跳到 `unity.cn`（那边只有团结引擎，没有 5.6.x），需要换网络/代理再进归档页。
   * 5.6 是整体安装包，Windows 目标默认就包含，**不需要**像 2019+ 那样勾选 *Windows Build Support* 模块。
2. 安装路径随意，装完记下 `Unity.exe`，默认在 `C:\Program Files\Unity\Editor\Unity.exe`。
3. **Unity Hub 装不了 5.6**（Hub 的安装列表从 2017.1 起）。所以：用官方 exe 安装，工程直接用 `Unity.exe -projectPath ...` 打开；Hub 里最多"Add"一个已有的工程。

### 3.2 激活（Personal 免费）

* 首次启动会弹登录框 → 用 Unity ID 登录 → 选 **Personal**。
* 在线激活失败时（老版本常见）用离线手动激活：
  ```powershell
  # 1) 生成 .alf
  & "C:\Program Files\Unity\Editor\Unity.exe" -quit -batchmode -createManualActivationFile -logFile -
  # 2) 打开 https://license.unity3d.com/manual 上传 Unity_v5.x.alf，下载 .ulf
  # 3) 导入 .ulf
  & "C:\Program Files\Unity\Editor\Unity.exe" -quit -batchmode -manualLicenseFile "C:\path\Unity_v5.x.ulf" -logFile -
  ```

### 3.3 打开工程

```powershell
& "E:\Unity\5.6.2f1\Editor\Unity.exe" -projectPath ".\UnityProject"
```
首次打开会生成 `Library/`（几分钟，别中断）。打开后 `Assets/Shaders/FlowFX.shader` 应能选中，Inspector 里看到 **87 个属性**，Console 无红色报错。

### 3.4 打包 bundle

菜单 **FlowFX → Build Shader Bundle**，脚本会：

1. 把 FlowFX 加进 *Project Settings → Graphics → Always Included Shaders*（防止变体被裁剪 → 进游戏变粉）；
2. 以 `StandaloneWindows64` 打 `shaders/flowfx.unity3d`；
3. 复制到 `KK_FlowFX/abdata/chara/flowfx.unity3d`。

Console 出现 `[FlowFX] 输出完成: ... (xxxxx bytes)` 即成功。

### 3.5 用 SB3UGS 验证产物（不用开游戏）

```
LoadPlugin("E:\game\GDAkk\Koikatu\Tools\KKManager\SB3UGS\plugins\UnityPlugin.dll")
p = OpenUnity3d(path=".\abdata\chara\flowfx.unity3d")
e = Unity3dEditor(parser=p)
log(e.GetAssetNames(filter=True)[0])
log(e.DumpShader("FlowFX"))
```
应看到资产名 `FlowFX`，以及 FORWARD / ADDGLOW / SHADOWCASTER 三个 Pass。也可以用 UnityPy 检查：`m_ParsedForm.m_PropInfo.m_Props` 应有 **87** 项，包含 `_FlowCoordMode` / `_FlowCoordScale`。

### 3.6 出 zipmod 并进游戏

```powershell
.\build.ps1 -SkipBundle                                        # 已用菜单打过 bundle，只打 zipmod
.\build.ps1 -UnityPath "C:\Program Files\Unity\Editor\Unity.exe"   # 连编译一起做
```
产物 `KK_FlowFX.zipmod` 丢进 `Koikatu\mods\`（或 `MyMods\`）→ 启动游戏 → MaterialEditor → 衣服/饰品材质 → Shader 下拉选 **FlowFX**。

### 3.7 排错

| 现象 | 处理 |
| --- | --- |
| 报 `undeclared identifier '_LightColor0'` / `_WorldSpaceLightPos0` | `CGINCLUDE` 里必须有 `Lighting.cginc`（本工程已包含，别删） |
| 打包成功但材质变粉 / 报 not supported | 手动到 *Project Settings → Graphics* 把 FlowFX 拖进 *Always Included Shaders*，重新打包 |
| MaterialEditor 里没有 FlowFX | zipmod 没装或位置不对；`manifest.xml` 的 `<Shader Name="FlowFX">` 必须与 shader 内部名一致；看 `BepInEx\LogOutput.log` 里 Sideloader 是否加载了它 |
| 效果是静态的 | `FlowPower` / `PulsePower` / `SparklePower` 还是 0；或改的不是当前显示的那个材质槽位 |
| KKS 里 shader 丢失 | 用 2019.4 LTS 重新打包一次 |

---

## 4. 配方

### A. 衣服标识 + 半透明流动光

| 参数 | 值 | 说明 |
| --- | --- | --- |
| `MainTex` | 衣服本体贴图 | 游戏自动带入，保持不动 |
| `EmissiveMap` | 标识图案黑白遮罩（白=标识） | 关键：流动光靠它限位 |
| `EmissiveColor` / `EmissivePower` | 电光蓝 / 2~4 | 图案本体先亮起来 |
| `FlowProcedural` | 1 | 不准备 Flow 贴图时用程序化条纹 |
| `FlowTiling` | (3,3) | 条纹密度 |
| `FlowSpeed` | (0.15,0.1) | 视觉上从左上往右下流动；改负值反向 |
| `FlowColor` / `FlowPower` | 浅蓝白 / 2~3 | 流动光颜色与强度 |
| `FlowUseEmissiveMask` | 1 | **流动光只出现在标识上** |
| `FlowTwoLayer` | 1 | 两层反向叠加，更像液体 |
| `Alpha` | 0.7~1 | 想要"半透明"就降 |
| `GlowPassPower` | 1 | 额外叠加发光 Pass，出溢光 |

### B. 尾巴：从上到下推进的脉冲

| 参数 | 值 | 说明 |
| --- | --- | --- |
| `PulseAxis` | 2（物体 Y）或 0（UV.y） | 材质 UV 规整时用 0 更稳，模型朝向乱时用 2/3 |
| `PulseSpeed` | 0.3（负值则反向） | 每秒循环次数 |
| `PulseWidth` / `PulseSoftness` | 0.06 / 0.1 | 光带宽度与软边 |
| `PulsePower` | 3 | 亮度 |
| `PulseColor` | 青蓝 | |
| `PulseTrail` / `PulseTailPower` | 0.25 / 1.5 | 彗星拖尾 |
| `PulseRepeat` | 1/尾巴实际长度 | 物体空间 Y 若不在 0~1，用它归一化（例如尾巴高 1.6 → 0.62） |
| `FresnelColor` / `FresnelScale` | 蓝 / 1.2 | 等离子边缘 |
| `SparklePower` / `SparkleTiling` | 1.5 / 60 | 参考图那种星点 |

### C. 想要参考图那种整条"等离子流体"

`EmissiveMap` 留空 + `EmissivePower` 0，直接用
`FlowPower 3`、`FlowColor 深蓝`、`FresnelScale 1.5`、`SparklePower 2`、
`PulsePower 2` + `PulseAxis 2` —— 流动光 + 脉冲 + 星点叠在一起就是那个味道。

### D. UV 接缝严重的飘带 / 翅膀（同一 mesh）

| 参数 | 值 | 说明 |
| --- | --- | --- |
| `FlowCoordMode` | 2（按朝向换成 1 / 3 / 4 试） | 1=ObjXY，2=ObjYZ，3=ObjXZ，4=ObjY+半径 |
| `FlowCoordScale` | 1 / 部件实际长度 | 例如部件长 0.02 → 50 |
| `FlowTiling` | 1~3 | 物体坐标下重调，别沿用 UV 时的数值 |
| `FlowSpeed` | 0.05~0.2 | 坐标单位/秒 |
| `PulseAxis` | 2 或 3 | 物体 Y / Z |
| `SparkleTiling` | 10~40 | 物体坐标下重调 |

---

## 5. 参数速查

* 透明/剔除：`Alpha` `Cutoff` `UseCutoff` `CullMode`(0 双面) `ZWriteMode`
* 光照：`ShadeColor` `ShadeShift` `ShadeToony`(1=硬边) `AmbientPower`
* 自发光：`EmissiveMap` `EmissiveColor` `EmissivePower`
* 流动：`FlowCoordMode` `FlowCoordScale` `FlowMap` `FlowProcedural` `FlowTiling` `FlowSpeed` `FlowColor` `FlowPower` `FlowContrast` `FlowUseEmissiveMask` `FlowTwoLayer`
* 脉冲：`PulseColor` `PulsePower` `PulseSpeed` `PulseWidth` `PulseSoftness` `PulseAxis` `PulseRepeat` `PulseOffset` `PulseTrail` `PulseTailPower` `PulseUseEmissiveMask`
* 星点：`SparkleColor` `SparklePower` `SparkleTiling` `SparkleCut` `SparkleSize` `SparkleSpeed`
* 边缘：`FresnelColor`(A=强度) `FresnelPower` `FresnelScale` `FresnelBias`
* 其它：`GlowPassPower`（0 = 关掉额外发光 Pass）、`TimeScale`（整体快慢）

---

## 5.5 关于面板汉化（重要）

* 面板里那一行英文名 = shader 属性名去掉下划线，**不能改成中文**：
  * MaterialEditor 用 `material.HasProperty("_" + Name)` 绑定，界面标签就是 `Name` 本身；
  * Unity 5.6 的着色器编译器不接受非 ASCII 标识符（实测 `_中文测试` → `Parse error: syntax error, unexpected $end at line 83`）。
* `manifest.xml` 里已经给每个参数加了 `Category="1 基础外观（贴图/透明度）"` 这样的中文分组：
  * **MaterialEditor 4.x 会显示成中文分组标题**；
  * 3.5.x 只解析 `Name / Type / DefaultValue / DefaultValueAssetBundle / Range`，`Category` 会被忽略（不影响功能，只是不分组）。
* 3.5 下参数按名字排序，前缀相同的会连在一起（`Flow*`、`Pulse*`、`Sparkle*`、`Fresnel*`），配合 `参数说明.md` 查表即可。
* 想要面板真的显示中文，只能给 MaterialEditor 的 UI 打翻译补丁（Harmony 插件）——需要按你的插件版本定位 UI 文本赋值点，风险中等，可另行实现。

---

## 6. 已知注意事项

* 所有动画走 `_Time`，只在游戏运行时/编辑器里才会动，静态截图看不到。
* Pass 里 `Queue` 固定为 `Transparent`；如果和身体互相穿插出现排序问题，用 RendererEditor 调 render queue，或把 `ZWriteMode` 设为 1、`CullMode` 设 0 试。
* 衣服是共享材质的（上/下/半脱会共用），改参数时记得 MaterialEditor 里同步到其它槽位。
* 没有法线贴图支持（刻意保持简单）：尾巴若原模型带法线图，阴影细节会比原 shader 平一些。
* `Flow1UseEmissiveMask=1` 时 `EmissiveMap` 仍按主贴图 UV 采样；若遮罩有 UV 缝，流动门控仍会显示那条缝，可先设 0 排查。
* 自定义流动贴图必须本身无缝；非无缝贴图跨 Wrap 边界时仍会跳变，可先设 `Flow1Procedural=1` 验证。
* `GlowPassPower=0` 会跳过整个 ADDGLOW Pass 的重复计算；未使用的层现在也会整段跳过。
* 如果 KKS 里出现 shader 丢失，用 2019.4 LTS 重新打包一次即可。

---

## 7. 当前状态（v1.2.1）

**已编译通过并出包**：

* KK `abdata/chara/flowfx.unity3d` — 27602 字节，UnityPy 校验：87 个属性，含 `_FlowCoordMode` / `_FlowCoordScale`，3 个 Pass（FORWARD / ADDGLOW / SHADOWCASTER）
* KK `KK_FlowFX.zipmod` — 29540 字节
* KKS `abdata/chara/flowfx.unity3d` — 17290 字节，同样 87 个属性
* KKS `KK_FlowFX.zipmod` — 19228 字节（GitHub 发行版里显示为 `KKS_FlowFX.zipmod`）
* 编译期修掉的两个 5.6 兼容点：
  * `Path.Combine(a,b,c)` 在 .NET 3.5 不存在（编辑器脚本里改成两层嵌套）
  * Unity 5.6 的 `SHADOW_COORDS / TRANSFER_SHADOW / SHADOW_ATTENUATION` 只在存在阴影关键字时才定义，必须用统一版 `UNITY_SHADOW_COORDS / UNITY_TRANSFER_SHADOW / UNITY_SHADOW_ATTENUATION`，并对 v2f 做 `UNITY_INITIALIZE_OUTPUT` 零初始化

重新构建（Unity 已激活）：
```powershell
& "E:\Unity\5.6.2f1\Editor\Unity.exe" -quit -batchmode -nographics `
  -projectPath ".\UnityProject" -executeMethod BuildFlowFX.Build -logFile "E:\Unity\kk_flowfx_build.log"
# 注意：Unity 启动器可能提前返回，等实际编译进程结束后再打包
.\build.ps1 -SkipBundle
```
KKS 用 `E:\Unity\2019.4.9f1\Editor\Unity.exe`，工程换成 `KK_FlowFX_KKS\UnityProject`。日志里只要没有 `Shader error in 'FlowFX'` 就算编译通过。

### 不用 Unity 的备选

* **流动光**：现有 `[KK_MaterialEditor] Space Shader`（`TexPan` / `DistortSinSpeed` / `FlowMap`）或 `[Portia] Dual Scroll Shader`（`PanSpeed1/2`）已有类似观感。
* **自上而下的脉冲**：现有 14 个 shader mod 都没有这个通道（逐个查过 manifest），只能靠 FlowFX 或 BepInEx 运行时插件。
