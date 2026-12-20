// FlowFX 参数名汉化补丁（BepInEx 5 / KK + KKS）
//
// 为什么需要它：
//   MaterialEditor 的面板标签 = manifest 里的 Property Name = 材质属性名（"_" + Name），
//   而 Unity 5.6 的着色器编译器不接受中文标识符，所以 shader 侧没法写中文。
//   本插件在运行时给 MaterialEditor 的 UI 打两个 Harmony 挂点，把 FlowFX 的参数名
//   显示成「中文 (English)」，只翻译下面表里列出的名字，其它 shader 的标签完全不受影响。
//
// 挂点（按 MaterialEditor 版本自动适配，KK / KKS 同一套代码）：
//   KK  ME 3.5 / 4.x、KKS ME 3.7 / 3.12：MaterialEditorAPI.ItemInfo 的 LabelText 属性
//                                        （标签在 ItemInfo 构造函数里写入，
//                                          显示端 ListEntry.SetItem 读 get_LabelText）
//   KK  ME 5.0：MaterialEditorAPI.RowModel 的 LabelText 属性（抽象基类，
//               子类由 ctor(RowItemType, string label) 传入标签并调用 set_LabelText，
//               因此挂基类即可覆盖全部子类；标签来源是
//               MaterialEditorPropertyDescriptor.DisplayName，默认值就是属性名）
//   两处都各挂两个点：
//   1) set_LabelText(string) —— 行标签写入处（prefix，最可靠，源头改名）
//   2) get_LabelText()       —— 行标签取值处（postfix，兜底，补上打补丁前已建好的行）

using System;
using System.Collections.Generic;
using System.Reflection;
using BepInEx;
using HarmonyLib;

namespace FlowFXChineseLabels
{
    [BepInPlugin(Guid, "FlowFX Chinese Labels", "1.1.1")]
    public class Plugin : BaseUnityPlugin
    {
        public const string Guid = "muse.flowfx.cn";

        /// <summary>英文属性名 → 中文名</summary>
        internal static readonly Dictionary<string, string> Map = new Dictionary<string, string>(StringComparer.Ordinal)
        {
            // 1 基础外观
            { "MainTex",                    "主贴图" },
            { "Color",                      "整体染色" },
            { "AlphaMask",                  "透明遮罩" },
            { "UseAlphaMask",               "启用透明遮罩" },
            { "Alpha",                      "透明度" },
            { "UseCutoff",                  "启用硬边裁切" },
            { "Cutoff",                     "裁切阈值" },

            // 2 卡通光照
            { "ShadeColor",                 "暗部颜色" },
            { "ShadeShift",                 "明暗分界偏移" },
            { "ShadeToony",                 "卡通硬边程度" },
            { "AmbientPower",               "环境光强度" },
            { "ShadeRamp",                  "材质阴影Ramp" },
            { "ShadeRampUse",               "启用阴影Ramp" },
            { "ShadeRampBias",              "阴影Ramp偏移" },
            { "ShadeRampDir",               "阴影Ramp方向(0横1竖)" },
            { "MatCap",                     "材质球MatCap贴图" },
            { "MatCapPower",                "材质球强度" },
            { "MatCapSize",                 "材质球大小" },

            // 3 标识发光
            { "EmissiveMap",                "发光遮罩贴图" },
            { "EmissiveColor",              "发光颜色" },
            { "EmissivePower",              "发光强度" },

            // 4 流动光
            { "Flow1Color",                  "流动光颜色" },
            { "Flow1Power",                  "流动光强度" },
            { "Flow1SpeedX",                 "流动速度 X" },
            { "Flow1SpeedY",                 "流动速度 Y" },
            { "Flow1TilingX",                "流动密度 X" },
            { "Flow1TilingY",                "流动密度 Y" },
            { "Flow1Contrast",               "流动条纹对比" },
            { "Flow1TwoLayer",               "双层流动" },
            { "Flow1UseEmissiveMask",        "流动限制在标识内" },
            { "Flow1Procedural",             "程序化条纹" },
            { "Flow1Map",                    "流动纹理贴图" },
            { "FlowCoordMode",               "流动坐标模式(0UV1XY2YZ3XZ4Y半径)" },
            { "FlowCoordScale",              "流动坐标缩放" },
            { "Flow2Map",                   "第二层流动贴图" },
            { "Flow2Color",                 "第二层流动颜色" },
            { "Flow2Power",                 "第二层流动强度" },
            { "Flow2SpeedX",                "第二层速度 X" },
            { "Flow2SpeedY",                "第二层速度 Y" },
            { "Flow2TilingX",               "第二层密度 X" },
            { "Flow2TilingY",               "第二层密度 Y" },
            { "Flow2Contrast",              "第二层条纹对比" },
            { "Flow3Map",                   "第三层流动贴图" },
            { "Flow3Color",                 "第三层流动颜色" },
            { "Flow3Power",                 "第三层流动强度" },
            { "Flow3SpeedX",                "第三层速度 X" },
            { "Flow3SpeedY",                "第三层速度 Y" },
            { "Flow3TilingX",               "第三层密度 X" },
            { "Flow3TilingY",               "第三层密度 Y" },
            { "Flow0AngleAll",               "全局方向(度,覆盖三层)" },
            { "Flow1Angle",                  "一层流动方向(度)" },
            { "Flow2Angle",                 "二层流动方向(度)" },
            { "Flow3Angle",                 "三层流动方向(度)" },
            { "Flow3Contrast",              "第三层条纹对比" },

            // 5 脉冲
            { "PulseColor",                 "脉冲颜色" },
            { "PulsePower",                 "脉冲强度" },
            { "PulseSpeed",                 "脉冲速度" },
            { "PulseWidth",                 "脉冲光带宽度" },
            { "PulseSoftness",              "脉冲边缘柔和" },
            { "PulseAxis",                  "脉冲推进轴" },
            { "PulseRepeat",                "脉冲重复次数" },
            { "PulseOffset",                "脉冲相位偏移" },
            { "PulseTrail",                 "脉冲拖尾长度" },
            { "PulseTailPower",             "脉冲拖尾亮度" },
            { "PulseUseEmissiveMask",       "脉冲限制在标识内" },
            { "PulseMap",                   "脉冲光带贴图" },
            { "PulseMask",                  "脉冲区域遮罩" },
            { "PulseStart",                 "脉冲起始位置" },
            { "PulseDir",                   "脉冲方向(0正/1反)" },

            // 6 星点 / 边缘
            { "SparkleColor",               "星点颜色" },
            { "SparklePower",               "星点强度" },
            { "SparkleTiling",              "星点密度" },
            { "SparkleCut",                 "星点稀疏度" },
            { "SparkleSize",                "星点大小" },
            { "SparkleSpeed",               "星点闪烁速度" },
            { "SparkleMap",                 "星点形状贴图" },
            { "SparkleRandom",              "星点随机排布" },
            { "SparkleMask",                "星点区域遮罩" },
            { "FresnelColor",               "边缘辉光颜色" },
            { "FresnelPower",               "边缘辉光收窄" },
            { "FresnelScale",               "边缘辉光强度" },
            { "FresnelBias",                "边缘辉光基础量" },

            // 7 渲染
            { "CullMode",                   "剔除模式" },
            { "ZWriteMode",                 "深度写入" },
            { "GlowPassPower",              "溢光强度" },
            { "TimeScale",                  "全局动画速度" },
            { "EffectMask",                 "全局效果遮罩" }
        };

        /// <summary>标签所在类型的候选名，按 MaterialEditor 版本从新到旧尝试</summary>
        static readonly string[] LabelRootTypeNames = new string[]
        {
            "MaterialEditorAPI.RowModel",   // ME 5.0+
            "RowModel",
            "MaterialEditorAPI.ItemInfo",   // ME 3.5 / 4.x
            "ItemInfo"
        };

        static Harmony harmony;
        static bool installed;
        static bool listening;
        static MethodInfo labelGetterPostfix;
        static MethodInfo labelSetterPrefix;

        void Awake()
        {
            labelGetterPostfix = typeof(Plugin).GetMethod("LabelGetterPostfix", BindingFlags.Static | BindingFlags.NonPublic);
            labelSetterPrefix = typeof(Plugin).GetMethod("LabelSetterPrefix", BindingFlags.Static | BindingFlags.NonPublic);
            TryInstall();
            if (!installed)
            {
                AppDomain.CurrentDomain.AssemblyLoad += OnAssemblyLoad;
                listening = true;
                Logger.LogInfo("[FlowFX-CN] 等待 MaterialEditor 加载…");
            }
        }

        void OnDestroy()
        {
            if (listening)
            {
                AppDomain.CurrentDomain.AssemblyLoad -= OnAssemblyLoad;
                listening = false;
            }
        }

        void OnAssemblyLoad(object sender, AssemblyLoadEventArgs args)
        {
            try
            {
                if (args.LoadedAssembly == null) return;
                string name = args.LoadedAssembly.GetName().Name;
                if (name != null && name.IndexOf("MaterialEditor", StringComparison.OrdinalIgnoreCase) >= 0)
                    TryInstall();
            }
            catch { }
        }

        void TryInstall()
        {
            if (installed) return;
            if (labelGetterPostfix == null || labelSetterPrefix == null) return;

            int hooked = 0;
            List<string> found = new List<string>();

            for (int i = 0; i < LabelRootTypeNames.Length; i++)
            {
                Type root;
                try { root = AccessTools.TypeByName(LabelRootTypeNames[i]); }
                catch { continue; }

                if (root == null || found.Contains(root.FullName)) continue;
                found.Add(root.FullName);

                hooked += PatchLabelFamily(root);
            }

            if (hooked > 0)
            {
                installed = true;
                if (listening)
                {
                    AppDomain.CurrentDomain.AssemblyLoad -= OnAssemblyLoad;
                    listening = false;
                }
                Logger.LogInfo("[FlowFX-CN] 汉化补丁已生效，挂点数量: " + hooked);
            }
            else if (found.Count > 0)
            {
                // 找到了类型却没挂上：版本结构变了，不要静默失败
                Logger.LogWarning("[FlowFX-CN] 找到类型（" + string.Join(", ", found.ToArray())
                    + "）但没挂上，MaterialEditor 版本可能不同");
            }
            // found 为空 = MaterialEditor 还没加载，继续等
        }

        /// <summary>
        /// 给 root 及其所有子类（声明了 LabelText 的）挂上 prefix/postfix。
        /// 子类可能用 new 隐藏属性，所以逐个类型按 DeclaredOnly 取，不只看基类。
        /// </summary>
        int PatchLabelFamily(Type root)
        {
            if (harmony == null) harmony = new Harmony(Guid);

            int hooked = 0;
            List<Type> candidates = new List<Type>();
            HashSet<MethodInfo> done = new HashSet<MethodInfo>();

            candidates.Add(root);
            foreach (Type t in GetLoadableTypes(root.Assembly))
            {
                if (t == root) continue;
                if (root.IsAssignableFrom(t)) candidates.Add(t);
            }

            for (int i = 0; i < candidates.Count; i++)
            {
                PropertyInfo prop;
                try
                {
                    prop = candidates[i].GetProperty("LabelText", BindingFlags.Public
                        | BindingFlags.NonPublic | BindingFlags.Instance | BindingFlags.DeclaredOnly);
                }
                catch { continue; }

                if (prop == null) continue;

                MethodInfo getter = prop.GetGetMethod(true);
                MethodInfo setter = prop.GetSetMethod(true);

                // 虚拟属性只挂基类那一份，避免同一方法被 patch 多次
                if (getter != null) getter = getter.GetBaseDefinition();
                if (setter != null) setter = setter.GetBaseDefinition();

                if (getter != null && done.Add(getter))
                    hooked += PatchOne(getter, null, labelGetterPostfix);

                if (setter != null && done.Add(setter))
                    hooked += PatchOne(setter, labelSetterPrefix, null);
            }

            return hooked;
        }

        int PatchOne(MethodInfo target, MethodInfo prefix, MethodInfo postfix)
        {
            try
            {
                harmony.Patch(
                    target,
                    prefix == null ? null : new HarmonyMethod(prefix),
                    postfix == null ? null : new HarmonyMethod(postfix),
                    null, null, null);
                return 1;
            }
            catch (Exception e)
            {
                Logger.LogWarning("[FlowFX-CN] 挂接失败 " + target.DeclaringType.Name + "." + target.Name
                    + ": " + e.Message);
                return 0;
            }
        }

        /// <summary>GetTypes 遇到缺依赖会抛 ReflectionTypeLoadException，这里取能加载的那部分</summary>
        static IEnumerable<Type> GetLoadableTypes(Assembly asm)
        {
            if (asm == null) yield break;

            Type[] types;
            try
            {
                types = asm.GetTypes();
            }
            catch (ReflectionTypeLoadException e)
            {
                types = e.Types;
            }
            catch (Exception)
            {
                yield break;
            }

            if (types == null) yield break;
            for (int i = 0; i < types.Length; i++)
                if (types[i] != null) yield return types[i];
        }

        /// <summary>ItemInfo.get_LabelText() 的 postfix</summary>
        static void LabelGetterPostfix(ref string __result)
        {
            Translate(ref __result);
        }

        /// <summary>ItemInfo.set_LabelText(string) 的 prefix（先在源头改名）</summary>
        static void LabelSetterPrefix(ref string __0)
        {
            Translate(ref __0);
        }

        static void Translate(ref string s)
        {
            if (string.IsNullOrEmpty(s)) return;

            string key = s;
            if (key.Length > 1 && key[0] == '_') key = key.Substring(1);

            string zh;
            if (!Map.TryGetValue(key, out zh)) return;

            // 已经翻过（形如 "主贴图 (MainTex)"）就跳过，避免重复包裹
            if (s.Length > key.Length + 2 && s.EndsWith("(" + key + ")", StringComparison.Ordinal)) return;

            s = zh + " (" + key + ")";
        }
    }
}
