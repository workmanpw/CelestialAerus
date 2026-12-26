using Microsoft.Xna.Framework;

namespace CelestialAerus.Effects
{
    /// <summary>
    /// Identifies which weapon's explosion shader/palette a blast uses.
    /// Serialized as a byte through ExtraAI on blast/burst projectiles.
    /// </summary>
    public enum BlastId : byte
    {
        None = 0,
        AncientHatchet = 1,
        Andromeda = 2,
        Ark = 3,
        CelestialAerus = 4,
        Tempest = 5,
        Cosmosis = 6,
        Firstlight = 7,
        Nebula = 8,
        Laser = 9,
        Empyrean = 10,
        // Shared/generic blasts
        Fireball = 11,
        TCA = 12,
        Count = 13
    }

    /// <summary>
    /// Everything needed to draw one weapon's explosion: shader asset name
    /// plus its color palette. Colors are HDR-ish (may exceed 1.0) for pop.
    /// </summary>
    public struct BlastVisual
    {
        public string Shader;
        public Color Edge;    // outer fire/gas color
        public Color Core;    // hot center color
        public Color Accent;  // secondary accent (rays, rings, shards)
        public Color Glow;    // soft halo color
        public float Intensity;
    }

    /// <summary>
    /// Registry mapping BlastId -> shader + palette. Every weapon gets a
    /// fully custom blast shader (Effects/Blast/*.fx); the palette feeds the
    /// shader's color parameters so one shader file still respects each
    /// weapon's identity.
    /// </summary>
    public static class WeaponBlast
    {
        private static readonly BlastVisual[] _visuals = new BlastVisual[(int)BlastId.Count];
        private static bool _initialized;

        public static BlastVisual Get(BlastId id)
        {
            EnsureInitialized();
            if (id <= BlastId.None || id >= BlastId.Count)
                id = BlastId.Fireball;
            return _visuals[(int)id];
        }

        private static void EnsureInitialized()
        {
            if (_initialized)
                return;
            _initialized = true;

            // Ancient Hatchet — roaring orange fire.
            Set(BlastId.AncientHatchet, "BlastAncientHatchet",
                new Color(190, 45, 0), new Color(255, 190, 70), new Color(255, 120, 20),
                new Color(255, 110, 30), 1.2f);

            // Andromeda's Wrath — red-orange galaxy nova.
            Set(BlastId.Andromeda, "BlastAndromeda",
                new Color(140, 20, 10), new Color(255, 140, 50), new Color(255, 70, 30),
                new Color(255, 90, 40), 1.25f);

            // Ark of the Celestials — radiant gold/white halo burst.
            Set(BlastId.Ark, "BlastArk",
                new Color(120, 80, 200), new Color(255, 235, 170), new Color(200, 160, 255),
                new Color(190, 140, 255), 1.1f);

            // Celestial Aerus — supernova fireball, cosmic violet core.
            Set(BlastId.CelestialAerus, "BlastCelestialAerus",
                new Color(90, 30, 160), new Color(255, 210, 120), new Color(160, 90, 255),
                new Color(140, 80, 255), 1.3f);

            // Celestial Tempest — storm lightning, electric teal.
            Set(BlastId.Tempest, "BlastTempest",
                new Color(10, 90, 80), new Color(190, 255, 235), new Color(80, 220, 200),
                new Color(60, 200, 190), 1.2f);

            // Cosmosis — imploding violet accretion swirl.
            Set(BlastId.Cosmosis, "BlastCosmosis",
                new Color(70, 20, 140), new Color(220, 140, 255), new Color(150, 60, 255),
                new Color(130, 70, 255), 1.25f);

            // Firstlight — warm beacon starburst.
            Set(BlastId.Firstlight, "BlastFirstlight",
                new Color(160, 90, 20), new Color(255, 240, 190), new Color(255, 200, 90),
                new Color(255, 210, 110), 1.15f);

            // Nebula Blaze — pink/purple gas shatter.
            Set(BlastId.Nebula, "BlastNebula",
                new Color(120, 30, 110), new Color(255, 150, 220), new Color(200, 80, 220),
                new Color(190, 90, 255), 1.2f);

            // Space Laser Remote — cold beam collapse, red-white core.
            Set(BlastId.Laser, "BlastLaser",
                new Color(120, 10, 10), new Color(255, 240, 235), new Color(255, 60, 50),
                new Color(255, 90, 80), 1.3f);

            // Thread of the Empyrean — rainbow shard burst.
            Set(BlastId.Empyrean, "BlastEmpyrean",
                new Color(120, 40, 200), new Color(255, 255, 255), new Color(255, 255, 255),
                new Color(255, 255, 255), 1.2f);

            // Celestial Fireball — generic disco fire (shared by Ark/Aerus/Hatchet
            // when untagged), ember-red edge so it still reads as fire.
            Set(BlastId.Fireball, "BlastFireball",
                new Color(160, 30, 120), new Color(255, 220, 120), new Color(255, 120, 200),
                new Color(255, 140, 60), 1.2f);

            // Thrown Celestial Aerus stick blast — cosmic violet-gold.
            Set(BlastId.TCA, "BlastTCA",
                new Color(70, 25, 140), new Color(255, 225, 140), new Color(190, 120, 255),
                new Color(150, 90, 255), 1.25f);
        }

        private static void Set(BlastId id, string shader,
            Color edge, Color core, Color accent, Color glow, float intensity)
        {
            _visuals[(int)id] = new BlastVisual
            {
                Shader = shader,
                Edge = edge,
                Core = core,
                Accent = accent,
                Glow = glow,
                Intensity = intensity
            };
        }
    }
}
