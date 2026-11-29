from PIL import Image

img = Image.open(r'C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\set_prices_modal.jpg')
# Search box is below 'Price and availability'
# Let's crop the right side, between Y=800 and 1100
cropped = img.crop((1200, 800, 1800, 1100))
cropped.save('cropped_search_exact.jpg')
