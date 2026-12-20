// Upgrade NOTE: replaced 'mul(UNITY_MATRIX_MVP,*)' with 'UnityObjectToClipPos(*)'

// ============================================================================
//  FlowFX  -  KK / KKS 用「动效着色器」（MaterialEditor 专用）
//
//  作者用途：
//    1) 衣服上的标识 / 贴花：图案本身发光，其上叠加半透明流动光（Flow）
//    2) 尾巴 / 饰品：沿任意轴（UV.y / UV.x / 物体 Y / Z / 径向）循环推进的脉冲光带
//    3) 参考图那种「等离子流体 + 星点闪烁 + 边缘辉光」的观感
//    4) Flow Coord Mode：流动/星点/脉冲花纹可改用物体空间坐标，绕开 UV 接缝
//
//  引擎：Unity 5.6.2f1（Koikatsu 本体版本）。KKS 用 2019.4 LTS 编译亦可。
//  依赖：无。所有贴图都可选，缺失时用程序化纹理/常量兜底。
// ============================================================================
Shader "FlowFX"
{
    Properties
    {
        // ---------------- 基础 ----------------
        _MainTex ("Albedo", 2D) = "white" {}
        _Color ("Tint", Color) = (1,1,1,1)
        _AlphaMask ("Alpha Mask (R)", 2D) = "white" {}
        _UseAlphaMask ("Use Alpha Mask", Range(0,1)) = 0
        _Alpha ("Alpha", Range(0,2)) = 1
        _Cutoff ("Alpha Cutoff", Range(0,1)) = 0.5
        _UseCutoff ("Use Alpha Cutoff", Range(0,1)) = 0
        _CullMode ("Cull (0=Off 1=Front 2=Back)", Range(0,2)) = 2
        _ZWriteMode ("ZWrite (0=Off 1=On)", Range(0,1)) = 1

        // ---------------- 卡通光照 ----------------
        _ShadeColor ("Shade Color", Color) = (0.55,0.62,0.78,1)
        _ShadeShift ("Shade Shift", Range(-1,1)) = 0
        _ShadeToony ("Shade Toony (1=Hard)", Range(0,1)) = 0.8
        _AmbientPower ("Ambient Power", Range(0,2)) = 1

        // ---------------- 材质阴影 Ramp（AnotherRamp） ----------------
        _ShadeRamp ("Shade Ramp / AnotherRamp", 2D) = "white" {}
        _ShadeRampUse ("Use Shade Ramp", Range(0,1)) = 0
        _ShadeRampBias ("Shade Ramp Bias", Range(-0.5,0.5)) = 0
        _ShadeRampDir ("Shade Ramp Axis (0=X 1=Y)", Range(0,1)) = 0

        // ---------------- 材质球（MatCap） ----------------
        _MatCap ("MatCap Texture", 2D) = "black" {}
        _MatCapPower ("MatCap Power", Range(0,2)) = 0
        _MatCapSize ("MatCap Size (1=原大小)", Range(0.1,4)) = 1

        // ---------------- 静态发光（标识图案） ----------------
        _EmissiveMap ("Emissive Mask (R)", 2D) = "white" {}
        _EmissiveColor ("Emissive Color", Color) = (0.15,0.65,1,1)
        _EmissivePower ("Emissive Power", Range(0,8)) = 0

        // ---------------- 流动光 ----------------
        _FlowCoordMode ("Flow Coord (0=UV 1=ObjXY 2=ObjYZ 3=ObjXZ 4=ObjY+Radius)", Range(0,4)) = 0
        _FlowCoordScale ("Flow Coord Scale", Range(0.01,100)) = 1
        _Flow1Map ("Flow Map (Optional, R channel)", 2D) = "white" {}
        _Flow1Procedural ("Flow Procedural (1=纯程序化)", Range(0,1)) = 1
        _Flow1TilingX ("Flow Tiling X", Range(0.05,16)) = 2
        _Flow1TilingY ("Flow Tiling Y", Range(0.05,16)) = 2
        _Flow1SpeedX ("Flow Speed X", Range(-0.5,0.5)) = 0.15
        _Flow1SpeedY ("Flow Speed Y", Range(-0.5,0.5)) = 0.1
        _Flow1Color ("Flow Color", Color) = (0.2,0.75,1,1)
        _Flow1Power ("Flow Power", Range(0,8)) = 2.5
        _Flow1Contrast ("Flow Contrast", Range(0.2,8)) = 2
        _Flow1UseEmissiveMask ("Flow Limited To Emissive", Range(0,1)) = 1
        _Flow1TwoLayer ("Flow Two Layer", Range(0,1)) = 1

        // ---------------- 第二层流动光（独立贴图/颜色/速度） ----------------
        _Flow2Map ("Flow Map 2 (R channel)", 2D) = "white" {}
        _Flow2Color ("Flow Color 2", Color) = (0.6,0.45,1,1)
        _Flow2Power ("Flow Power 2", Range(0,8)) = 0
        _Flow2TilingX ("Flow Tiling 2 X", Range(0.05,16)) = 1
        _Flow2TilingY ("Flow Tiling 2 Y", Range(0.05,16)) = 1
        _Flow2SpeedX ("Flow Speed 2 X", Range(-0.5,0.5)) = 0
        _Flow2SpeedY ("Flow Speed 2 Y", Range(-0.5,0.5)) = 0.06
        _Flow2Contrast ("Flow Contrast 2", Range(0.2,8)) = 1

        // ---------------- 第三层流动光（独立贴图/颜色/速度） ----------------
        _Flow3Map ("Flow Map 3 (R channel)", 2D) = "white" {}
        _Flow3Color ("Flow Color 3", Color) = (0.9,0.95,1,1)
        _Flow3Power ("Flow Power 3", Range(0,8)) = 0
        _Flow3TilingX ("Flow Tiling 3 X", Range(0.05,16)) = 1
        _Flow3TilingY ("Flow Tiling 3 Y", Range(0.05,16)) = 1
        _Flow3SpeedX ("Flow Speed 3 X", Range(-0.5,0.5)) = 0
        _Flow3SpeedY ("Flow Speed 3 Y", Range(-0.5,0.5)) = 0.04
        _Flow3Contrast ("Flow Contrast 3", Range(0.2,8)) = 1

        // ---------------- 流动方向（每层独立 + 一个全局覆盖） ----------------
        _Flow0AngleAll ("Flow Global Direction (deg, -1 = off)", Range(-1,360)) = -1
        _Flow1Angle ("Flow Direction (deg, -1 = off)", Range(-1,360)) = -1
        _Flow2Angle ("Flow Direction 2 (deg, -1 = off)", Range(-1,360)) = -1
        _Flow3Angle ("Flow Direction 3 (deg, -1 = off)", Range(-1,360)) = -1

        // ---------------- 脉冲（自上而下扫过） ----------------
        _PulseColor ("Pulse Color", Color) = (0.35,0.9,1,1)
        _PulsePower ("Pulse Power", Range(0,8)) = 0
        _PulseSpeed ("Pulse Speed (+/- Direction)", Range(-5,5)) = 0.35
        _PulseWidth ("Pulse Width", Range(0,0.5)) = 0.06
        _PulseSoftness ("Pulse Softness", Range(0.001,0.5)) = 0.08
        _PulseAxis ("Pulse Axis (0=UVy 1=UVx 2=ObjY 3=ObjZ 4=Radial)", Range(0,4)) = 0
        _PulseRepeat ("Pulse Repeat", Range(0,10)) = 1
        _PulseOffset ("Pulse Offset", Range(-2,2)) = 0
        _PulseTrail ("Pulse Trail Length", Range(0,1)) = 0
        _PulseTailPower ("Pulse Trail Power", Range(0,8)) = 1
        _PulseUseEmissiveMask ("Pulse Limited To Emissive", Range(0,1)) = 0
        _PulseMap ("Pulse Band Texture (R)", 2D) = "white" {}
        _PulseMask ("Pulse Area Mask (R)", 2D) = "white" {}
        _PulseStart ("Pulse Start", Range(-2,2)) = 0
        _PulseDir ("Pulse Direction (0=Fwd 1=Rev)", Range(0,1)) = 0

        // ---------------- 星点闪烁 ----------------
        _SparkleColor ("Sparkle Color", Color) = (0.85,0.95,1,1)
        _SparklePower ("Sparkle Power", Range(0,8)) = 0
        _SparkleTiling ("Sparkle Tiling", Range(0,200)) = 40
        _SparkleCut ("Sparkle Density", Range(0,1)) = 0.9
        _SparkleSize ("Sparkle Size", Range(0,1)) = 0.12
        _SparkleSpeed ("Sparkle Speed", Range(0,20)) = 3
        _SparkleMap ("Sparkle Shape (R, white = 圆形)", 2D) = "white" {}
        _SparkleRandom ("Sparkle Random Layout (0=grid)", Range(0,1)) = 0
        _SparkleMask ("Sparkle Area Mask (R)", 2D) = "white" {}

        // ---------------- 边缘辉光 ----------------
        _FresnelColor ("Fresnel Color", Color) = (0.3,0.8,1,1)
        _FresnelPower ("Fresnel Power", Range(0.1,8)) = 2.5
        _FresnelScale ("Fresnel Scale", Range(0,4)) = 1
        _FresnelBias ("Fresnel Bias", Range(0,1)) = 0

        // ---------------- 附加发光 Pass ----------------
        _GlowPassPower ("Glow Pass Power (0=Off)", Range(0,2)) = 1

        // ---------------- 全局时间缩放 ----------------
        _TimeScale ("Time Scale", Range(0,5)) = 1

        // ---------------- 全局效果遮罩 ----------------
        _EffectMask ("Global Effect Mask (R, White = On)", 2D) = "white" {}
    }

    SubShader
    {
        Tags
        {
            "Queue" = "Transparent"
            "RenderType" = "Transparent"
            "IgnoreProjector" = "True"
        }
        LOD 100

        // ====================================================================
        CGINCLUDE
        #include "UnityCG.cginc"
        #include "Lighting.cginc"
        #include "AutoLight.cginc"

        sampler2D _MainTex;
        float4 _MainTex_ST;
        float4 _Color;

        sampler2D _AlphaMask;
        float _UseAlphaMask;
        float _Alpha;
        float _Cutoff;
        float _UseCutoff;

        float4 _ShadeColor;
        float _ShadeShift;
        float _ShadeToony;
        float _AmbientPower;

        sampler2D _ShadeRamp;
        float _ShadeRampUse;
        float _ShadeRampBias;
        float _ShadeRampDir;

        sampler2D _MatCap;
        float _MatCapPower;
        float _MatCapSize;

        sampler2D _EmissiveMap;
        float4 _EmissiveColor;
        float _EmissivePower;

        float _FlowCoordMode;
        float _FlowCoordScale;

        sampler2D _Flow1Map;
        float _Flow1Procedural;
        float _Flow1TilingX;
        float _Flow1TilingY;
        float _Flow1SpeedX;
        float _Flow1SpeedY;
        float4 _Flow1Color;
        float _Flow1Power;
        float _Flow1Contrast;
        float _Flow1UseEmissiveMask;
        float _Flow1TwoLayer;

        sampler2D _Flow2Map;
        float4 _Flow2Color;
        float _Flow2Power;
        float _Flow2TilingX;
        float _Flow2TilingY;
        float _Flow2SpeedX;
        float _Flow2SpeedY;
        float _Flow2Contrast;

        sampler2D _Flow3Map;
        float4 _Flow3Color;
        float _Flow3Power;
        float _Flow3TilingX;
        float _Flow3TilingY;
        float _Flow3SpeedX;
        float _Flow3SpeedY;
        float _Flow3Contrast;

        float _Flow0AngleAll;
        float _Flow1Angle;
        float _Flow2Angle;
        float _Flow3Angle;

        float4 _PulseColor;
        float _PulsePower;
        float _PulseSpeed;
        float _PulseWidth;
        float _PulseSoftness;
        float _PulseAxis;
        float _PulseRepeat;
        float _PulseOffset;
        float _PulseTrail;
        float _PulseTailPower;
        float _PulseUseEmissiveMask;
        sampler2D _PulseMap;
        sampler2D _PulseMask;
        float _PulseStart;
        float _PulseDir;

        float4 _SparkleColor;
        float _SparklePower;
        float _SparkleTiling;
        float _SparkleCut;
        float _SparkleSize;
        float _SparkleSpeed;

        float4 _FresnelColor;
        float _FresnelPower;
        float _FresnelScale;
        float _FresnelBias;

        float _GlowPassPower;
        float _TimeScale;

        sampler2D _EffectMask;
        sampler2D _SparkleMap;
        float _SparkleRandom;
        sampler2D _SparkleMask;

        struct appdata_t
        {
            float4 vertex   : POSITION;
            float3 normal   : NORMAL;
            float2 texcoord : TEXCOORD0;
        };

        struct v2f
        {
            float4 pos   : SV_POSITION;
            float2 uv    : TEXCOORD0;
            float3 wN    : TEXCOORD1;
            float3 wPos  : TEXCOORD2;
            float3 oPos  : TEXCOORD3;
            UNITY_SHADOW_COORDS(4)
            UNITY_FOG_COORDS(5)
        };

        struct SurfaceData
        {
            float4 albedo;
            float  alpha;
            float3 emissive;
            float3 rim;
            float  fxmask;   // 全局效果遮罩：1 = 正常，0 = 该像素完全不参与任何效果
        };

        inline float Hash21(float2 p)
        {
            p = frac(p * float2(123.34, 456.21));
            p += dot(p, p + 45.32);
            return frac(p.x * p.y);
        }

        // 连续 value noise：避免 floor(hash) 在流动时整格跳变造成卡顿
        inline float ValueNoise(float2 p)
        {
            float2 i = floor(p);
            float2 f = frac(p);
            f = f * f * (3.0 - 2.0 * f);
            float a = Hash21(i);
            float b = Hash21(i + float2(1.0, 0.0));
            float c = Hash21(i + float2(0.0, 1.0));
            float d = Hash21(i + float2(1.0, 1.0));
            return lerp(lerp(a, b, f.x), lerp(c, d, f.x), f.y);
        }

        v2f vert(appdata_t v)
        {
            v2f o;
            UNITY_INITIALIZE_OUTPUT(v2f, o);
            o.pos  = UnityObjectToClipPos(v.vertex);
            o.uv   = TRANSFORM_TEX(v.texcoord, _MainTex);
            o.wN   = normalize(mul((float3x3)unity_ObjectToWorld, v.normal));
            o.wPos = mul(unity_ObjectToWorld, v.vertex).xyz;
            o.oPos = v.vertex.xyz;
            UNITY_TRANSFER_SHADOW(o, v.texcoord);
            UNITY_TRANSFER_FOG(o, o.pos);
            return o;
        }

        // 程序化流动条纹（无需贴图就能出效果）
        inline float FlowProcedural(float2 uvt, float contrast, float phase)
        {
            float band = 0.5 + 0.5 * sin((uvt.x + uvt.y) * 6.2831853 + phase);
            band = pow(saturate(band), max(contrast, 0.001));
            // 连续低频噪声：既有变化，又不会在滚动时整格跳变
            float n = ValueNoise(uvt * 3.0);
            return saturate(band * lerp(1.0, 0.6 + n * 0.8, 0.35));
        }

        // 方向解析：
        //   基准角 = 本层角度（>=0 时）否则由 X/Y 速度向量反算 atan2
        //   最终角 = 基准角 + 全局 _Flow0AngleAll（<0 时按 0 处理，即不偏移）
        // 所以全局是「在各自方向基础上统一再转一个角度」，不是覆盖。
        inline float2 ResolveDir(float ownAngle, float2 speed)
        {
            float len = length(speed);
            if (_Flow0AngleAll < 0.0 && ownAngle < 0.0) return speed;   // 都没开，原样返回

            float base = (ownAngle >= 0.0)
                       ? ownAngle
                       : atan2(speed.y, speed.x) * 57.29577951;        // XY 向量 → 角度

            float r = (base + max(_Flow0AngleAll, 0.0)) * 0.0174532924;
            return float2(cos(r), sin(r)) * len;
        }

        inline float FlowLayer(float2 uv, float2 dir, float t, float scale)
        {
            float2 uvt = uv * float2(_Flow1TilingX, _Flow1TilingY) * scale - dir * t;
            float mapVal = tex2D(_Flow1Map, uvt).r;
            float procVal = FlowProcedural(uvt, _Flow1Contrast, 0.0);
            return saturate(lerp(mapVal, procVal, _Flow1Procedural));
        }

        // 第二层流动：独立贴图，黑像素( R=0 )自动屏蔽
        inline float FlowLayer2(float2 uv, float2 dir, float t)
        {
            float2 uvt = uv * float2(_Flow2TilingX, _Flow2TilingY) - dir * t;
            float mapVal = tex2D(_Flow2Map, uvt).r;
            return pow(saturate(mapVal), max(_Flow2Contrast, 0.001));
        }

        // 第三层流动：同第二层，再叠一张独立贴图
        inline float FlowLayer3(float2 uv, float2 dir, float t)
        {
            float2 uvt = uv * float2(_Flow3TilingX, _Flow3TilingY) - dir * t;
            float mapVal = tex2D(_Flow3Map, uvt).r;
            return pow(saturate(mapVal), max(_Flow3Contrast, 0.001));
        }

        inline float PulseValue(float axisPos, float t)
        {
            float head   = frac(t * _PulseSpeed);
            float ahead  = frac(axisPos - head + 1.0);
            float behind = 1.0 - ahead;
            float d      = min(ahead, behind);

            float w = max(_PulseSoftness, 0.001);
            float core = 1.0 - smoothstep(_PulseWidth, _PulseWidth + w, d);
            float trail = pow(saturate(1.0 - behind / max(_PulseTrail, 0.001)), 2.0) * _PulseTailPower;
            return core * _PulsePower + trail;
        }

        SurfaceData ComputeSurface(v2f i)
        {
            SurfaceData s;
            float t = _Time.y * _TimeScale;

            // 动态花纹共用坐标：0=UV（旧行为），1~4=物体空间投影，避开 UV 接缝
            float2 flowCoord = i.uv;
            if (_FlowCoordMode > 0.5)
            {
                float3 p = i.oPos * _FlowCoordScale;
                if      (_FlowCoordMode < 1.5) flowCoord = p.xy;
                else if (_FlowCoordMode < 2.5) flowCoord = p.yz;
                else if (_FlowCoordMode < 3.5) flowCoord = p.xz;
                else                           flowCoord = float2(p.y, length(p.xz));
            }

            float4 mainTex = tex2D(_MainTex, i.uv);
            s.albedo = mainTex * _Color;

            float mask = tex2D(_AlphaMask, i.uv).r;
            s.alpha = s.albedo.a * _Alpha * lerp(1.0, mask, _UseAlphaMask);

            float logo = tex2D(_EmissiveMap, i.uv).r;

            // ---- 流动光 ----
            float2 dir1 = ResolveDir(_Flow1Angle, float2(_Flow1SpeedX, _Flow1SpeedY));
            float flowA = FlowLayer(flowCoord, dir1, t, 1.0);
            float flow  = flowA;
            if (_Flow1TwoLayer > 0.5)
            {
                float flowB = FlowLayer(flowCoord, float2(-dir1.y, dir1.x), t * 0.7, 1.73);
                flow = saturate(flowA * 0.7 + flowB * 0.55);
            }
            float flowGate = lerp(1.0, logo, _Flow1UseEmissiveMask);

            s.emissive  = _EmissiveColor.rgb * (_EmissivePower * logo);
            s.emissive += _Flow1Color.rgb * (_Flow1Power * flow * flowGate);

            // ---- 第二层流动光（独立贴图，_Flow2Power = 0 时彻底跳过）----
            if (_Flow2Power > 0.001)
            {
                float flow2 = FlowLayer2(flowCoord, ResolveDir(_Flow2Angle, float2(_Flow2SpeedX, _Flow2SpeedY)), t);
                s.emissive += _Flow2Color.rgb * (_Flow2Power * flow2);
            }

            // ---- 第三层流动光（独立贴图，_Flow3Power = 0 时彻底跳过）----
            if (_Flow3Power > 0.001)
            {
                float flow3 = FlowLayer3(flowCoord, ResolveDir(_Flow3Angle, float2(_Flow3SpeedX, _Flow3SpeedY)), t);
                s.emissive += _Flow3Color.rgb * (_Flow3Power * flow3);
            }

            // ---- 脉冲 ----
            if (_PulsePower > 0.001)
            {
                float axisPos;
                if (_PulseAxis < 0.5)       axisPos = i.uv.y;
                else if (_PulseAxis < 1.5)  axisPos = i.uv.x;
                else if (_PulseAxis < 2.5)  axisPos = i.oPos.y;
                else if (_PulseAxis < 3.5)  axisPos = i.oPos.z;
                else                        axisPos = length(i.oPos);

                axisPos = axisPos * _PulseRepeat + _PulseOffset + _PulseStart;
                // 方向：0 = 正向（轴从 0 推向 1），1 = 反向
                float pulseF = PulseValue(axisPos, t);
                float pulseR = PulseValue(-axisPos, t);
                float pulse  = lerp(pulseF, pulseR, saturate(_PulseDir));
                // 光带形状贴图 × 出现区域遮罩（黑 = 该处没有脉冲）
                float pmap  = tex2D(_PulseMap, flowCoord).r;
                float pmask = tex2D(_PulseMask, flowCoord).r;
                s.emissive += _PulseColor.rgb * (pulse * pmap * pmask * lerp(1.0, logo, _PulseUseEmissiveMask));
            }

            // ---- 星点 ----
            if (_SparklePower > 0.001)
            {
                float2 suv  = flowCoord * _SparkleTiling;
                float2 cell = floor(suv);
                float h  = Hash21(cell);
                float tw = 0.5 + 0.5 * sin(t * _SparkleSpeed * 6.2831853 + h * 62.83);
                // 随机排布：把每个星点的中心在格内随机偏移，0 = 规整网格，1 = 最大打散
                float2 jitter = (float2(Hash21(cell + 13.7), Hash21(cell + 57.1)) - 0.5) * _SparkleRandom;
                float2 luv = frac(suv) - 0.5 - jitter;                 // 相对星点中心，约 ±0.5
                float r  = length(luv);
                float dot_ = 1.0 - smoothstep(0.0, max(_SparkleSize, 0.001), r);
                // 形状贴图：白图 = 圆形星点（行为不变）；给图则用该图形状裁切
                dot_ *= tex2D(_SparkleMap, saturate(luv + 0.5)).r;
                // 星点区域遮罩：黑 = 该处不出星点
                dot_ *= tex2D(_SparkleMask, flowCoord).r;
                float on = step(1.0 - _SparkleCut, h);
                s.emissive += _SparkleColor.rgb * (on * dot_ * tw * _SparklePower);
            }

            // ---- 边缘辉光 ----
            float3 N = normalize(i.wN);
            float3 V = normalize(_WorldSpaceCameraPos - i.wPos);
            // 法线突变（模型硬边）处淡出视角相关效果，避免换角度出现一条线
            float nJump = saturate((length(ddx(i.wN)) + length(ddy(i.wN))) * 4.0);
            float seamFade = 1.0 - nJump;
            float fres = pow(saturate(1.0 - saturate(dot(N, V))), max(_FresnelPower, 0.001));
            fres = saturate(_FresnelBias + _FresnelScale * fres);
            s.rim = _FresnelColor.rgb * (_FresnelColor.a * fres * seamFade);

            // ---- 材质球 MatCap：用视空间法线采样，加法叠到发光上 ----
            if (_MatCapPower > 0.001)
            {
                float3 vN   = mul((float3x3)UNITY_MATRIX_V, N);
                float2 mcUV = vN.xy / max(_MatCapSize, 0.01) * 0.5 + 0.5;   // Size 越小，球面高光越大
                s.emissive += tex2D(_MatCap, mcUV).rgb * (_MatCapPower * seamFade);
            }

            // ---- 全局效果遮罩：白 = 生效，黑 = 该像素所有效果全部关闭 ----
            float gmask = tex2D(_EffectMask, i.uv).r;
            s.emissive *= gmask;
            s.rim      *= gmask;
            s.fxmask    = gmask;

            return s;
        }

        inline void AlphaClip(float a)
        {
            clip(lerp(1.0, a - _Cutoff, _UseCutoff));
        }
        ENDCG
        // ====================================================================

        // 主 Pass：颜色 + 卡通光照 + 发光
        Pass
        {
            Name "FORWARD"
            Tags { "LightMode" = "ForwardBase" }

            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite [_ZWriteMode]
            Cull [_CullMode]

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            #pragma multi_compile_fwdbase
            #pragma multi_compile_fog

            float4 frag(v2f i) : SV_Target
            {
                SurfaceData s = ComputeSurface(i);
                AlphaClip(s.alpha);

                float3 N = normalize(i.wN);
                float3 L = normalize(_WorldSpaceLightPos0.xyz);
                float  ndl = dot(N, L);

                float w = max(1.0 - _ShadeToony, 0.01);
                float shade = smoothstep(_ShadeShift - w, _ShadeShift + w, ndl);

                float  atten = UNITY_SHADOW_ATTENUATION(i, i.wPos);
                float3 lightCol = _LightColor0.rgb * atten;
                float3 amb = UNITY_LIGHTMODEL_AMBIENT.rgb * _AmbientPower;

                float3 shadeTint = lerp(_ShadeColor.rgb, float3(1.0, 1.0, 1.0), shade);

                // 阴影 Ramp（AnotherRamp）：0=暗部 1=亮部；Axis 选横/竖采样
                float3 rampCol = float3(1.0, 1.0, 1.0);
                if (_ShadeRampUse > 0.001)
                {
                    float rampU = saturate(ndl * 0.5 + 0.5 + _ShadeRampBias);
                    float2 rampUV = lerp(float2(rampU, 0.5), float2(0.5, rampU), _ShadeRampDir);
                    rampCol = tex2D(_ShadeRamp, rampUV).rgb;
                }

                // 无 ramp：暗部只染环境光；启用 ramp：由 ramp 直接接管整体受光颜色
                float3 diffuseA = s.albedo.rgb * (amb * shadeTint + lightCol * shade);
                float3 diffuseB = s.albedo.rgb * (amb + lightCol) * rampCol;
                float3 diffuse = lerp(diffuseA, diffuseB, _ShadeRampUse);

                // 遮罩为黑处：连卡通明暗分界一起取消，只留平光底色
                float3 flatLit = s.albedo.rgb * (amb + lightCol);
                float3 col = lerp(flatLit, diffuse, s.fxmask) + s.emissive + s.rim;
                UNITY_APPLY_FOG(i.fogCoord, col);

                return float4(col, saturate(s.alpha));
            }
            ENDCG
        }

        // 附加发光 Pass：只叠加自发光，制造溢光/辉光
        Pass
        {
            Name "ADDGLOW"

            Blend One One
            ZWrite Off
            ZTest LEqual
            Cull [_CullMode]
            ColorMask RGB

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment fragAdd
            #pragma target 3.0
            #pragma multi_compile_fwdbase
            #pragma multi_compile_fog

            float4 fragAdd(v2f i) : SV_Target
            {
                if (_GlowPassPower < 0.001) return float4(0.0, 0.0, 0.0, 1.0);

                SurfaceData s = ComputeSurface(i);
                AlphaClip(s.alpha);

                float3 glow = (s.emissive + s.rim) * _GlowPassPower * saturate(s.alpha * 2.0);
                return float4(glow, 1.0);
            }
            ENDCG
        }

        // 阴影投射
        Pass
        {
            Name "SHADOWCASTER"
            Tags { "LightMode" = "ShadowCaster" }

            ZWrite On
            ZTest LEqual
            Cull [_CullMode]

            CGPROGRAM
            #pragma vertex vertShadow
            #pragma fragment fragShadow
            #pragma target 3.0
            #pragma multi_compile_shadowcaster

            struct v2fShadow
            {
                V2F_SHADOW_CASTER;
                float2 uv : TEXCOORD1;
            };

            v2fShadow vertShadow(appdata_t v)
            {
                v2fShadow o;
                UNITY_INITIALIZE_OUTPUT(v2fShadow, o);
                o.uv = TRANSFORM_TEX(v.texcoord, _MainTex);
                TRANSFER_SHADOW_CASTER_NORMALOFFSET(o)
                return o;
            }

            float4 fragShadow(v2fShadow i) : SV_Target
            {
                float4 c = tex2D(_MainTex, i.uv) * _Color;
                float mask = tex2D(_AlphaMask, i.uv).r;
                float a = c.a * _Alpha * lerp(1.0, mask, _UseAlphaMask);
                AlphaClip(a);
                SHADOW_CASTER_FRAGMENT(i)
            }
            ENDCG
        }
    }

    Fallback "Diffuse"
}
