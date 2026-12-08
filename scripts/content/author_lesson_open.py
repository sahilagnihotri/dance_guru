"""Authoring aid: sets the distance and the teaching notes of the open embrace lesson (DG-179).
Usage: python3 scripts/content/author_lesson_open.py Packages/DanceGuruKit/Sources/DanceGuruKit/Resources/steps
The lesson was first written as JSON. This script reads it back, puts the follower's feet OPEN_APART from the
leader's (open_embrace.py, the open figures' distance: a 4 to 6 inch chest gap, research R9 and T12) and sets the
notes; every cue, weight and angle is kept. Idempotent: rerun it after changing a note here, then run the
DanceGuruKit tests."""
import json, os, sys

import open_embrace

ID = "tango/tango.lesson.embrace.open"
CLOSE_APART = 0.35   # tango.lesson.embrace.close, foot centre to foot centre

APART = open_embrace.OPEN_APART
EXTRA_CM = round((APART - CLOSE_APART) * 100)

# The first three notes are the ones the lesson had. The distance note follows main's Q4 ruling for DG-179: R9 and
# T12 (agent-notes/research-r13.md, agent-notes/research-r14.md) take tangotopics' 4 to 6 inches as the band, with
# Keith's 1 to 2 inches on Tango-L as the minority view. The figures stand upright at this distance (T14: in open
# embrace each partner stands on their own axis; no source gives a lean).
NOTES = [
    "In the open embrace the torsos do not touch. The connection travels through the arms and the facing of the chests.",
    "Common faults: the leader lifting his right shoulder, the follower's left arm floating off the leader's arm, and a limp arm on the joined hands side.",
    "Where teachers differ: the follower's left hand may rest on the leader's upper arm, on his shoulder, or behind it. This lesson draws it on the outside of the upper arm near the shoulder.",
    f"These figures stand {APART:.2f} m apart, foot centre to foot centre, {EXTRA_CM} cm further apart than in the close embrace lesson, which leaves about 13 cm between the chests. Each stands upright on their own axis.",
    "How open is open: a common description is a space of about 4 to 6 inches (10 to 15 cm) between the chests (tangotopics). Some teachers keep it much smaller, one to two inches (3 to 5 cm), and call a 6 inch space too much (Tango-L). The figures use the first. Ask your teacher to confirm how much space they want.",
]


def main(out):
    path = os.path.join(out, ID + ".json")
    with open(path) as fh:
        lesson = json.load(fh)
    lead_y = lesson["start"]["leader"]["left"]["pos"][1]
    for pose in [lesson["start"]] + lesson["movements"]:
        for side in ("left", "right"):
            pose["follower"][side]["pos"][1] = round(lead_y + APART, 3)
    lesson["teaching_notes"] = NOTES
    with open(path, "w") as fh:
        json.dump(lesson, fh, indent=2, ensure_ascii=False)
        fh.write("\n")
    print(path)


if __name__ == "__main__":
    main(sys.argv[1])
