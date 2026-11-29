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

def click(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({'x': x, 'y': y}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def grab_screen():
    req = urllib.request.Request('http://127.0.0.1:8080/screenshot')
    response = urllib.request.urlopen(req)
    return Image.open(io.BytesIO(response.read()))

def execute_js(code):
    print('Focusing URL bar...')
    pyautogui.hotkey('ctrl', 'l')
    time.sleep(1)
    send_key('backspace')
    time.sleep(0.5)
    pyautogui.write('javascript:', interval=0.05)
    time.sleep(0.5)
    pyperclip.copy(code)
    pyautogui.hotkey('ctrl', 'v')
    time.sleep(1)
    send_key('enter')
    time.sleep(2)

countries = ['Morocco', 'Egypt', 'Saudi Arabia', 'rkiye']

js_template = '''
function traverse(node, allElements) {
    if (node.nodeType === Node.ELEMENT_NODE) {
        allElements.push(node);
        if (node.shadowRoot) traverse(node.shadowRoot, allElements);
    }
    for (let i = 0; i < node.childNodes.length; i++) traverse(node.childNodes[i], allElements);
}
const allElements = [];
traverse(document, allElements);

let targetNode = allElements.find(el => el.textContent && el.textContent.trim().includes('COUNTRY_NAME') && el.children.length === 0);
if (targetNode) {
    targetNode.scrollIntoView({block: 'center'});
    
    // Find checkbox in same row
    let row = targetNode.parentElement;
    for(let i=0; i<8; i++) {
        if(!row) break;
        if(row.getAttribute('role') === 'row' || row.tagName === 'TR' || (row.className && typeof row.className === 'string' && row.className.includes('row'))) break;
        row = row.parentElement;
    }
    
    if (row) {
        let rowElements = [];
        traverse(row, rowElements);
        let checkbox = rowElements.find(el => el.tagName === 'INPUT' && el.type === 'checkbox');
        if (!checkbox) {
            checkbox = rowElements.find(el => el.tagName.toLowerCase().includes('checkbox'));
        }
        
        if (checkbox) {
            let rect = checkbox.getBoundingClientRect();
            let marker = document.createElement('div');
            marker.id = 'my-red-marker';
            marker.style.position = 'fixed';
            marker.style.left = (rect.left) + 'px';
            marker.style.top = (rect.top) + 'px';
            marker.style.width = Math.max(rect.width, 20) + 'px';
            marker.style.height = Math.max(rect.height, 20) + 'px';
            marker.style.backgroundColor = 'rgb(255, 0, 128)'; // hot pink to be unique
            marker.style.zIndex = '999999';
            document.body.appendChild(marker);
        }
    }
}
void(0);
'''

js_clear = '''
let m = document.getElementById('my-red-marker');
if(m) m.remove();
void(0);
'''

for country in countries:
    print(f'Processing {country}...')
    execute_js(js_template.replace('COUNTRY_NAME', country))
    time.sleep(2)
    
    # Find the hot pink marker
    img = grab_screen()
    arr = np.array(img)
    
    found = False
    for y in range(0, arr.shape[0], 5):
        for x in range(0, arr.shape[1], 5):
            r, g, b = arr[y, x]
            if r > 240 and g < 20 and b > 110 and b < 140: # hot pink (255, 0, 128)
                print(f'Found marker at {x}, {y}')
                click(x + 5, y + 5) # click slightly inside
                time.sleep(1)
                found = True
                break
        if found: break
        
    if not found:
        print(f'Marker not found for {country}')
        
    execute_js(js_clear)
    time.sleep(1)

print('Done!')
