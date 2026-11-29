from PIL import Image

img = Image.open(r'C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\home_prices.jpg')
# Crop bottom right
cropped = img.crop((1600, 800, 1900, 900))
cropped.save('cropped_set_prices.jpg')
