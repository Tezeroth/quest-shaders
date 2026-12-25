using UdonSharp;
using UnityEngine;
using VRC.SDKBase;
using VRC.Udon;

// Quest Shaders — Library #37 — Portal companion: intra-world teleporter.
//
// Moves the LOCAL player to a target Transform inside the SAME world when
// they walk into this object's trigger collider. This is the functional half
// of a "portal" in a VRChat world: the Portal.shader surface provides the
// look, this provides the movement. It is a hard cut — there is no
// see-through traversal in VRChat worlds.
//
// SETUP (full steps are on the Portal shader page and in README.md):
//   1. Put this script on the same GameObject as your portal quad.
//   2. Add a Box Collider to that GameObject and tick "Is Trigger".
//      (VRChat worlds require the collider for OnPlayerTriggerEnter.)
//   3. Create an empty GameObject at the destination, rotate it to face the
//      way the player should face on arrival, and drag it into "Target".
//   4. Put a matching portal surface (ideally the paired A/B colour) at the
//      destination so the trip reads as two ends of one doorway.
//
// For travel to a DIFFERENT world, do not use this — use VRChat's own
// VRC Portal Marker component (property roomId, method RefreshPortal()).

public class PortalTeleporter : UdonSharpBehaviour
{
    [Tooltip("Empty GameObject at the destination. Its position is where the player arrives; its rotation is the way they face.")]
    public Transform target;

    public override void OnPlayerTriggerEnter(VRCPlayerApi player)
    {
        // Only the player who owns this client teleports, and only themselves.
        if (player == null || !player.isLocal) return;
        if (target == null) return;

        Networking.LocalPlayer.TeleportTo(
            target.position,
            target.rotation,
            VRC_SceneDescriptor.SpawnOrientation.Default,
            false);

        // Arrive standing still — otherwise falling/walking momentum from
        // the entry side carries through the teleport.
        Networking.LocalPlayer.SetVelocity(Vector3.zero);
    }
}
