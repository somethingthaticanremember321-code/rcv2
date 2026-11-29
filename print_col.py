from PIL import Image
import numpy as np

img = Image.open(r'C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\apply_js_any_clicked.jpg')
arr = np.array(img)

# Search entire screen for the exact blue color [ 11  87 208] or similar!
found = False
for y in range(500, 1000):
    for x in range(960, 1300):
        r, g, b = arr[y, x]
        if b > 200 and r < 50:
            print(f"FOUND BLUE at x={x}, y={y}: {arr[y, x]}")
            found = True
            break
    if found:
        break
