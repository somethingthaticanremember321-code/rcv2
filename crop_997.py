from PIL import Image

img = Image.open(r'C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\home_prices.jpg')
cropped = img.crop((1600, 950, 1800, 1050))
cropped.save('cropped_997.jpg')
