import pyautogui
import time
import pyperclip

pyautogui.FAILSAFE = False

print('Closing modal with Esc...')
pyautogui.press('esc')
time.sleep(1)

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
js_code = '''const countryNames = ['Morocco', 'Egypt', 'Saudi Arabia', 'Turkey'];
const rows = Array.from(document.querySelectorAll('div[role="row"]'));
for (const row of rows) {
    const textContent = row.textContent;
    if (countryNames.some(c => textContent.includes(c))) {
        const checkbox = row.querySelector('input[type="checkbox"]');
        if (checkbox && !checkbox.checked) {
            checkbox.click();
        }
    }
}
void(0);
'''
pyperclip.copy(js_code)
pyautogui.hotkey('ctrl', 'v')
time.sleep(1)

print('Pressing Enter...')
pyautogui.press('enter')
time.sleep(2)
