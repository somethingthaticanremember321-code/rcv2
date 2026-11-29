import pyautogui
import time
import pyperclip
import urllib.request
import json
import os

pyautogui.FAILSAFE = False

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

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

let inputs = allElements.filter(el => el.tagName === 'INPUT');
let result = inputs.map(el => ({
    id: el.id,
    className: el.className,
    type: el.type,
    placeholder: el.placeholder,
    ariaLabel: el.getAttribute('aria-label'),
    value: el.value,
    rect: el.getBoundingClientRect()
}));
document.title = JSON.stringify(result);
void(0);
'''
pyperclip.copy(js_code)
pyautogui.hotkey('ctrl', 'v')
time.sleep(1)
send_key('enter')
time.sleep(3)
