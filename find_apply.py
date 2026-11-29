from PIL import Image
import numpy as np

img = Image.open(r'C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\apply_js_any_clicked.jpg')
arr = np.array(img)

# The Apply button is blue. Let's look for pixels with high blue, low red/green.
# Google's blue is around #1a73e8 or rgb(26, 115, 232) or similar.
# Let's search the bottom right quadrant of the image (Y > 600, X > 960)
found_pixels = []
for y in range(600, 800):
    for x in range(960, 1300):
        r, g, b = arr[y, x]
        if b > 200 and r < 100 and g < 150:
            found_pixels.append((x, y))

if found_pixels:
    avg_x = sum(p[0] for p in found_pixels) / len(found_pixels)
    avg_y = sum(p[1] for p in found_pixels) / len(found_pixels)
    print(f"Apply button center roughly at: {int(avg_x)}, {int(avg_y)}")
else:
    print("Could not find blue button")
