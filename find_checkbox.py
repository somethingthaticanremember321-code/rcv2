from PIL import Image
import numpy as np

img = Image.open(r'C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\morocco_checked.jpg')
arr = np.array(img)

# Algeria checkbox is roughly at X=230-260, Y=170-220
print('Scanning for grey borders (checkbox)...')
found = []
for y in range(160, 300):
    for x in range(200, 300):
        r, g, b = arr[y, x]
        # Checkbox border is a specific grey, let's just look for any dark grey
        if abs(int(r)-int(g)) < 5 and abs(int(g)-int(b)) < 5 and 100 < r < 200:
            found.append((x, y))

if found:
    print('Found grey pixels at:')
    from collections import defaultdict
    groups = defaultdict(list)
    for x, y in found:
        groups[y // 10].append((x, y))
    
    for _, pts in groups.items():
        avg_x = sum(x for x, y in pts) // len(pts)
        avg_y = sum(y for x, y in pts) // len(pts)
        print(f'{avg_x}, {avg_y}')
