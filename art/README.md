# Props
`python art/make_props.py` rebuilds the textures, FBX files and previews.

The game uses simple part shapes until a model is imported. To swap one in (BaklavaTray, TeaGlass, Cat, Wolf):
1. Open the place in Studio. **Import 3D** → pick `art/fbx/Wolf.fbx`. If it is far too big or small, set the
   importer's file unit to Stud.
2. In **Window → Explorer**, keep the model's name exactly `Wolf`, right-click → **Save to File** →
   `assets/models/Wolf.rbxm`.
3. Rebuild (`rojo build -o build/TurkishTycoon.rbxlx`) or use `rojo serve`.

Not checked in Roblox: size, which way they face, and how the textures look.
