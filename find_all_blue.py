from PIL import Image
import numpy as np

img = Image.open(r'C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\home_prices.jpg')
arr = np.array(img)

print('Searching for ALL blue pixels...')
found = []
for y in range(0, img.height):
    for x in range(1200, 1920):
        r, g, b = arr[y, x]
        if b > 200 and r < 120 and g < 150:
            found.append((x, y))

if found:
    print('Found blue pixels at:')
    from collections import defaultdict
    groups = defaultdict(list)
    for x, y in found:
        # Group by y // 20
        groups[y // 20].append((x, y))
    
    for _, pts in groups.items():
        avg_x = sum(x for x, y in pts) // len(pts)
        avg_y = sum(y for x, y in pts) // len(pts)
        print(f'{avg_x}, {avg_y}')
else:
    print('No blue pixels found.')
