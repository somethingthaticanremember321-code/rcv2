import ctypes
import pyautogui
import time

try:
    ctypes.windll.shcore.SetProcessDpiAwareness(2)
except Exception as e:
    pass

pyautogui.FAILSAFE = False

print('Clicking center to focus window...')
pyautogui.click(960, 540)
time.sleep(0.5)

print('Pressing F5 to refresh...')
pyautogui.press('f5')
time.sleep(5)

countries = ['Morocco', 'Egypt', 'Saudi Arabia', 'Turkey']

for i, country in enumerate(countries):
    print(f'Processing {country}...')
    
    if i == 0:
        click_y = 880 # No blue bar (physical)
    else:
        click_y = 850 # Blue bar is visible (physical)
        
    print(f'Clicking search box at (1460, {click_y})...')
    pyautogui.click(1460, click_y)
    time.sleep(1)
    
    print('Clearing search box...')
    for _ in range(20):
        pyautogui.press('backspace')
    time.sleep(0.5)
    
    print(f'Typing {country}...')
    pyautogui.typewrite(country)
    time.sleep(2)
    
    print('Tabbing to checkbox and checking...')
    pyautogui.press('tab')
    time.sleep(0.5)
    pyautogui.press('space')
    time.sleep(2)

print('Clicking Set price button (1860, 920)...')
pyautogui.click(1860, 920)
time.sleep(3)
