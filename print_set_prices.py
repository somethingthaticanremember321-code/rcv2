from PIL import Image
import numpy as np

img = Image.open(r'C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\set_prices_modal2.jpg')
arr = np.array(img)

for y in range(825, 835, 2):
    for x in range(1490, 1530, 2):
        print(f"x={x}, y={y}: {arr[y, x]}")
