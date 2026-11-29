from PIL import Image
import numpy as np

img = Image.open(r'C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\set_prices_modal2.jpg')
arr = np.array(img)

blue_pixels = []
for y in range(800, 860):
    for x in range(1450, 1600):
        r, g, b = arr[y, x]
        # Look for Google Blue text (usually ~ [26, 115, 232])
        if int(b) > 200 and int(b) > int(r) + 50 and int(b) > int(g) + 50:
            blue_pixels.append((x, y))

if blue_pixels:
    avg_x = sum(p[0] for p in blue_pixels) / len(blue_pixels)
    avg_y = sum(p[1] for p in blue_pixels) / len(blue_pixels)
    print(f"Set prices center roughly at: {int(avg_x)}, {int(avg_y)}")
else:
    print("Could not find blue text")
