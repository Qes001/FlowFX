# FlowFX —— KK / KKS 动效着色器

一个给 **MaterialEditor** 用的可动画着色器，专门补足现有 shader 做不了的两类效果：

1. 衣服标识 / 贴花上叠加半透明流动光（图案发光 + 流动光只覆盖在图案范围内）；
2. 尾巴、饰品上从上到下循环推进的脉冲光带（可带拖尾、可换轴向）。

以及参考图那种「等离子流体 + 星点闪烁 + 边缘辉光」的整体观感——全部实现在一个 shader 的多个可独立开关的层里（静态自发光、流动光、脉冲、星点、Fresnel 边缘、卡通光照）。

v1.2.1 起流动光/星点/脉冲花纹支持**物体空间坐标**（`FlowCoordMode`），可绕开 UV 接缝；程序化噪声改为连续插值，滚动更顺；未使用的效果层会整段跳过，开销更低。

仓库包含三个子项目：

| 目录 | 内容 | 运行环境 |
| --- | --- | --- |
| [`KK_FlowFX/`](KK_FlowFX/) | Koikatsu 版着色器工程 + 打包好的 zipmod | Unity **5.6.2f1** |
| [`KK_FlowFX_KKS/`](KK_FlowFX_KKS/) | Koikatsu Sunshine 版着色器工程 + 打包好的 zipmod | Unity **2019.4.9f1** |
| [`KK_FlowFX_CN/`](KK_FlowFX_CN/) | 参数名汉化插件（BepInEx 5） | KK / KKS |

## 快速开始

1. 把对应游戏的 `KK_FlowFX.zipmod` 放进 `mods\`（`KK_FlowFX/` 与 `KK_FlowFX_KKS/` 下各有一个同名包，按游戏挑一个）；
2. 想要面板显示中文，再把汉化插件 DLL 放进 `BepInEx\plugins\`（KK 用 `KK_FlowFX_CN.dll`，KKS 用 `KKS_FlowFX_CN.dll`）；
3. 进游戏 → MaterialEditor → 衣服 / 饰品材质 → Shader 下拉选 **FlowFX**。

## 文档

* [`KK_FlowFX/README.md`](KK_FlowFX/README.md) —— 着色器能力、Unity 编译与打包步骤、排错、四套配方
* `参数说明.md`（两个着色器目录各一份）—— 87 个参数的中文名、取值范围、作用，以及四套配方
* [`KK_FlowFX_CN/README.md`](KK_FlowFX_CN/README.md) —— 汉化插件的原理、版本适配与安装

## 为什么参数名不能直接写成中文

MaterialEditor 用 `material.HasProperty("_" + Name)` 绑定材质属性，面板上那一行标签就是属性名本身；而 KK 用的 Unity 5.6 着色器编译器不接受非 ASCII 标识符（`_中文测试` 直接语法报错）。所以中文名只能在运行时改 UI 文本——这就是 `KK_FlowFX_CN` 做的事。

## 许可

本项目基于 **GPL-3.0** 发布，见 [LICENSE](LICENSE)。
