import pyautogui
import time

pyautogui.FAILSAFE = False

print('Clicking center to focus window...')
pyautogui.click(960, 540)
time.sleep(0.5)

print('Refreshing...')
pyautogui.press('f5')
time.sleep(6)

print('Finding All regions...')
pyautogui.hotkey('ctrl', 'f')
time.sleep(0.5)
pyautogui.typewrite('All regions')
time.sleep(1)
pyautogui.press('esc')
time.sleep(0.5)

print('Tabbing to search box...')
pyautogui.press('tab')
time.sleep(1)

countries = ['Morocco', 'Egypt', 'Saudi Arabia', 'Turkey']
for country in countries:
    print(f'Typing {country}...')
    pyautogui.typewrite(country)
    time.sleep(2)
    
    print('Tabbing to checkbox and checking...')
    pyautogui.press('tab')
    time.sleep(0.5)
    pyautogui.press('space')
    time.sleep(1)
    
    print('Shift-Tabbing back to search box and clearing...')
    pyautogui.hotkey('shift', 'tab')
    time.sleep(0.5)
    for _ in range(20): pyautogui.press('backspace')
    time.sleep(1)

print('Finding Set price button in blue bar...')
# The button in the blue bar is just "Set price"
pyautogui.hotkey('ctrl', 'f')
time.sleep(0.5)
pyautogui.typewrite('Set price')
time.sleep(1)
# It might match "Set prices" (link) first. 
# So we press enter to cycle to the second match if needed?
# Let's just press Enter once, then Esc, then Enter!
# Actually, if we search exactly "Set price", it might focus the button.
pyautogui.press('enter') 
time.sleep(0.5)
pyautogui.press('esc')
time.sleep(0.5)
pyautogui.press('enter')
time.sleep(3)
