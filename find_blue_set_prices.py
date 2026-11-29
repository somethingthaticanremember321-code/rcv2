from PIL import Image
import numpy as np

img = Image.open(r'C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\set_prices_modal2.jpg')
arr = np.array(img)

for y in range(800, 1100):
    for x in range(1400, 1900):
        r, g, b = arr[y, x]
        if int(b) > 200 and int(b) > int(r) + 80 and int(b) > int(g) + 50:
            print(f"FOUND BLUE at {x}, {y}: {arr[y,x]}")
