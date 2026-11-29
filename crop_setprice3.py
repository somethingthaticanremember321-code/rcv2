from PIL import Image

img = Image.open(r'C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\after_loop.jpg')
cropped = img.crop((1700, 850, 1920, 950))
cropped.save('cropped_setprice3.jpg')
