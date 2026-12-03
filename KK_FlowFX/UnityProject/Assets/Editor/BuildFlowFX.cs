using System.IO;
using UnityEditor;
using UnityEngine;

/// <summary>
/// 把 Assets/Shaders/FlowFX.shader 打成 KK 的 shader 资源包：
///   KK_FlowFX/abdata/chara/flowfx.unity3d
///
/// 菜单：FlowFX/Build Shader Bundle
/// 命令行：Unity.exe -quit -batchmode -projectPath &lt;本工程&gt; -executeMethod BuildFlowFX.Build
///
/// 打包前会把 FlowFX 加进 Project Settings → Graphics → Always Included Shaders，
/// 避免 shader 变体被裁剪导致进游戏后材质变粉 / 报 not supported。
/// </summary>
public static class BuildFlowFX
{
    const string ShaderPath = "Assets/Shaders/FlowFX.shader";
    const string BundleName = "shaders/flowfx.unity3d";
    const string OutputFile = "abdata/chara/flowfx.unity3d";

    [MenuItem("FlowFX/Build Shader Bundle")]
    public static void Build()
    {
        Shader shader = AssetDatabase.LoadAssetAtPath<Shader>(ShaderPath);
        if (shader == null)
        {
            Debug.LogError("[FlowFX] 找不到或无法加载 " + ShaderPath);
            return;
        }

        EnsureAlwaysIncluded(shader);

        // KK_FlowFX 根目录 = UnityProject 的上一级
        // .NET 3.5 没有 Path.Combine(a, b, c)，只能两层嵌套
        string zipRoot = Path.GetFullPath(Path.Combine(Path.Combine(Application.dataPath, ".."), ".."));
        string tempDir = Path.GetFullPath(Path.Combine(Path.Combine(zipRoot, "UnityProject"), "Build"));
        if (Directory.Exists(tempDir)) Directory.Delete(tempDir, true);
        Directory.CreateDirectory(tempDir);

        AssetBundleBuild[] builds = new AssetBundleBuild[1];
        builds[0].assetBundleName = BundleName;
        builds[0].assetNames = new[] { ShaderPath };

        BuildPipeline.BuildAssetBundles(tempDir, builds, BuildAssetBundleOptions.None,
            BuildTarget.StandaloneWindows64);

        string produced = Path.Combine(Path.Combine(tempDir, "shaders"), "flowfx.unity3d");
        if (!File.Exists(produced))
        {
            Debug.LogError("[FlowFX] 打包失败，找不到 " + produced);
            return;
        }

        string target = Path.Combine(zipRoot, OutputFile);
        Directory.CreateDirectory(Path.GetDirectoryName(target));
        if (File.Exists(target)) File.Delete(target);
        File.Copy(produced, target);

        Debug.Log("[FlowFX] 输出完成: " + target + " (" + new FileInfo(target).Length + " bytes)");
        AssetDatabase.Refresh();
    }

    /// <summary>把 shader 加入 Graphics 设置的 Always Included Shaders（不存在才加）</summary>
    static void EnsureAlwaysIncluded(Shader shader)
    {
        Object[] settings = AssetDatabase.LoadAllAssetsAtPath("ProjectSettings/GraphicsSettings.asset");
        if (settings == null || settings.Length == 0)
        {
            Debug.LogWarning("[FlowFX] 读不到 GraphicsSettings.asset，跳过 Always Included Shaders 处理");
            return;
        }

        SerializedObject so = new SerializedObject(settings[0]);
        SerializedProperty list = so.FindProperty("m_AlwaysIncludedShaders");
        if (list == null)
        {
            Debug.LogWarning("[FlowFX] GraphicsSettings 里没有 m_AlwaysIncludedShaders，跳过");
            return;
        }

        for (int i = 0; i < list.arraySize; i++)
        {
            if (list.GetArrayElementAtIndex(i).objectReferenceValue == shader) return;
        }

        list.InsertArrayElementAtIndex(list.arraySize);
        list.GetArrayElementAtIndex(list.arraySize - 1).objectReferenceValue = shader;
        so.ApplyModifiedProperties();
        AssetDatabase.SaveAssets();
        Debug.Log("[FlowFX] 已把 FlowFX 加入 Always Included Shaders");
    }
}
