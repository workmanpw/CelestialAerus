sampler uImage0 : register(s0);
sampler uImage1 : register(s1);
float3 uColor;
float3 uSecondaryColor;
float uOpacity;
float uSaturation;
float uRotation;
float uTime;
float4 uSourceRect;
float2 uWorldPosition;
float uDirection;
float3 uLightSource;
float2 uImageSize0;
float2 uImageSize1;
matrix uWorldViewProjection;
float4 uShaderSpecificData;

float Time;
float GlowRadius;
float4 GlowInnerColor;
float4 GlowOuterColor;
float GlowPulseSpeed;
float GlowPulseIntensity;
float GlowRotates;
float GlowRotationSpeed;

struct VertexShaderInput
{
    float4 Position : POSITION0;
    float4 Color : COLOR0;
    float2 TextureCoordinates : TEXCOORD0;
};

struct VertexShaderOutput
{
    float4 Position : SV_POSITION;
    float4 Color : COLOR0;
    float2 TextureCoordinates : TEXCOORD0;
};

VertexShaderOutput VertexShaderFunction(in VertexShaderInput input)
{
    VertexShaderOutput output = (VertexShaderOutput)0;
    output.Position = mul(input.Position, uWorldViewProjection);
    output.Color = input.Color;
    output.TextureCoordinates = input.TextureCoordinates;
    return output;
}

float4 PixelShaderFunction(VertexShaderOutput input) : COLOR0
{
    float4 texColor = tex2D(uImage0, input.TextureCoordinates);
    float2 d = input.TextureCoordinates - 0.5;
    // dot + sqrt is the dp2 path; length() costs a magic-number multiply.
    float centerDist = sqrt(dot(d, d));

    // Squared falloff to the rim. The pulse brightens the glow rather than
    // warping its radius, and the nebula fields below are drift-only (no
    // cross-waves), which is what fits ps_2_0's 64 arithmetic slots.
    float radialGradient = saturate(1.0 - centerDist * 2.0);
    radialGradient *= radialGradient;

    // Rim colour: the inner colour across the body easing into the outer
    // colour at the rim, then a much larger white-hot core than before,
    // so the bolt reads at a glance instead of as a flat disc.
    float4 glowColor = lerp(GlowInnerColor, GlowOuterColor, saturate(centerDist * 2.0));
    float4 finalColor = lerp(glowColor, float4(1.0, 1.0, 1.0, 1.0), saturate(1.0 - centerDist * 2.5) * 0.35);

    // Drifting nebula filaments, gated by GlowRotates.
    float nebula = sin(d.x * 20.0 + d.y * 18.0 + Time * 0.8 * GlowRotates) * 0.5 + 0.5;
    radialGradient *= 0.84 + 0.16 * nebula;
    radialGradient *= 1.0 - GlowPulseIntensity * 0.5 * (1.0 - sin(Time * GlowPulseSpeed));

    finalColor.rgb = texColor.rgb + (finalColor.rgb - texColor.rgb) * radialGradient;
    finalColor.a = texColor.a;

    return finalColor * input.Color;
}

technique Technique1
{
    pass CelestialPass
    {
        VertexShader = compile vs_2_0 VertexShaderFunction();
        PixelShader = compile ps_2_0 PixelShaderFunction();
    }
}
