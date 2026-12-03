"""Noncombat drawings must not manufacture original source combat evidence."""
from copy import deepcopy
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
from crossgate_pet_action_fallbacks import effective_clips, STANDARD_COMPANION_FALLBACKS


def source_clips():
    return {(action, direction): dict(index=action * 8 + direction, action=action,
            direction=direction, duration=800 if action == 1 else 2000,
            high=1, palette=7, flags=3,
            frames=[(100 + direction, -4, -20, 0), (200 + direction, 2, -18, 20101)])
            for action in (0, 1, 12) for direction in range(8)}


class ActionFallbackTest(unittest.TestCase):
    def test_walk_keeps_all_original_directions_clocks_and_frame_contract(self):
        clips = source_clips(); before = deepcopy(clips)
        adapted = effective_clips(clips, STANDARD_COMPANION_FALLBACKS)
        self.assertEqual(clips, before)
        for direction in range(8):
            walk, run = clips[1, direction], adapted[3, direction]
            self.assertEqual(run["duration"], 800)
            for field in ("index", "frames", "palette", "flags", "high"):
                self.assertEqual(run[field], walk[field])
            self.assertTrue(run["fallback_provenance"]["source_timing_preserved"])
            self.assertTrue(run["fallback_source_audio"])
            for action in (5, 8, 10):
                self.assertFalse(adapted[action, direction]["fallback_source_audio"])
                self.assertEqual(adapted[action, direction]["frames"], clips[0, direction]["frames"])
        adapted[0, 0]["frames"].append((1, 2, 3, 4))
        self.assertEqual(clips, before)

    def test_impact_is_exact_silent_and_separate_from_original_flags(self):
        clips = source_clips()
        # The chosen impact is not on either original drawing boundary.
        adapted = effective_clips(clips, {5: dict(source_action=0, duration_ms=1000,
                                                contact_ms=375, reason="Source has no attack")})
        for direction in range(8):
            attack = adapted[5, direction]
            self.assertEqual(attack["frames"], clips[0, direction]["frames"])
            self.assertEqual(attack["index"], clips[0, direction]["index"])
            self.assertEqual(attack["fallback_cues"], [dict(id=0, flag=10000, atMs=375,
                             silent=True, synthetic=True, provenance="goemon_adaptation")])
            self.assertFalse(attack["fallback_provenance"]["original_combat_animation"])
            self.assertFalse(attack["fallback_provenance"]["source_timing_preserved"])

    def test_existing_genuine_action_and_all_archived_emotes_are_untouched(self):
        clips = source_clips()
        clips[5, 3] = dict(clips[12, 3], action=5, duration=700)
        adapted = effective_clips(clips, STANDARD_COMPANION_FALLBACKS)
        self.assertEqual(adapted[5, 3], clips[5, 3])
        for direction in range(8):self.assertEqual(adapted[12, direction], clips[12, direction])
        self.assertNotIn((6, 0), adapted)
        self.assertNotIn((9, 0), adapted)

    def test_direction_gap_and_fallback_chains_cannot_hide_missing_source(self):
        clips = source_clips(); del clips[1, 7]
        with self.assertRaisesRegex(ValueError, "direction 7"):
            effective_clips(clips, {3: dict(source_action=1, reason="Missing run")})
        with self.assertRaisesRegex(ValueError, "original action 3"):
            effective_clips(source_clips(), {3: dict(source_action=1, reason="Missing run"),
                                           5: dict(source_action=3, reason="Missing attack")})

    def test_explicit_idle_facing_reuses_original_without_mutating_source(self):
        clips=source_clips();del clips[0,3];before=deepcopy(clips)
        adapted=effective_clips(clips,{}, {'3':dict(source_direction=4,reason="Original idle3 absent")})
        self.assertEqual(clips,before)
        self.assertEqual(adapted[0,3]['frames'],clips[0,4]['frames'])
        self.assertEqual(adapted[0,3]['duration'],clips[0,4]['duration'])
        self.assertFalse(adapted[0,3]['fallback_provenance']['original_directional_animation'])
        self.assertEqual(adapted[0,3]['index'],clips[0,4]['index'])
        for declarations in ({'4':dict(source_direction=0,reason="Overwrite")},
                             {'3':dict(source_direction=3,reason="Missing source")},
                             {'3':dict(source_direction=4,reason=" ")}):
            with self.assertRaises(ValueError):effective_clips(clips,{},declarations)

    def test_invalid_impact_and_unlabeled_adaptations_fail(self):
        for contact in (-1, 1000):
            with self.assertRaises(ValueError):
                effective_clips(source_clips(), {5: dict(source_action=0, duration_ms=1000,
                                                       contact_ms=contact, reason="No source attack")})
        with self.assertRaises(ValueError):
            effective_clips(source_clips(), {5: dict(source_action=0, reason=" ")})


if __name__ == "__main__":unittest.main()
