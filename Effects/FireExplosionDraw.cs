using System;
using Microsoft.Xna.Framework;
using Microsoft.Xna.Framework.Graphics;
using Terraria;
using Terraria.ModLoader;

namespace CelestialAerus.Effects
{
    /// <summary>
    /// Draws a layered "realistic fire" explosion using the CelestialFlame
    /// shader. The shader itself is untouched — the fire look comes from
    /// composing many flame sprites (outer ring, mid flames, white-hot
    /// core, optional cosmic halo) in draw code. All layers expand, rise,
    /// flicker, and fade together over the caller's progress value.
    ///
    /// Determinism: every per-flame value comes from `seed` + index (see
    /// Hash) and Main.GlobalTimeWrappedHourly — never Main.rand — so all
    /// clients render the same explosion.
    /// </summary>
    public static class FireExplosionDraw
    {
        private const int OuterFlames = 6;
        private const int MidFlames = 4;
        private const int CoreFlames = 2;

        private static Texture2D FireTexture
        {
            get
            {
                try
                {
                    return ModContent.Request<Texture2D>("CelestialAerus/Textures/CelestialFireball").Value;
                }
                catch
                {
                    return null;
                }
            }
        }

        /// <summary>
        /// Draws the explosion at a world position.
        /// progress: 0 = just ignited, 1 = fully faded.
        /// seed: any int — identical seeds render identically on every client.
        /// </summary>
        public static void Draw(Vector2 worldCenter, float progress, int seed,
            Color edgeColor, Color coreColor, Color haloColor, bool cosmicHalo)
        {
            if (Main.dedServ)
                return;

            progress = MathHelper.Clamp(progress, 0f, 1f);
            if (progress <= 0f || progress >= 1f)
                return;

            Texture2D tex = FireTexture;
            if (tex == null)
                return;

            Vector2 center = worldCenter - Main.screenPosition;
            float time = Main.GlobalTimeWrappedHourly;
            // Ease-out expansion: fast at first, then settles.
            float expand = 1f - (1f - progress) * (1f - progress);
            float fade = 1f - progress;
            float halfW = tex.Width * 0.5f;

            if (cosmicHalo)
            {
                DrawHalo(center, tex, halfW, expand, fade, time, haloColor);
            }

            // Outer ring: deep colors, widest spread, lowest alpha — the
            // body of the fireball.
            DrawFlameLayer(center, tex, halfW, expand, fade, time, seed,
                OuterFlames, edgeColor, coreColor,
                spreadBase: 30f, spreadGrow: 130f,
                sizeBase: 34f, sizeGrow: 36f,
                alpha: 0.5f, flameSpeed: 4.5f, distortion: 1.6f, intensity: 1.25f);

            // Mid flames: brighter, tighter, more opaque.
            DrawFlameLayer(center, tex, halfW, expand, fade, time, seed,
                MidFlames, Color.Lerp(edgeColor, Color.White, 0.35f), Color.Lerp(coreColor, Color.White, 0.45f),
                spreadBase: 16f, spreadGrow: 80f,
                sizeBase: 22f, sizeGrow: 26f,
                alpha: 0.65f, flameSpeed: 6f, distortion: 1.4f, intensity: 1.45f);

            // White-hot core: smallest, brightest, fastest flicker.
            DrawFlameLayer(center, tex, halfW, expand, fade, time, seed,
                CoreFlames, Color.Lerp(coreColor, Color.White, 0.6f), new Color(255, 246, 214),
                spreadBase: 0f, spreadGrow: 30f,
                sizeBase: 13f, sizeGrow: 18f,
                alpha: 0.9f, flameSpeed: 8f, distortion: 1.1f, intensity: 1.7f);
        }

        // Wide soft cosmic glow under the flames (TCA's explosion only).
        private static void DrawHalo(Vector2 center, Texture2D tex, float halfW,
            float expand, float fade, float time, Color haloColor)
        {
            float haloScale = (70f + 190f * expand) / halfW;
            SafeShaderDraw.DrawWithShader("CosmicGlow",
                () => Main.spriteBatch.Draw(tex, center, null,
                    new Color(1f, 1f, 1f, fade * 0.7f), time * 0.4f,
                    tex.Size() / 2f, haloScale, SpriteEffects.None, 0f),
                effect =>
                {
                    SafeShaderDraw.Set(effect, "GlowRadius", 90f);
                    SafeShaderDraw.Set(effect, "GlowInnerColor", haloColor);
                    SafeShaderDraw.Set(effect, "GlowOuterColor", Color.Lerp(haloColor, Color.Black, 0.5f));
                    SafeShaderDraw.Set(effect, "GlowPulseSpeed", 6f);
                    SafeShaderDraw.Set(effect, "GlowPulseIntensity", 0.35f);
                    SafeShaderDraw.Set(effect, "GlowRotates", 1f);
                    SafeShaderDraw.Set(effect, "GlowRotationSpeed", 0.8f);
                });
        }

        // One ring of flame sprites. Each flame is rotated so the shader's
        // upward flame points away from the blast center, then drifts up
        // and spreads as the explosion expands.
        private static void DrawFlameLayer(Vector2 center, Texture2D tex, float halfW,
            float expand, float fade, float time, int seed, int count,
            Color edgeColor, Color coreColor,
            float spreadBase, float spreadGrow, float sizeBase, float sizeGrow,
            float alpha, float flameSpeed, float distortion, float intensity)
        {
            for (int i = 0; i < count; i++)
            {
                float h1 = Hash(seed, i);
                float h2 = Hash(seed, i + 1000);

                float angle = h1 * MathHelper.TwoPi;
                float dirX = (float)Math.Cos(angle);
                float dirY = (float)Math.Sin(angle);

                // Sprite "up" is the flame direction; rotate it along the
                // radial, with a per-flame wobble and slow spin.
                float rotation = angle + MathHelper.PiOver2
                    + (h2 - 0.5f) * 0.8f
                    + time * (h1 > 0.5f ? 0.6f : -0.6f);

                float spread = (spreadBase + spreadGrow * expand) * (0.55f + 0.9f * h2);
                float rise = (8f + 55f * (1f - fade)) * (0.4f + 0.6f * h1);
                Vector2 pos = center + new Vector2(dirX, dirY) * spread + new Vector2(0f, -rise);

                float flick = 0.78f + 0.22f * (float)Math.Sin(time * (18f + 10f * h2) + h1 * 40f);
                float pulse = 1f + 0.08f * (float)Math.Sin(time * 13f + h2 * 30f);
                float scale = ((sizeBase + sizeGrow * expand) * pulse) / halfW;
                float a = MathHelper.Clamp(alpha * fade * flick, 0f, 1f);

                SafeShaderDraw.DrawWithShader("CelestialFlame",
                    () => Main.spriteBatch.Draw(tex, pos, null,
                        new Color(1f, 1f, 1f, a), rotation,
                        tex.Size() / 2f, scale, SpriteEffects.None, 0f),
                    effect =>
                    {
                        SafeShaderDraw.Set(effect, "FlameIntensity", intensity);
                        SafeShaderDraw.Set(effect, "FlameDistortion", distortion);
                        SafeShaderDraw.Set(effect, "FlameCoreColor", coreColor);
                        SafeShaderDraw.Set(effect, "FlameEdgeColor", edgeColor);
                        SafeShaderDraw.Set(effect, "FlameSpeed", flameSpeed);
                    });
            }
        }

        // Deterministic per-flame pseudo-random in [0,1) — same seed+index
        // gives the same value on every client (unlike Main.rand).
        private static float Hash(int seed, int i)
        {
            uint h = (uint)(seed * 374761393 + i * 668265263);
            h = (h ^ (h >> 13)) * 1274126177u;
            return (h & 0xFFFFFF) / (float)0xFFFFFF;
        }
    }
}
