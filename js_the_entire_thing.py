import pyautogui
import time
import pyperclip
import urllib.request
import json

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Pressing F5 to refresh and ensure clean state...')
send_key('f5')
time.sleep(5)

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
js_code = '''
const countryNames = ['Morocco', 'Egypt', 'Saudi Arabia', 'Turkey'];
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
setTimeout(() => {
    const buttons = Array.from(document.querySelectorAll('*'));
    const btn = buttons.find(b => {
        if (!['BUTTON', 'MATERIAL-BUTTON'].includes(b.tagName) && b.getAttribute('role') !== 'button') return false;
        return b.textContent.trim().replace(/\s+/g, ' ') === 'Set price';
    });
    if(btn) btn.click();
}, 2000);
void(0);
'''
pyperclip.copy(js_code)
pyautogui.hotkey('ctrl', 'v')
time.sleep(1)

print('Pressing Enter...')
pyautogui.press('enter')
time.sleep(4)
