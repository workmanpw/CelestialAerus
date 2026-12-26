using System.IO;
using Microsoft.Xna.Framework;
using Terraria;
using Terraria.ModLoader;
using CelestialAerus.Effects;

namespace CelestialAerus.Projectiles
{
    /// <summary>
    /// Fire explosion spawned by CelestialFireball on hit. Neutral
    /// (friendly=false, hostile=false) so the projectile itself collides
    /// with nothing — damage is dealt as a one-time AoE burst in AI,
    /// the same pattern as ThrownCelestialAerus.TriggerExplosion.
    /// Drawn entirely by FireExplosionDraw through the CelestialFlame
    /// shader — PreDraw always returns false so the sprite never renders.
    /// </summary>
    public class CelestialFireExplosion : ModProjectile
    {
        private const int ExplosionTicks = 45;   // matches TCA's burst length
        private const float ExplosionRadius = 140f;

        private bool burstDone = false;
        private BlastId _blastId = BlastId.Fireball;

        public override string Texture => "CelestialAerus/Textures/CelestialFireball";

        public override void SetDefaults()
        {
            Projectile.width = 36;
            Projectile.height = 36;
            Projectile.scale = 1f;
            Projectile.aiStyle = -1;
            Projectile.friendly = false;
            Projectile.hostile = false;
            Projectile.damage = 0;
            Projectile.tileCollide = false;
            Projectile.ignoreWater = true;
            Projectile.timeLeft = ExplosionTicks;
        }

        public override void SendExtraAI(BinaryWriter writer)
            => writer.Write((byte)_blastId);

        public override void ReceiveExtraAI(BinaryReader reader)
            => _blastId = (BlastId)reader.ReadByte();

        /// <summary>Set by the spawning projectile before netUpdate.</summary>
        public BlastId BlastId
        {
            get => _blastId;
            set => _blastId = value;
        }

        public override void AI()
        {
            // One-time AoE burst, owner client only — SimpleStrikeNPC
            // applies the damage through the normal pipeline, so nothing
            // here needs netUpdate.
            if (burstDone || Projectile.owner != Main.myPlayer)
                return;
            burstDone = true;

            foreach (NPC npc in Main.npc)
            {
                if (!npc.active || !npc.CanBeChasedBy())
                    continue;
                if (Vector2.Distance(Projectile.Center, npc.Center) > ExplosionRadius)
                    continue;
                int dir = npc.Center.X >= Projectile.Center.X ? 1 : -1;
                npc.SimpleStrikeNPC(Projectile.damage, dir, false, 4f, DamageClass.Melee);
            }
        }

        public override bool PreDraw(ref Color lightColor)
        {
            float progress = 1f - (float)Projectile.timeLeft / ExplosionTicks;

            // Weapon-unique blast shader (Radiance technique): the palette
            // comes from the weapon registry so every weapon's explosion
            // looks different even though they share the draw pipeline.
            BlastVisual visual = WeaponBlast.Get(_blastId);
            WeaponBlastDraw.Draw(Projectile.Center, progress, Seed(), visual, 160f);
            return false;
        }

        // Deterministic seed from the spawn position — identical on every
        // client because the spawn packet carries the position.
        private int Seed()
        {
            Vector2 c = Projectile.Center;
            return (int)(c.X * 7f + c.Y * 13f);
        }
    }
}
