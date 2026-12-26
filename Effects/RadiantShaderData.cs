using System.Collections.Generic;
using Microsoft.Xna.Framework;
using Microsoft.Xna.Framework.Graphics;
using ReLogic.Content;
using Terraria;
using Terraria.ModLoader;

namespace CelestialAerus.Effects
{
    /// <summary>
    /// Cached wrapper around a loaded shader Effect, modeled on Radiance's
    /// ReloadableShaderData: the EffectParameter dictionary is built once so
    /// parameter lookup is O(1) instead of Effect.Parameters[name]'s linear
    /// scan on every draw. Apply() feeds uTime/Time and binds the texture
    /// slots directly on the GraphicsDevice, then applies the first pass.
    /// </summary>
    public sealed class RadiantShaderData
    {
        private readonly Effect _effect;
        private readonly Dictionary<string, EffectParameter> _parameters;
        private readonly Asset<Texture2D>[] _textures = new Asset<Texture2D>[4];
        private readonly string[] _texturePaths = new string[4];

        public Effect Effect => _effect;
        public bool IsValid => _effect != null;

        public RadiantShaderData(string shaderName)
        {
            Asset<Effect> asset = null;
            try { asset = ShaderManager.GetShader(shaderName); } catch { }
            try { _effect = asset?.Value; } catch { _effect = null; }
            if (_effect == null)
                return;

            _parameters = new Dictionary<string, EffectParameter>();
            foreach (EffectParameter p in _effect.Parameters)
                _parameters[p.Name] = p;
        }

        public EffectParameter this[string name]
        {
            get
            {
                if (_parameters == null)
                    return null;
                _parameters.TryGetValue(name, out EffectParameter p);
                return p;
            }
        }

        /// <summary>Bind a vanilla Main.Assets texture to a slot (0-3).</summary>
        public void UseImage(int index, string path)
        {
            if (index < 0 || index >= 4 || _texturePaths[index] == path)
                return;
            _texturePaths[index] = path;
            try { _textures[index] = Main.Assets.Request<Texture2D>(path, AssetRequestMode.ImmediateLoad); }
            catch { _textures[index] = null; }
        }

        /// <summary>Bind a mod/asset texture to a slot (0-3).</summary>
        public void UseImage(int index, Asset<Texture2D> texture)
        {
            if (index < 0 || index >= 4)
                return;
            _textures[index] = texture;
            _texturePaths[index] = null;
        }

        /// <summary>Feed time + bound textures, then apply the first pass.</summary>
        public void Apply()
        {
            if (_effect == null)
                return;
            try
            {
                this["uTime"]?.SetValue(Main.GlobalTimeWrappedHourly);
                this["Time"]?.SetValue(Main.GlobalTimeWrappedHourly);

                // Custom vertex shaders bypass SpriteBatch's built-in
                // transform — feed world→clip ourselves (same convention as
                // SafeShaderDraw).
                var vp = Main.graphics.GraphicsDevice.Viewport;
                var ortho = Matrix.CreateOrthographicOffCenter(0, vp.Width, vp.Height, 0, 0, 1);
                this["uWorldViewProjection"]?.SetValue(Main.GameViewMatrix.TransformationMatrix * ortho);
            }
            catch { }

            try
            {
                GraphicsDevice device = Main.graphics.GraphicsDevice;
                for (int i = 0; i < 4; i++)
                {
                    Asset<Texture2D> tex = _textures[i];
                    if (tex != null)
                    {
                        try { device.Textures[i] = tex.Value; } catch { }
                    }
                }
            }
            catch { }

            try { _effect.CurrentTechnique.Passes[0].Apply(); }
            catch { }
        }
    }
}
