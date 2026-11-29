using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;

public sealed class NeonCrossFlythrough : MonoBehaviour
{
    public Transform craft;
    public UniversalRenderPipelineAsset pipeline;
    const float Duration = 32f;
    float elapsed;
    float sampleTime;
    int frames;
    float fps;
    float worstFrame;
    float sampleWorst;
    bool fullScale;
    GUIStyle label;

    public static Vector3 Route(float t)
    {
        float climb = Mathf.SmoothStep(0f, 57f, Mathf.InverseLerp(0.43f, 0.73f, t));
        float descent = Mathf.SmoothStep(0f, 43f, Mathf.InverseLerp(0.77f, 1f, t));
        return new Vector3(22f * Mathf.SmoothStep(0f, 1f, Mathf.InverseLerp(.42f, .76f, t)),
            12f + climb - descent, 920f * t);
    }

    void Start()
    {
        QualitySettings.vSyncCount = 0;
        Application.targetFrameRate = 60;
        Screen.sleepTimeout = SleepTimeout.NeverSleep;
        pipeline.renderScale = .8f;
        UpdatePose(0f);
    }

    void Update()
    {
        float frame = Time.unscaledDeltaTime;
        elapsed = (elapsed + frame) % Duration;
        sampleTime += frame;
        sampleWorst = Mathf.Max(sampleWorst, frame);
        frames++;
        if (sampleTime >= 1f)
        {
            fps = frames / sampleTime;
            worstFrame = 1000f * sampleWorst;
            frames = 0;
            sampleTime = sampleWorst = 0f;
        }
        UpdatePose(elapsed / Duration);
    }

    void UpdatePose(float t)
    {
        Vector3 position = Route(t);
        Vector3 direction = (Route(t + .004f) - Route(t - .004f)).normalized;
        Quaternion orientation = Quaternion.LookRotation(direction);
        craft.SetPositionAndRotation(position + Vector3.up * (.12f * Mathf.Sin(t * 90f)), orientation);
        transform.SetPositionAndRotation(position + orientation * new Vector3(0f, 3f, -9f),
            Quaternion.LookRotation(position + direction * 20f + Vector3.up * 2f -
                (position + orientation * new Vector3(0f, 3f, -9f))));
    }

    void OnGUI()
    {
        Rect safe = Screen.safeArea;
        float scale = Mathf.Max(1f, Screen.height / 460f);
        label ??= new GUIStyle(GUI.skin.label);
        label.fontSize = Mathf.RoundToInt(15f * scale);
        label.normal.textColor = Color.white;
        float left = safe.xMin + 14f * scale;
        float top = Screen.height - safe.yMax + 12f * scale;
        string phase = elapsed < 14f ? "Approach" : elapsed < 23.5f ? "Climb" : elapsed < 25f ? "Crest" : "Descent";
        GUI.Box(new Rect(left, top, 315f * scale, 37f * scale), GUIContent.none);
        GUI.Label(new Rect(left + 9f * scale, top + 7f * scale, 300f * scale, 28f * scale),
            $"Neon Cross  |  {phase}  |  {fps:0} FPS  |  max {worstFrame:0.0} ms", label);
        if (GUI.Button(new Rect(left, top + 43f * scale, 130f * scale, 33f * scale),
            fullScale ? "100% resolution" : "80% resolution"))
        {
            fullScale = !fullScale;
            pipeline.renderScale = fullScale ? 1f : .8f;
        }
    }
}
