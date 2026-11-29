from PIL import Image
import numpy as np

img = Image.open(r'C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\apply_real_clicked.jpg')
arr = np.array(img)

found = False
for y in range(650, 750):
    for x in range(1100, 1250):
        r, g, b = arr[y, x]
        if b > 200 and r < 50:
            print(f"FOUND BLUE at x={x}, y={y}")
            found = True
            break
    if found:
        break
