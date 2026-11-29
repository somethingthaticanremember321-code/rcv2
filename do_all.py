import urllib.request
import json
import time

def click(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({'x': x, 'y': y}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def type_text(text):
    req = urllib.request.Request('http://127.0.0.1:8080/type', data=json.dumps({'text': text}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Refreshing page...')
send_key('f5')
time.sleep(5)

print('Clicking Set prices...')
click(1670, 1000)
time.sleep(3)

countries = ['Morocco', 'Egypt', 'Saudi Arabia', 'Turkey']
js_code = "javascript:(function(){document.querySelectorAll('input[type=\"checkbox\"], [role=\"checkbox\"], div[role=\"checkbox\"]').forEach(c => {if((c.tagName==='INPUT' && !c.checked) || (c.tagName!=='INPUT' && c.getAttribute('aria-checked')!=='true')){if(c.closest('tr, [role=\"row\"]')){c.click();}}});})();"

for country in countries:
    print(f'Clicking search box for {country}...')
    click(1500, 1050)
    time.sleep(1)
    
    print('Clearing search box...')
    for _ in range(15):
        send_key('backspace')
    time.sleep(1)
    
    print(f'Typing {country}...')
    type_text(country)
    time.sleep(2)
    
    print('Executing JS to click checkbox...')
    send_key('f6')
    time.sleep(1)
    type_text(js_code)
    time.sleep(1)
    send_key('enter')
    time.sleep(2)

print('All done!')
