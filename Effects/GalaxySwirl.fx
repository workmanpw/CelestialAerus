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
float SwirlIntensity;
float4 SwirlColor1;
float4 SwirlColor2;
float4 SwirlColor3;
float SwirlSpeed;
float SwirlArms;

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
    float4 color = input.Color;
    float2 coords = input.TextureCoordinates;
    float4 texColor = tex2D(uImage0, coords);

    float2 coord = coords - float2(0.5, 0.5);
    float radius = length(coord);
    float invRadius = 1.0 / max(radius, 0.03);

    // Approximate the polar angle with y / (|x| + |y|): a cheap monotonic
    // stand-in for atan2 that is smooth and continuous everywhere in the
    // disc. 1/(|x|) was the old stand-in and gave the effect its radial
    // ridges; this value runs continuously around the centre instead.
    float angle = coord.y * invRadius / (abs(coord.x) * invRadius + abs(coord.y) * invRadius + 0.001);
    // Smoothstep flattens the arms toward the core so they do not pinch.
    angle *= smoothstep(0.02, 0.18, radius);

    // Logarithmic spiral: the arms wind tighter toward the centre. Time
    // scrolls the pattern inward, the way a galaxy rotates.
    float logRadius = log(max(radius, 0.02));
    float arms = max(SwirlArms, 1.0);
    float spiral = arms * (logRadius * 2.2 - angle + Time * SwirlSpeed * 0.55);
    float armPattern = sin(spiral) * 0.5 + 0.5;
    // Asymmetric profile: narrow bright arm, wide dark gap between them.
    armPattern = smoothstep(0.15, 0.9, armPattern);

    float dg = saturate(1.0 - radius * 2.0);
    float discGradient = pow(dg, 2.0);

    // Disk-to-gap colour: deepest colour at the core, second colour across
    // the disc, third colour on the bright filaments of each arm.
    float4 galaxyColor = lerp(SwirlColor1, SwirlColor2, saturate(radius * 2.5));
    galaxyColor = lerp(galaxyColor, SwirlColor3, armPattern * 0.7);

    float cg = pow(saturate(1.0 - radius * 4.0), 2.0);
    galaxyColor.rgb += float3(1.0, 1.0, 1.0) * cg * 0.6;

    galaxyColor *= max(SwirlIntensity, 0.0) * (0.55 + armPattern * 0.45);

    float4 finalColor;
    finalColor.rgb = texColor.rgb + (galaxyColor.rgb - texColor.rgb) * discGradient;
    finalColor.a = texColor.a;

    return finalColor * color;
}

technique Technique1
{
    pass CelestialPass
    {
        VertexShader = compile vs_2_0 VertexShaderFunction();
        PixelShader = compile ps_2_0 PixelShaderFunction();
    }
}
