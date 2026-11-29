from PIL import Image
import numpy as np

img = Image.open(r'C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\set_prices_modal2.jpg')
arr = np.array(img)

for x in range(1500, 1900, 10):
    if sum(arr[830, x]) < 700:
        print(f"x={x}, color={arr[830, x]}")
