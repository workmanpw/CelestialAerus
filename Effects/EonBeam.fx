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
float BeamLength;
float BeamWidth;
float BeamIntensity;
float4 BeamCoreColor;
float4 BeamEdgeColor;
float BeamPulseSpeed;
float BeamFlickers;
float BeamFlickerIntensity;
float BeamSpinSpeed;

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

    // Smooth radial bloom: brightest at the centre, easing to the rim.
    float2 centered = input.TextureCoordinates - 0.5;
    float g = saturate(1.0 - length(centered) * 2.0);

    // Energy flows diagonally across the blade, so the motion is not
    // locked to a single vertical line. Both the continuous pulse and the
    // corkscrew helix are folded into one brightness term so the surface
    // highlight comes for free. No pow()/atan2: fxc's constant folder
    // turns those into NaN immediates at in-process compile time.
    float flow = input.TextureCoordinates.x + input.TextureCoordinates.y;
    float pulseFlow = sin(Time * BeamPulseSpeed + flow * 12.0) * 0.5 + 0.5;
    float strand = sin(flow * 20.0 + Time * BeamSpinSpeed * 5.0);
    float gate = saturate(BeamFlickers);

    // Flicker gate: 0 keeps the beam steady; when on, fast noise eases
    // the brightness so the blade reads as violently unstable.
    float n = sin(Time * 37.0 + flow * 11.0);
    float flicker = 1.0 - BeamFlickerIntensity * n * gate;

    float4 beamColor = lerp(BeamEdgeColor, BeamCoreColor, g);
    beamColor.rgb *= ((0.6 + pulseFlow * 0.4) * max(BeamIntensity, 0.0) * flicker
        + strand * strand * gate * 0.35);

    // Replace the sprite inside the bloom, keeping its silhouette (and so
    // its alpha) intact.
    float4 finalColor = lerp(texColor, beamColor, g * g);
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
