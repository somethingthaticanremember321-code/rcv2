import pyautogui
import time
import pyperclip
import ctypes
import urllib.request
import json

try: ctypes.windll.shcore.SetProcessDpiAwareness(2)
except: pass
pyautogui.FAILSAFE = False

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Escaping dropdowns...')
for _ in range(5):
    send_key('esc')
    time.sleep(0.2)

print('Focusing URL bar...')
pyautogui.hotkey('ctrl', 'l')
time.sleep(1)
send_key('backspace')
time.sleep(0.5)
pyautogui.write('javascript:', interval=0.05)
time.sleep(1)

js_code = '''
function traverse(node, allElements) {
    if (node.nodeType === Node.ELEMENT_NODE) {
        allElements.push(node);
        if (node.shadowRoot) traverse(node.shadowRoot, allElements);
    }
    for (let i = 0; i < node.childNodes.length; i++) traverse(node.childNodes[i], allElements);
}
const allElements = [];
traverse(document, allElements);
const inputs = allElements.filter(el => el.tagName === 'INPUT');
let targetInput = null;
for(let el of inputs) {
    if(el.placeholder && el.placeholder.includes('Search country')) {
        targetInput = el;
        break;
    }
    if(el.getAttribute('aria-label') && el.getAttribute('aria-label').includes('Search country')) {
        targetInput = el;
        break;
    }
}
if(targetInput) {
    targetInput.focus();
    targetInput.scrollIntoView({behavior: "smooth", block: "center", inline: "nearest"});
} else {
    // Scroll a bit
    window.scrollBy(0, 500);
}
void(0);
'''
pyperclip.copy(js_code)
pyautogui.hotkey('ctrl', 'v')
time.sleep(1)
send_key('enter')
time.sleep(3)

print('Typing Morocco...')
pyautogui.typewrite('Morocco')
time.sleep(2)

print('Tabbing to checkbox and pressing Space...')
send_key('tab')
time.sleep(0.5)
send_key('space')
time.sleep(1)
