import pyautogui
import time

pyautogui.FAILSAFE = False

print('Clicking modal center to focus...')
pyautogui.click(960, 540)
time.sleep(1)

print('Finding Apply...')
pyautogui.hotkey('ctrl', 'f')
time.sleep(0.5)
for _ in range(20): pyautogui.press('backspace')
time.sleep(0.2)
pyautogui.typewrite('Apply')
time.sleep(1)
pyautogui.press('esc')
time.sleep(0.5)
pyautogui.press('enter')
time.sleep(3)
