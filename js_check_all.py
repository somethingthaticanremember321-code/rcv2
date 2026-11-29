import pyautogui
import time
import pyperclip
import urllib.request
import json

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

const countries = ['Morocco', 'Egypt', 'Saudi Arabia', 'Türkiye'];

for (let country of countries) {
    // Find a div/span that has exact text of country
    let targetNode = allElements.find(el => el.textContent && el.textContent.trim() === country && el.children.length === 0);
    if (!targetNode) continue;
    
    // Go up to the row (role="row" or similar, or just go up 5-6 levels and look for a checkbox)
    let row = targetNode.parentElement;
    for(let i=0; i<8; i++) {
        if(!row) break;
        if(row.getAttribute('role') === 'row' || row.tagName === 'TR') break;
        row = row.parentElement;
    }
    
    if (row) {
        let rowElements = [];
        traverse(row, rowElements);
        let checkbox = rowElements.find(el => el.tagName === 'INPUT' && el.type === 'checkbox');
        if (checkbox) {
            checkbox.click();
        } else {
            // Might be a custom element like material-checkbox
            let matCb = rowElements.find(el => el.tagName.toLowerCase().includes('checkbox'));
            if(matCb) matCb.click();
        }
    }
}
void(0);
'''
pyperclip.copy(js_code)
pyautogui.hotkey('ctrl', 'v')
time.sleep(1)
send_key('enter')
time.sleep(3)
