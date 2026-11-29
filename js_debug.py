import pyautogui
import time
import pyperclip
import urllib.request
import json
from PIL import Image
import numpy as np
import io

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
time.sleep(0.5)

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

let msg = "Start. ";
let m = allElements.find(el => el.textContent && el.textContent.trim() === 'Morocco' && el.children.length === 0);
if (m) {
    let r = m.getBoundingClientRect();
    msg += "Morocco found at " + r.top + "," + r.left + ". ";
    m.scrollIntoView({block: 'center'});
    
    let marker = document.createElement('div');
    marker.style.position = 'fixed';
    marker.style.left = '0px';
    marker.style.top = '0px';
    marker.style.width = '100vw';
    marker.style.height = '100vh';
    marker.style.backgroundColor = 'rgba(255, 0, 128, 0.5)';
    marker.style.zIndex = '999999';
    marker.style.pointerEvents = 'none';
    
    let text = document.createElement('h1');
    text.innerText = msg;
    text.style.color = 'white';
    text.style.fontSize = '50px';
    text.style.marginTop = '200px';
    text.style.textAlign = 'center';
    
    marker.appendChild(text);
    document.body.appendChild(marker);
} else {
    msg += "Morocco NOT found.";
    alert(msg);
}
void(0);
'''

pyperclip.copy(js_code)
pyautogui.hotkey('ctrl', 'v')
time.sleep(1)
send_key('enter')
time.sleep(3)
