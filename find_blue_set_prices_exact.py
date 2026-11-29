from PIL import Image
import numpy as np

img = Image.open(r'C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\home_prices.jpg')
arr = np.array(img)

# "Set prices" is at the bottom right. So let's look in the bottom right corner (y > 700, x > 1500)
for y in range(700, 900):
    for x in range(1500, 1900):
        r, g, b = arr[y, x]
        if b > 200 and r < 120 and g < 150:
            print(f'Found blue at {x}, {y}: {arr[y,x]}')
            break
