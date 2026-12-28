using System.IO;
using Microsoft.Xna.Framework;
using Terraria;
using Terraria.DataStructures;
using Terraria.ID;
using Terraria.ModLoader;
using CelestialAerus.Effects;

namespace CelestialAerus.Projectiles
{
    /// <summary>
    /// Visual-only explosion burst for weapon hit effects. Neutral
    /// (friendly=false, hostile=false, damage=0) so it never collides;
    /// damage is applied separately by the hitting weapon. blastId and the
    /// visual seed sync through ExtraAI so every client renders the same
    /// weapon-colored blast. Auto-synced on spawn like any projectile.
    /// </summary>
    public class RadiantBurst : ModProjectile
    {
        public const int Life = 24;

        private BlastId _blastId;
        private int _seed;

        // The sprite is never rendered at runtime (PreDraw returns false;
        // WeaponBlastDraw renders the burst), but tML needs the texture to
        // exist. It sits in Textures/ as RadiantBurst.png.
        public override string Texture => "CelestialAerus/Textures/RadiantBurst";

        public override void SetDefaults()
        {
            Projectile.width = 8;
            Projectile.height = 8;
            Projectile.friendly = false;
            Projectile.hostile = false;
            Projectile.penetrate = -1;
            Projectile.timeLeft = Life;
            Projectile.tileCollide = false;
            Projectile.ignoreWater = true;
            Projectile.extraUpdates = 0;
        }

        public override void SendExtraAI(BinaryWriter writer)
        {
            writer.Write((byte)_blastId);
            writer.Write(_seed);
        }

        public override void ReceiveExtraAI(BinaryReader reader)
        {
            _blastId = (BlastId)reader.ReadByte();
            _seed = reader.ReadInt32();
        }

        public override void AI()
        {
            // Hover in place; the blast is purely visual and progress is
            // derived from remaining lifetime in PreDraw.
            Projectile.velocity = Vector2.Zero;
        }

        public override bool PreDraw(ref Color lightColor)
        {
            float progress = 1f - Projectile.timeLeft / (float)Life;
            BlastVisual visual = Effects.WeaponBlast.Get(_blastId);
            // Small hit burst by default; callers scale via ai[0] if needed.
            float radius = 60f + 40f * (Projectile.ai[0] > 0f ? Projectile.ai[0] : 0f);
            Effects.WeaponBlastDraw.Draw(Projectile.Center, progress, _seed, visual, radius);
            return false;
        }

        /// <summary>
        /// Spawns a synced visual burst. Call from the OWNER client only
        /// (pass the projectile's Projectile.owner) — the spawn packet
        /// carries it to every other client automatically.
        /// </summary>
        public static void Spawn(Vector2 position, BlastId blastId, int owner, int seed, float scale = 0f)
        {
            if (Main.dedServ || owner != Main.myPlayer)
                return;

            int type = ModContent.ProjectileType<RadiantBurst>();
            int index = Projectile.NewProjectile(
                Main.player[owner].GetSource_FromThis(),
                position, Vector2.Zero, type, 0, 0f,
                owner, ai0: scale);
            if (index >= 0 && index < Main.maxProjectiles)
            {
                if (Main.projectile[index].ModProjectile is RadiantBurst burst)
                {
                    burst._blastId = blastId;
                    burst._seed = seed;
                    burst.Projectile.netUpdate = true;
                }
            }
        }
    }
}
