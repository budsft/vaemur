# Writes the showcase state for scripts/screenshots.sh:
#   screenshot-scene.py <config dir> <view> <tabs> <width> <height>
# Timers end relative to now, so they are mid-way when the shot is taken.
import json, sys, time, os
cfg, view, tabs = sys.argv[1], sys.argv[2], sys.argv[3]
w, h = (int(sys.argv[4]), int(sys.argv[5])) if len(sys.argv) > 5 else (1040, 700)
now = int(time.time() * 1000)
lead = 2600  # app start + capture wait
def run(left): return {"state": "running", "end_ms": now + lead + left}
def tpl(ms, **kw):
    d = {"label": "", "duration_ms": ms, "animation": "inherit", "repeat": False, "sound": True,
         "chime": "inherit", "progress": "inherit", "card": "inherit", "auto_start": False}
    d.update(kw); return d
nid = [100]
def timer(label, ms, state, progress="inherit", card="inherit", **kw):
    nid[0] += 1
    t = {"id": nid[0], "label": label, "duration_ms": ms, "animation": "inherit", "repeat": False,
         "sound": True, "chime": "inherit", "progress": progress, "card": card}
    t.update(state); t.update(kw); return t
S = lambda l, s, sound="inherit": {"label": l, "duration_ms": s * 1000, "sound": sound}
box = {"steps": [S("Inhale", 4, "voice-inhale"), S("Hold", 4, "voice-hold"),
                 S("Exhale", 4, "voice-exhale"), S("Hold", 4, "breath-hold")], "rounds": 6, "cue": True}
pomo = {"steps": [S("Focus", 1500), S("Short break", 300), S("Focus", 1500), S("Short break", 300),
                  S("Focus", 1500), S("Short break", 300), S("Focus", 1500), S("Long break", 900)], "rounds": 1, "cue": True}
stretch = {"steps": [S("Stretch", 30), S("Rest", 10)], "rounds": 8, "cue": True}
today = [
    timer("Pasta", 600000, run(372000), "hourglass"),
    timer("Deep work", 1500000, run(1120000), "neon", "glass", routine=pomo),
    timer("Box breathing", 4000, run(3300), "breath", "nightsky", routine=box, round=1),
    timer("Tea", 240000, run(108000), "potion", "silk"),
    timer("Bread", 2700000, run(1865000), "moon", "bokeh"),
    timer("Stretch", 30000, run(17500), "aurora", "plain", routine=stretch, round=2),
    timer("Laundry", 3600000, {"state": "paused", "remaining_ms": 1350000}, "sunset", "topo"),
    timer("Plants", 900000, {"state": "idle"}, "segments", "blueprint"),
]
groups = [
    {"id": 1, "name": "Today", "icon": "general", "accent": "#8b5cf6", "template": tpl(300000), "timers": today},
    {"id": 2, "name": "Kitchen", "icon": "cooking", "accent": "#f97316", "template": tpl(600000), "timers": [
        timer("Eggs", 420000, run(205000), "candle"), timer("Rice", 900000, {"state": "idle"})]},
    {"id": 3, "name": "Study", "icon": "study", "accent": "#0ea5e9", "template": tpl(1500000), "timers": []},
    {"id": 4, "name": "Wellbeing", "icon": "meditation", "accent": "#10b981", "template": tpl(300000), "timers": []},
    {"id": 5, "name": "Work", "icon": "work", "accent": "#64748b", "template": tpl(3000000), "timers": []},
]
state = {"version": 1, "next_id": 200, "current_group": 0, "groups": groups,
         "settings": {"view": view, "tabs": tabs, "animation": "random", "progress": "classic",
                      "card_look": "plain", "sizes": {view: [w, h]},
                      # Still digits, so no shot catches a time mid-change.
                      "digits": "none"}}
os.makedirs(os.path.join(cfg, "vaemur"), exist_ok=True)
json.dump(state, open(os.path.join(cfg, "vaemur", "state.json"), "w"))
