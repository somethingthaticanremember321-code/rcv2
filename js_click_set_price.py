import pyautogui
import time
import pyperclip

pyautogui.FAILSAFE = False

print('Focusing URL bar...')
pyautogui.hotkey('ctrl', 'l')
time.sleep(1)

print('Clearing URL bar...')
pyautogui.press('backspace')
time.sleep(0.5)

print('Typing javascript: slowly...')
pyautogui.write('javascript:', interval=0.05)
time.sleep(1)

print('Pasting payload...')
js_code = '''const buttons = Array.from(document.querySelectorAll('material-button, button, div[role="button"], a, span'));
const btn = buttons.find(b => b.textContent && b.textContent.trim() === 'Set price');
if(btn) btn.click();
void(0);
'''
pyperclip.copy(js_code)
pyautogui.hotkey('ctrl', 'v')
time.sleep(1)

print('Pressing Enter...')
pyautogui.press('enter')
time.sleep(3)
