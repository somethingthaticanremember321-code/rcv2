from PIL import Image

img = Image.open(r'C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\after_refresh.jpg')
cropped = img.crop((1600, 800, 1920, 900))
cropped.save('cropped_refresh_set_prices.jpg')
