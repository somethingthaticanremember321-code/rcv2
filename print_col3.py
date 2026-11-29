from PIL import Image
import numpy as np

img = Image.open(r'C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\apply_real_clicked.jpg')
arr = np.array(img)

blue_pixels = []
for y in range(650, 750):
    for x in range(1100, 1250):
        r, g, b = arr[y, x]
        if int(b) > 180 and int(b) > int(r) + 50 and int(b) > int(g) + 50:
            blue_pixels.append((x, y))

if blue_pixels:
    avg_x = sum(p[0] for p in blue_pixels) / len(blue_pixels)
    avg_y = sum(p[1] for p in blue_pixels) / len(blue_pixels)
    print(f"Apply button center roughly at: {int(avg_x)}, {int(avg_y)}")
else:
    print("Could not find blue button")
