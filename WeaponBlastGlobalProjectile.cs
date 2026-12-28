using System.Collections.Generic;
using Microsoft.Xna.Framework;
using Terraria;
using Terraria.ModLoader;
using CelestialAerus.Effects;
using CelestialAerus.Projectiles;
using CelestialAerus.Projectiles.Minions;
using CelestialAerus.Projectiles.ThreadOfTheEmpyrean;

namespace CelestialAerus
{
    /// <summary>
    /// Spawns weapon-colored RadiantBurst explosions when CelestialAerus
    /// weapon projectiles hit enemies. One central hook instead of touching
    /// every projectile class — the projectile-type -> BlastId map lives
    /// here. Owner-gated so bursts spawn exactly once per hit and sync to
    /// all clients via the normal projectile spawn packet.
    /// </summary>
    public class WeaponBlastGlobalProjectile : GlobalProjectile
    {
        private static Dictionary<int, BlastId> _blastByType;
        private const int BurstCooldownTicks = 14;

        // Per-projectile burst throttle. It used to live in
        // projectile.localAI[3], but Projectile.ai and Projectile.localAI
        // both hold exactly Projectile.maxAI == 3 slots (indices 0-2), so
        // index 3 threw IndexOutOfRangeException on every projectile every
        // tick (client.log 2026-12-08 05:17:09, "Index was outside the
        // bounds of the array" at line 49). That exception aborted
        // Projectile.Update, which skipped the rest of the world update for
        // the frame. A per-entity global field is the only safe place for
        // state this hook owns.
        private int burstCooldown;

        public override bool InstancePerEntity => true;

        public override void SetDefaults(Projectile projectile)
        {
            // Projectile slots are reused; always start the throttle clear.
            burstCooldown = 0;
        }

        // Do NOT filter with AppliesToEntity (a type map) here. tML
        // evaluates AppliesToEntity while it builds ContentSamples, before
        // mod content IDs are guaranteed to be registered: building the map
        // at that point can cache every type as 0 (or throw on the duplicate
        // key), which would silently disable every weapon blast for the whole
        // session. The map is built lazily in OnHitNPC instead, and AI only
        // touches a per-entity int.

        private static void EnsureMap()
        {
            if (_blastByType != null)
                return;
            _blastByType = new Dictionary<int, BlastId>
            {
                { ModContent.ProjectileType<AncientHatchetProjectile>(), BlastId.AncientHatchet },
                { ModContent.ProjectileType<AndromedaSeeker>(), BlastId.Andromeda },
                { ModContent.ProjectileType<AndromedaBeam>(), BlastId.Andromeda },
                { ModContent.ProjectileType<CosmoSeeker>(), BlastId.Cosmosis },
                { ModContent.ProjectileType<CosmoBeam>(), BlastId.Cosmosis },
                { ModContent.ProjectileType<TempestStar>(), BlastId.Tempest },
                { ModContent.ProjectileType<TempestBeam>(), BlastId.Tempest },
                { ModContent.ProjectileType<TrialBolt>(), BlastId.Firstlight },
                { ModContent.ProjectileType<ThreadOfTheEmpyreanProjectile>(), BlastId.Empyrean },
                { ModContent.ProjectileType<NebulaBlazeBolt>(), BlastId.Nebula },
                { ModContent.ProjectileType<SpaceLaserBeam>(), BlastId.Laser },
            };
        }

        public override void AI(Projectile projectile)
        {
            // Per-projectile burst throttle so piercing/beams don't stack
            // a burst on every tick of contact.
            if (burstCooldown > 0)
                burstCooldown--;
        }

        public override void OnHitNPC(Projectile projectile, NPC target, NPC.HitInfo hit, int damageDone)
        {
            EnsureMap();
            if (projectile.owner != Main.myPlayer)
                return;
            if (burstCooldown > 0)
                return;
            if (!_blastByType.TryGetValue(projectile.type, out BlastId id))
                return;

            burstCooldown = BurstCooldownTicks;
            int seed = (int)(target.Center.X * 3f + target.Center.Y * 5f + projectile.timeLeft);
            RadiantBurst.Spawn(target.Center, id, projectile.owner, seed, 0.5f);
        }
    }
}
