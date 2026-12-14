import bpy

for obj in bpy.data.objects:
    if obj.type == 'MESH':
        print(f'{obj.name}:')
        for mod in obj.modifiers:
            print(f'  Modifier: {mod.name} ({mod.type})')
            if mod.type == 'SUBSURF':
                print(f'    Levels: {mod.levels}, Render Levels: {mod.render_levels}')
        if not obj.modifiers:
            print('  No modifiers')