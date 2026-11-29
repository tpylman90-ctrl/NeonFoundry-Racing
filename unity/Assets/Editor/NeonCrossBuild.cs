using System;
using System.Collections.Generic;
using System.IO;
using UnityEditor;
using UnityEditor.Build;
using UnityEditor.Build.Reporting;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;

public static class NeonCrossBuild
{
    const string Root = "Assets/NeonCrossGenerated";
    const string Scene = Root + "/NeonCross.unity";
    const string Craft = "Assets/Resources/Foundry/ForgeReviewCraft.obj";
    static readonly Color Navy = new Color(.065f, .085f, .14f);
    static readonly Color Cyan = new Color(.08f, .80f, 1f);
    static readonly Color Pink = new Color(1f, .10f, .50f);

    [MenuItem("Neon Foundry/Prepare Neon Cross Flythrough")]
    public static void PrepareScene()
    {
        if (!AssetDatabase.IsValidFolder(Root)) AssetDatabase.CreateFolder("Assets", "NeonCrossGenerated");
        var renderer = AssetDatabase.LoadAssetAtPath<UniversalRendererData>(Root + "/Renderer.asset");
        if (renderer == null)
        {
            renderer = ScriptableObject.CreateInstance<UniversalRendererData>();
            AssetDatabase.CreateAsset(renderer, Root + "/Renderer.asset");
        }
        var pipeline = AssetDatabase.LoadAssetAtPath<UniversalRenderPipelineAsset>(Root + "/Pipeline.asset");
        if (pipeline == null)
        {
            pipeline = UniversalRenderPipelineAsset.Create(renderer);
            AssetDatabase.CreateAsset(pipeline, Root + "/Pipeline.asset");
        }
        pipeline.renderScale = .8f;
        pipeline.msaaSampleCount = 2;
        pipeline.supportsHDR = true;
        pipeline.shadowDistance = 0f;
        GraphicsSettings.defaultRenderPipeline = pipeline;
        QualitySettings.renderPipeline = pipeline;
        EditorUtility.SetDirty(pipeline);

        var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
        RenderSettings.fog = true;
        RenderSettings.fogMode = FogMode.ExponentialSquared;
        RenderSettings.fogDensity = .0038f;
        RenderSettings.fogColor = new Color(.13f, .12f, .22f);
        RenderSettings.ambientMode = AmbientMode.Trilight;
        RenderSettings.ambientSkyColor = new Color(.53f, .58f, .81f);
        RenderSettings.ambientEquatorColor = new Color(.29f, .26f, .38f);
        RenderSettings.ambientGroundColor = new Color(.16f, .11f, .21f);
        RenderSettings.defaultReflectionMode = DefaultReflectionMode.Custom;
        RenderSettings.customReflectionTexture = SkylineReflection();

        Material road = Surface("Deck", new Color(.12f, .15f, .22f));
        Material structure = Surface("Structure", Navy);
        Material glass = Surface("Facade", Color.white);
        glass.mainTexture = Facade();
        Material cyan = Surface("Cyan", Navy, Cyan * 2.5f);
        Material pink = Surface("Magenta", Navy, Pink * 2.5f);
        Material warm = Surface("Amber", Navy, new Color(1f, .58f, .24f) * 2f);
        var random = new System.Random(716);

        for (int block = 0; block < 16; block++)
        {
            var city = new Sector("City " + block);
            float z = 70f * block;
            for (int side = -1; side <= 1; side += 2)
            {
                for (int row = 0; row < 3; row++)
                {
                    float x = (42f + row * 37f + random.Next(9)) * side;
                    float top = random.Next(25, 83);
                    if (row == 0 && side == 1) x += 13f;
                    float width = random.Next(16, 30);
                    float depth = random.Next(19, 32);
                    float towerZ = z + random.Next(-12, 13);
                    city.Box(glass, new Vector3(x, (top - 22f) * .5f, towerZ),
                        new Vector3(width, top + 22f, depth));
                    city.Box(structure, new Vector3(x, top, towerZ), new Vector3(width + 1f, 1.5f, depth + 1f));
                    if (row != 0) continue;
                    Material sign = block % 2 == 0 ? cyan : pink;
                    float face = x - side * (width * .5f + .35f);
                    city.Box(sign, new Vector3(face, top - 8f, towerZ), new Vector3(.40f, 11f, .8f));
                    city.Box(sign, new Vector3(face, top - 3f, towerZ + 3f), new Vector3(.40f, .5f, 5f));
                    city.Box(warm, new Vector3(x, top + 1.4f, towerZ), new Vector3(.65f, 2.5f, .65f));
                }
            }
            city.Save();
        }

        for (int block = 0; block < 8; block++)
        {
            var track = new Sector("Deck " + block);
            float z = block * 50f;
            track.Box(road, new Vector3(0, 9f, z), new Vector3(17f, 1.4f, 50f));
            track.Box(structure, new Vector3(0, -6f, z), new Vector3(4.5f, 28f, 5f));
            for (int side = -1; side <= 1; side += 2)
            {
                track.Box(cyan, new Vector3(side * 8.35f, 9.8f, z), new Vector3(.17f, .28f, 50f));
                for (int i = -2; i <= 2; i++)
                    track.Box(warm, new Vector3(side * 4.3f, 9.73f, z + i * 9f), new Vector3(.13f, .05f, 2.8f));
            }
            if (block % 2 == 1)
            {
                track.Box(structure, new Vector3(-9f, 15f, z), new Vector3(1f, 12f, 2f));
                track.Box(structure, new Vector3(9f, 15f, z), new Vector3(1f, 12f, 2f));
                track.Box(structure, new Vector3(0f, 21f, z), new Vector3(19f, 1.3f, 2f));
                track.Box(block == 7 ? pink : cyan, new Vector3(0f, 20.3f, z - 1f), new Vector3(15f, .4f, .25f));
            }
            track.Save();
        }

        var key = new GameObject("Moonlight").AddComponent<Light>();
        key.type = LightType.Directional;
        key.color = new Color(.71f, .79f, 1f);
        key.intensity = 1.65f;
        key.transform.rotation = Quaternion.Euler(36f, -31f, 0f);

        var craftAsset = AssetDatabase.LoadAssetAtPath<GameObject>(Craft);
        if (craftAsset == null) throw new InvalidOperationException("Generate the Blender craft before preparing Neon Cross.");
        var craft = new GameObject("FORGE racer");
        var model = (GameObject)PrefabUtility.InstantiatePrefab(craftAsset);
        model.transform.SetParent(craft.transform, false);
        NeonFoundryUnityBuild.ApplyMaterials(model);

        var camera = new GameObject("Main Camera").AddComponent<Camera>();
        camera.tag = "MainCamera";
        camera.fieldOfView = 67f;
        camera.nearClipPlane = .25f;
        camera.farClipPlane = 430f;
        camera.clearFlags = CameraClearFlags.SolidColor;
        camera.backgroundColor = RenderSettings.fogColor;
        camera.GetUniversalAdditionalCameraData().renderPostProcessing = true;
        var player = camera.gameObject.AddComponent<NeonCrossFlythrough>();
        player.craft = craft.transform;
        player.pipeline = pipeline;

        var profile = Asset<VolumeProfile>("Post");
        var tone = profile.TryGet<Tonemapping>(out var existingTone) ? existingTone : AddEffect<Tonemapping>(profile);
        tone.mode.Override(TonemappingMode.Neutral);
        var bloom = profile.TryGet<Bloom>(out var existingBloom) ? existingBloom : AddEffect<Bloom>(profile);
        bloom.intensity.Override(.22f);
        bloom.threshold.Override(1.1f);
        EditorUtility.SetDirty(tone);
        EditorUtility.SetDirty(bloom);
        var volume = new GameObject("Night grade").AddComponent<Volume>();
        volume.isGlobal = true;
        volume.sharedProfile = profile;

        if (!EditorSceneManager.SaveScene(scene, Scene)) throw new IOException("Could not save Neon Cross.");
        AssetDatabase.SaveAssets();
    }

    static T AddEffect<T>(VolumeProfile profile) where T : VolumeComponent
    {
        T effect = profile.Add<T>(false);
        AssetDatabase.AddObjectToAsset(effect, profile);
        EditorUtility.SetDirty(profile);
        return effect;
    }

    static T Asset<T>(string name) where T : ScriptableObject
    {
        string path = Root + "/" + name + ".asset";
        var asset = AssetDatabase.LoadAssetAtPath<T>(path);
        if (asset != null) return asset;
        asset = ScriptableObject.CreateInstance<T>();
        AssetDatabase.CreateAsset(asset, path);
        return asset;
    }

    static Material Surface(string name, Color color, Color emission = default)
    {
        string path = Root + "/" + name + ".mat";
        var material = AssetDatabase.LoadAssetAtPath<Material>(path);
        if (material == null)
        {
            material = new Material(Shader.Find("Universal Render Pipeline/Lit")) { name = name };
            AssetDatabase.CreateAsset(material, path);
        }
        material.SetColor("_BaseColor", color);
        material.SetFloat("_Smoothness", .25f);
        if (emission.maxColorComponent > 0f)
        {
            material.EnableKeyword("_EMISSION");
            material.SetColor("_EmissionColor", emission);
        }
        EditorUtility.SetDirty(material);
        return material;
    }

    static Texture2D Facade()
    {
        const int size = 256;
        string path = Root + "/FacadeTexture.asset";
        var texture = AssetDatabase.LoadAssetAtPath<Texture2D>(path);
        if (texture != null) return texture;
        texture = new Texture2D(size, size, TextureFormat.RGBA32, true);
        var pixels = new Color[size * size];
        for (int y = 0; y < size; y++)
        for (int x = 0; x < size; x++)
        {
            int seed = (x / 16 * 13 + y / 8 * 17 + (x / 16 ^ y / 8) * 7) % 19;
            bool window = x % 16 is > 2 and < 13 && y % 8 is > 1 and < 6;
            Color wall = Color.Lerp(Navy, new Color(.23f, .19f, .36f), .22f + .28f * y / size);
            pixels[y * size + x] = window
                ? seed < 5 ? new Color(.72f, .54f, .34f) : seed < 12 ? new Color(.28f, .46f, .62f) : wall * .65f
                : wall;
        }
        texture.SetPixels(pixels);
        texture.Apply();
        texture.wrapMode = TextureWrapMode.Clamp;
        AssetDatabase.CreateAsset(texture, path);
        return texture;
    }

    static Cubemap SkylineReflection()
    {
        const int size = 64;
        string path = Root + "/SkylineReflection.asset";
        var cube = AssetDatabase.LoadAssetAtPath<Cubemap>(path);
        if (cube != null) return cube;
        cube = new Cubemap(size, TextureFormat.RGBAHalf, true);
        for (int face = 0; face < 6; face++)
        {
            var pixels = new Color[size * size];
            for (int y = 0; y < size; y++)
            for (int x = 0; x < size; x++)
            {
                float horizon = 1f - Mathf.Abs(2f * y / (size - 1f) - 1f);
                Color sign = face % 2 == 0 ? Cyan : Pink;
                bool strip = x % 17 < 2 && y > 18 && y < 46 && face != 2 && face != 3;
                pixels[y * size + x] = new Color(.18f, .21f, .36f) * (.6f + horizon * .5f)
                    + sign * (strip ? 1.8f : .12f * horizon);
            }
            cube.SetPixels(pixels, (CubemapFace)face);
        }
        cube.Apply();
        AssetDatabase.CreateAsset(cube, path);
        return cube;
    }

    sealed class Sector
    {
        readonly string name;
        readonly Dictionary<Material, List<CombineInstance>> groups = new();
        readonly Mesh cube;

        public Sector(string name)
        {
            this.name = name;
            var primitive = GameObject.CreatePrimitive(PrimitiveType.Cube);
            cube = primitive.GetComponent<MeshFilter>().sharedMesh;
            UnityEngine.Object.DestroyImmediate(primitive);
        }

        public void Box(Material material, Vector3 center, Vector3 size)
        {
            if (!groups.TryGetValue(material, out var boxes)) groups.Add(material, boxes = new());
            boxes.Add(new CombineInstance { mesh = cube, transform = Matrix4x4.TRS(center, Quaternion.identity, size) });
        }

        public void Save()
        {
            var root = new GameObject(name);
            foreach (var group in groups)
            {
                string path = Root + "/" + name + " " + group.Key.name + ".asset";
                var mesh = AssetDatabase.LoadAssetAtPath<Mesh>(path);
                if (mesh == null)
                {
                    mesh = new Mesh();
                    AssetDatabase.CreateAsset(mesh, path);
                }
                mesh.Clear();
                mesh.CombineMeshes(group.Value.ToArray());
                EditorUtility.SetDirty(mesh);
                var item = new GameObject(group.Key.name);
                item.transform.SetParent(root.transform, false);
                item.AddComponent<MeshFilter>().sharedMesh = mesh;
                var renderer = item.AddComponent<MeshRenderer>();
                renderer.sharedMaterial = group.Key;
                renderer.shadowCastingMode = ShadowCastingMode.Off;
            }
        }
    }

    public static void BuildAndroid()
    {
        PrepareScene();
        NeonFoundryUnityBuild.BuildAndroidScene(Scene, "Neon Cross Flythrough",
            "com.tpylman.neonfoundryracing.neoncross", "0.1.0", "Builds/Android/NeonCross-Flythrough.apk");
    }
}
