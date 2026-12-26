using System;
using System.Collections.Generic;
using Microsoft.Xna.Framework;
using Microsoft.Xna.Framework.Graphics;
using Terraria;
using Terraria.GameContent;

namespace CelestialAerus.Effects
{
    /// <summary>
    /// Draws a weapon's explosion as a single scaled quad through its custom
    /// blast shader (Effects/Blast/*.fx). Follows Radiance's technique: the
    /// shader does ALL the shaping — the draw code only supplies progress,
    /// seed, palette colors, and size.
    ///
    /// Safety: every shader access is guarded. If the shader is missing or
    /// fails, the blast degrades to a soft HaloDraw glow — a cosmetic effect
    /// must never break the frame or leave SpriteBatch in a bad state.
    /// </summary>
    public static class WeaponBlastDraw
    {
        private const int NoiseSize = 256;

        private static readonly Dictionary<string, RadiantShaderData> _shaders =
            new Dictionary<string, RadiantShaderData>();
        private static Texture2D _noise;

        /// <summary>
        /// Draws the blast at a WORLD position (call inside a PreDraw where
        /// the SpriteBatch uses GameViewMatrix.TransformationMatrix).
        /// progress: 0 = ignition, 1 = fully faded. seed: deterministic
        /// per-blast variation (same seed renders identically on all clients).
        /// radius: peak blast radius in pixels.
        /// </summary>
        public static void Draw(Vector2 worldCenter, float progress, int seed,
            BlastVisual visual, float radius)
        {
            if (Main.dedServ)
                return;

            progress = MathHelper.Clamp(progress, 0f, 1f);
            if (progress <= 0f || progress >= 1f || radius <= 0f)
                return;

            RadiantShaderData shader = GetShader(visual.Shader);
            if (shader == null || !shader.IsValid)
            {
                // Graceful fallback: soft glow so the blast is still visible.
                float fallbackFade = 1f - progress;
                HaloDraw.Draw(worldCenter, radius * 0.45f * (0.4f + 0.6f * progress),
                    visual.Glow, fallbackFade * 0.55f);
                return;
            }

            // Ease-out expansion + linear fade, matching Radiance's blast curve.
            float expand = 1f - (1f - progress) * (1f - progress);
            float fade = 1f - progress;
            float size = radius * (0.25f + 0.75f * expand);
            float alpha = MathHelper.Clamp(fade * visual.Intensity, 0f, 1f);

            Texture2D tex = null;
            try { tex = TextureAssets.MagicPixel.Value; } catch { }
            if (tex == null)
                return;

            bool batchEnded = false;
            bool batchRestarted = false;
            try
            {
                try { Main.spriteBatch.End(); batchEnded = true; } catch { }
                Main.spriteBatch.Begin(SpriteSortMode.Immediate, BlendState.Additive,
                    SamplerState.LinearClamp, DepthStencilState.None, Main.Rasterizer,
                    shader.Effect, Main.GameViewMatrix.TransformationMatrix);
                batchRestarted = true;

                // Feed params + apply the pass INSIDE the batch, after Begin.
                try
                {
                    shader["uProgress"]?.SetValue(progress);
                    shader["uSeed"]?.SetValue(seed);
                    shader["uColorEdge"]?.SetValue(visual.Edge.ToVector4());
                    shader["uColorCore"]?.SetValue(visual.Core.ToVector4());
                    shader["uColorAccent"]?.SetValue(visual.Accent.ToVector4());
                    shader["uColorGlow"]?.SetValue(visual.Glow.ToVector4());
                    shader["uIntensity"]?.SetValue(visual.Intensity);
                    shader.Apply();
                }
                catch { }

                // Noise texture for shaders that erode their shapes with it.
                Texture2D noise = GetNoise();
                if (noise != null)
                {
                    try { Main.graphics.GraphicsDevice.Textures[1] = noise; } catch { }
                }

                float scale = size / tex.Width;
                Main.spriteBatch.Draw(tex, worldCenter, null,
                    new Color(255, 255, 255, (byte)(alpha * 255f)),
                    0f, tex.Size() / 2f, scale, SpriteEffects.None, 0f);
            }
            catch
            {
                // Cosmetic effect — drop this blast for one frame rather than
                // risk leaving the batch in Immediate+effect state.
            }
            finally
            {
                if (batchEnded)
                {
                    if (batchRestarted)
                    {
                        try { Main.spriteBatch.End(); } catch { }
                    }
                    try
                    {
                        Main.spriteBatch.Begin(SpriteSortMode.Deferred, BlendState.AlphaBlend,
                            Main.DefaultSamplerState, DepthStencilState.None, Main.Rasterizer,
                            null, Main.GameViewMatrix.TransformationMatrix);
                    }
                    catch { }
                }
            }
        }

        private static RadiantShaderData GetShader(string name)
        {
            if (string.IsNullOrEmpty(name))
                return null;
            // Blast shaders live under Effects/Blast/.
            string path = name.Contains("/") ? name : "Blast/" + name;
            if (_shaders.TryGetValue(path, out RadiantShaderData cached))
                return cached;

            RadiantShaderData data = null;
            try
            {
                // Ensure the asset is loaded through ShaderManager's cache.
                ShaderManager.LoadShader(path);
                data = new RadiantShaderData(path);
            }
            catch { data = null; }

            _shaders[path] = data;
            return data;
        }

        /// <summary>
        /// Deterministic value-noise texture generated once at runtime —
        /// used by blast shaders for flame/gas erosion. No asset dependency.
        /// </summary>
        private static Texture2D GetNoise()
        {
            if (_noise != null && !_noise.IsDisposed)
                return _noise;

            try
            {
                GraphicsDevice device = Main.graphics?.GraphicsDevice;
                if (device == null)
                    return null;

                Color[] data = new Color[NoiseSize * NoiseSize];
                var rand = new Random(1337);
                float[,] grid = new float[17, 17];
                for (int y = 0; y < 17; y++)
                    for (int x = 0; x < 17; x++)
                        grid[x, y] = (float)rand.NextDouble();

                for (int y = 0; y < NoiseSize; y++)
                {
                    for (int x = 0; x < NoiseSize; x++)
                    {
                        float gx = x / (float)NoiseSize * 16f;
                        float gy = y / (float)NoiseSize * 16f;
                        int x0 = (int)gx, y0 = (int)gy;
                        float fx = gx - x0, fy = gy - y0;
                        fx = fx * fx * (3f - 2f * fx);
                        fy = fy * fy * (3f - 2f * fy);

                        float n00 = grid[x0 % 16, y0 % 16];
                        float n10 = grid[(x0 + 1) % 16, y0 % 16];
                        float n01 = grid[x0 % 16, (y0 + 1) % 16];
                        float n11 = grid[(x0 + 1) % 16, (y0 + 1) % 16];

                        float v = (n00 * (1 - fx) + n10 * fx) * (1 - fy)
                                + (n01 * (1 - fx) + n11 * fx) * fy;
                        byte b = (byte)(v * 255f);
                        data[y * NoiseSize + x] = new Color(b, b, b, 255);
                    }
                }

                _noise = new Texture2D(device, NoiseSize, NoiseSize);
                _noise.SetData(data);
                return _noise;
            }
            catch
            {
                return null;
            }
        }

        /// <summary>
        /// Releases cached GPU resources. Called from ShaderManager.Unload().
        /// Texture disposal MUST run on the main thread.
        /// </summary>
        public static void Dispose()
        {
            _shaders.Clear();
            Texture2D noise = _noise;
            _noise = null;
            if (noise != null && !noise.IsDisposed)
            {
                Main.QueueMainThreadAction(() =>
                {
                    if (!noise.IsDisposed)
                        noise.Dispose();
                });
            }
        }
    }
}
