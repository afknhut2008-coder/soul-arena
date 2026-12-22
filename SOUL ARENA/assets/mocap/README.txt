SOUL ARENA — Custom Mocap / Mixamo Drop-in Folder
=================================================

Any humanoid .glb or .gltf animation placed here is automatically retargeted
onto SOUL ARENA's 17-bone rig when you run:

    python tools/retarget_mocap.py

Supported clip filenames (case-insensitive stem replaces the matching bank clip):
  - idle.glb           (Showcase idle)
  - combat_idle.glb    (In-arena fighting stance idle)
  - jog.glb            (Light run)
  - run.glb            (Full sprint)
  - jump_start.glb     (Jump launch)
  - jump_air.glb       (Airborne loop)
  - jump_land.glb      (Landing compression)
  - guard.glb          (Defensive block stance)
  - jab.glb            (Light 1)
  - cross.glb          (Light 2 / 3)
  - heavy.glb          (Heavy strike / lunge)
  - skill.glb          (Skill / Tech cast)
  - hit_light.glb      (Light hit reaction)
  - hit_stumble.glb    (Heavy stagger reaction)
  - knockdown.glb      (Knockdown & KO collapse)
  - roll.glb           (Wake-up tech roll)
  - rise.glb           (Get-up from knockdown)
  - kneel.glb          (Guard break exhausted kneel)

How to export from Mixamo (free):
  1. Download animation as FBX (With Skin, 30 fps) and convert to .glb in Blender,
     or export directly as .glb with standard mixamorig:* bone names.
  2. Rename to one of the clip names above (e.g. knockdown.glb) and drop here.
  3. Run `python tools/retarget_mocap.py` to rebuild `SOUL ARENA/data/mocap_bank.bin`.

Default built-in clips are sourced from the CC0 1.0 Public Domain Quaternius
Universal Animation Library.
