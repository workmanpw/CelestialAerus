matrix uWorldViewProjection;

float Time;
float4 TrailStartColor;
float4 TrailEndColor;
float TrailPulseSpeed;
float TrailPulseIntensity;

struct VertexShaderInput
{
    float4 Position : POSITION0;
    float4 Color : COLOR0;
    float3 TextureCoordinates : TEXCOORD0;
};

struct VertexShaderOutput
{
    float4 Position : SV_POSITION;
    float4 Color : COLOR0;
    float3 TextureCoordinates : TEXCOORD0;
};

VertexShaderOutput VertexShaderFunction(VertexShaderInput input)
{
    VertexShaderOutput output = (VertexShaderOutput)0;
    output.Position = mul(input.Position, uWorldViewProjection);
    output.Color = input.Color;
    output.TextureCoordinates = input.TextureCoordinates;
    return output;
}

float4 PixelShaderFunction(VertexShaderOutput input) : COLOR0
{
    float along = min(max(input.TextureCoordinates.x, 0.0), 1.0);

    // VertexStrip coordinates. x: 0 = tail, 1 = projectile head.
    // y: pixel-space distance across the strip, z: full strip width.
    float fullWidth = max(input.TextureCoordinates.z, 0.0001);
    float across = abs(input.TextureCoordinates.y / fullWidth - 0.5) * 2.0;
    float edge = max(1.0 - across, 0.0);

    // Rounded tube cross-section: the soft shoulder dies out at the rim
    // instead of ending in a hard edge, and a bright spine runs down the
    // middle of the ribbon so it reads as a wire of light, not a flat band.
    float body = edge * edge * (1.5 - edge * 0.5);
    float core = max(1.0 - across * 2.2, 0.0);
    core *= core;

    // The head is always the brightest point. The taper term does that on
    // its own: the vertex alpha already fades toward the tail, so this only
    // has to fall off from the head and never be allowed to dim the head.
    float headHeat = along * along;

    // Flow: the pulse rides from the head down the tail.
    float phase = Time * TrailPulseSpeed;
    float pulse = sin(phase + along * 8.0) * TrailPulseIntensity + (1.0 - TrailPulseIntensity);
    pulse = max(pulse, 0.0);

    float brightness = body * pulse + core * (0.35 + 0.45 * headHeat);

    float4 trailColor = lerp(TrailEndColor, TrailStartColor, along);
    float3 color = trailColor.rgb * input.Color.rgb * (1.0 + core * 0.3 * headHeat);
    return float4(color, input.Color.a * brightness);
}

technique Technique1
{
    pass CelestialPass
    {
        VertexShader = compile vs_2_0 VertexShaderFunction();
        PixelShader = compile ps_2_0 PixelShaderFunction();
    }
}
