import pyautogui
import time
import pyperclip

pyautogui.FAILSAFE = False

print('Pressing Esc to close any dropdowns...')
pyautogui.press('esc', presses=2, interval=0.5)
time.sleep(1)

print('Focusing URL bar...')
pyautogui.hotkey('ctrl', 'l')
time.sleep(1)

print('Typing javascript:...')
pyautogui.typewrite('javascript:')
time.sleep(0.5)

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
'''
pyperclip.copy(js_code)
pyautogui.hotkey('ctrl', 'v')
time.sleep(1)

print('Pressing Enter...')
pyautogui.press('enter')
time.sleep(2)
