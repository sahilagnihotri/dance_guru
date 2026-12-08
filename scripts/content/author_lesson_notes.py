"""Authoring aid: sets the teaching notes of the tango lessons that have no script of their own (the walk and
embrace lessons were first written as JSON). Only the notes change; every pose and cue is read back unchanged.
Usage: python3 scripts/content/author_lesson_notes.py Packages/DanceGuruKit/Sources/DanceGuruKit/Resources/steps
Idempotent: rerun it after changing a note here, then run the DanceGuruKit tests."""
import json, os, sys

# DG-43 ruling (agent-notes/research-argentine.md): keep the 0.35 m extension (no source gives a length). The order
# is sourced: the chest moves before the free leg, the leg extends with the weight still on the standing foot, then
# the weight crosses (Tanguito, tanguito.co.uk/?p=12717; Tango-L 2007-04/003548). The timings (chest 0 to 0.25 beat,
# extension by beat 1, weight 1 to 1.8, follower 0.1 beat behind) are the ruling's low confidence estimates, so they
# go in the notes only and the figures do not move.
WALK = [
    "The walk in four phases: collect, extend, weight arrives, and the chest leads. Each phase gets its own two beats so you can feel it on its own.",
    "The free leg passes through the collected position on its way forward or back. The body stays over the standing foot while the free leg extends, and the step itself is the transfer of weight.",
    "The leader walks forward and the follower walks back, in the parallel system: his right foot steps as her left steps.",
    "The chest moves first and the leg follows: 'the torso moves before the free leg does' (Tanguito). The leg is fully extended while the weight is still on the standing foot, then the push from the standing leg carries the weight across (Tango-L). The follower transfers 'ever so slightly after him'.",
    "In a two beat walk that is roughly: the chest moves in the first quarter beat, the leg is fully extended by the first beat with nearly all the weight still behind, and the weight crosses between the first beat and just before the second. These timings are estimates from the sources, not measurements.",
    "Feet: the leader keeps 'the weight mainly on the ball of the feet, not on the heels' (Tanguito); sources differ on whether his forward step touches heel first. The follower's back step lands on the ball, and she keeps the heel of the back leg slightly off the floor while walking backwards.",
    "Where teachers differ: how far the leader's free leg extends before the follower takes the weight. This lesson extends it 0.35 m, one full step, with the chest already ahead. Some teach a shorter extension of about half a step with the weight moving as soon as the leg passes; others teach the chest and the leg arriving together. No source gives the length, so this distance is a first guess for a teacher to correct.",
    "The figures do not show the chest moving ahead of the feet, the follower's small delay or the lifted heel, so follow the cues and these notes for those.",
]

# The open embrace lesson's notes and distance moved to author_lesson_open.py (DG-179).

NOTES = {
    "tango/tango.lesson.walk": WALK,
}


def main(out):
    for name, notes in NOTES.items():
        path = os.path.join(out, name + ".json")
        with open(path) as fh:
            lesson = json.load(fh)
        lesson["teaching_notes"] = notes
        with open(path, "w") as fh:
            json.dump(lesson, fh, indent=2, ensure_ascii=False)
            fh.write("\n")
        print(path)


if __name__ == "__main__":
    main(sys.argv[1])
