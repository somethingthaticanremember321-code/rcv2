from PIL import Image
import numpy as np

img = Image.open(r'C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\set_prices_clicked7.jpg')
arr = np.array(img)

print('Searching for blue pixels...')
found = []
for y in range(800, 1000):
    for x in range(1400, 1900):
        r, g, b = arr[y, x]
        # Look for Google Blue #1a73e8 roughly
        if b > 200 and r < 100 and g < 150 and b > r + 100 and b > g + 50:
            found.append((x, y))

if found:
    print('Found blue pixels at:')
    # Group them to just print center points
    from collections import defaultdict
    groups = defaultdict(list)
    for x, y in found:
        groups[y // 10].append((x, y))
    
    for _, pts in groups.items():
        avg_x = sum(x for x, y in pts) // len(pts)
        avg_y = sum(y for x, y in pts) // len(pts)
        print(f'{avg_x}, {avg_y}')
else:
    print('No blue pixels found.')
