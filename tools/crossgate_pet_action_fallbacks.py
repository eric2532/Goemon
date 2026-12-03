"""Explicit Goemon state adaptations for original pets without combat drawings.

Source clips/frames remain immutable. The packer must append ``fallback_cues``
to its cue list and retain ``fallback_provenance`` in the prepared metadata.
These are Goemon adaptations, never recovered source attack/hurt/defeat motion.
"""
from copy import deepcopy


# Existing original:2818 cadence at the 2,412-form checkpoint. These timings
# adapt Goemon combat; they do not describe the original noncombat mail pets.
STANDARD_COMPANION_FALLBACKS = {
    3: {"source_action": 1, "reason": "No source run; reuse original walking and its clock."},
    5: {"source_action": 0, "duration_ms": 1000, "contact_ms": 8000 / 9, "copy_source_audio": False,
        "reason": "No source attack or impact; original idle drawings with Goemon attack timing and a silent adapted contact."},
    8: {"source_action": 0, "duration_ms": 1000, "copy_source_audio": False,
        "reason": "No source hurt drawing; original idle drawings with the existing Goemon hit reaction/flash."},
    10: {"source_action": 0, "duration_ms": 1500, "copy_source_audio": False,
         "reason": "No source defeat drawing; original idle drawings followed by Goemon corpse cleanup."},
}


def effective_clips(original_clips, declarations, idle_direction_fallbacks=None):
    """Clone only explicitly missing actions from an original same-facing clip.

    ``declarations`` maps target action to ``source_action`` and a required
    human-readable ``reason``. Optional ``duration_ms`` retimes the adaptation;
    optional ``contact_ms`` adds a silent Goemon impact independently of drawing
    frame boundaries. No damage, reach, body, scale or source sound is invented.
    ``copy_source_audio=False`` tells the packer to omit the reused pose's cues
    from this adaptation only; its original clip and frame flags stay intact.
    Missing source directions fail unless an idle-only facing adaptation is explicitly
    declared with its source direction and reason. Such reuse is never original motion.
    """
    clips = (dict(original_clips) if isinstance(original_clips, dict) else
             {(clip["action"], clip["direction"]): clip for clip in original_clips})
    result = deepcopy(clips)
    for action, declaration in declarations.items():
        action = int(action)
        source_action = int(declaration["source_action"])
        reason = declaration["reason"].strip()
        if not reason:
            raise ValueError("An action adaptation requires an explicit source gap/reason")
        for direction in range(8):
            if (action, direction) in clips:
                continue
            source = clips.get((source_action, direction))
            if source is None or not source["frames"]:
                raise ValueError(f"Missing original action {source_action}, direction {direction}, for adapted action {action}")
            clip = deepcopy(source)
            duration = declaration.get("duration_ms", source["duration"])
            if duration <= 0:
                raise ValueError(f"Invalid adapted action {action} duration: {duration}")
            provenance = dict(kind="goemon_adaptation", reason=reason,
                              source_action=source_action, source_direction=direction,
                              source_index=source["index"], original_duration_ms=source["duration"],
                              duration_ms=duration, source_timing_preserved=duration == source["duration"],
                              original_combat_animation=False,
                              source_audio_reused=bool(declaration.get("copy_source_audio", True)))
            clip.update(action=action, duration=duration, source_action=source_action,
                        fallback_provenance=provenance,
                        fallback_source_audio=provenance["source_audio_reused"])
            if "contact_ms" in declaration:
                contact = declaration["contact_ms"]
                if not 0 <= contact < duration:
                    raise ValueError(f"Adapted action {action} contact must precede its end")
                provenance["contact_ms"] = contact
                provenance["contact_basis"] = "Goemon adaptation; no original source impact marker"
                clip["fallback_cues"] = [dict(id=0, flag=10000, atMs=contact, silent=True,
                                               synthetic=True, provenance="goemon_adaptation")]
            result[action, direction] = clip
    for direction, declaration in (idle_direction_fallbacks or {}).items():
        direction = int(direction)
        source_direction = int(declaration['source_direction'])
        reason = declaration['reason'].strip()
        if not reason or not 0 <= direction < 8 or not 0 <= source_direction < 8:
            raise ValueError('An idle-facing fallback requires valid directions and an explicit source gap')
        if (0, direction) in clips and clips[0, direction]['frames']:
            raise ValueError('An idle-facing fallback cannot replace an original drawing')
        source = clips.get((0, source_direction))
        if source is None or not source['frames'] or source['duration'] <= 0:
            raise ValueError('An idle-facing fallback needs an intact original idle clip')
        clip = deepcopy(source)
        clip.update(direction=direction, source_action=0, source_direction=source_direction,
                    fallback_provenance=dict(kind='goemon_idle_direction_adaptation', reason=reason,
                        source_action=0, source_direction=source_direction, source_index=source['index'],
                        original_duration_ms=source['duration'], duration_ms=source['duration'],
                        source_timing_preserved=True, source_audio_reused=True,
                        original_directional_animation=False))
        result[0, direction] = clip
    return result
