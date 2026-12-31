# V · The returning sword

[Before](film0.mp4) · [After, 720p](film2.mp4) · [After, 1080p](film2wide.mp4) · [Paired records](runs.json) · [Focused regression](focused.txt) · [Journey](journey.json)

Native Linux Godot 4.8 at the campaign camera. Each two-second clip samples every second physics tick at 30 fps. The first drop from 120 to 111 is the old sword. A brief disturbance connects its imprint to Kane's position at contact. The second drop to 99 is the archer. There is no new wake then.

![Contact at the tower](wake2wide-walk-action-46.jpg)

Control e6f4de9e and candidate 622ceba3 used the same simulated controls. All nine pairs matched on sampled gameplay traces, damage events excluding wall time, seven ending beats and entry to VI. All four prior chapter files stayed intact. The west return remains available. The effect grants no immunity and has no collision.

The first version could leave a mark behind after death or a failed checkpoint write. A simulated reader also hesitated to cross the area. The corrected crest disappears by tick 5, remaining flecks by tick 11, within the original 23-tick recovery. A second simulated reader recognized the first strike as the pale sword and read the new effect as contact. The later projectile was still difficult to identify. Human readability, crossing confidence and campaign duration are unmeasured.

Independent code QA SHIP on 622ceba3a3876b015a0a5b17f766395c2dbb2ca0. The tests include lethal damage, save failure with one credit after retry, harmless rehearsal, lateral escape, defense and arrow exclusion. The lethal arrow regression explicitly bypasses post-hit invulnerability in its isolated fixture.
