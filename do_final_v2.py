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

print('Opening modal via JS...')
js_code1 = "javascript:(function(){const els=Array.from(document.querySelectorAll('*'));const sp=els.find(e=>e.textContent==='Set prices' || e.textContent==='Update exchange rates');if(sp)sp.click();})();"
send_key('f6')
time.sleep(1)
type_text(js_code1)
time.sleep(1)
send_key('enter')
time.sleep(4)

countries = ['Morocco', 'Egypt', 'Saudi Arabia', 'Turkey']
js_code2 = "javascript:(function(){document.querySelectorAll('input[type=\"checkbox\"], [role=\"checkbox\"], div[role=\"checkbox\"]').forEach(c => {if((c.tagName==='INPUT' && !c.checked) || (c.tagName!=='INPUT' && c.getAttribute('aria-checked')!=='true')){if(c.closest('tr, [role=\"row\"]')){c.click();}}});})();"

for country in countries:
    print(f'Clicking search box for {country}...')
    click(1500, 1050)
    time.sleep(1)
    
    print('Clearing search box...')
    for _ in range(25):
        send_key('backspace')
    time.sleep(1)
    
    print(f'Typing {country}...')
    type_text(country)
    time.sleep(2)
    
    print('Scrolling down...')
    send_key('pagedown')
    time.sleep(1)
    
    print('Executing JS to click checkbox...')
    send_key('f6')
    time.sleep(1)
    type_text(js_code2)
    time.sleep(1)
    send_key('enter')
    time.sleep(2)
    
    print('Scrolling up...')
    send_key('pageup')
    time.sleep(1)
    # Give it time to scroll back up smoothly
    time.sleep(1)

print('Clicking Set price button on blue bar...')
js_code3 = "javascript:(function(){const b=Array.from(document.querySelectorAll('button')).find(b=>b.textContent.trim()==='Set price');if(b)b.click();})();"
send_key('f6')
time.sleep(1)
type_text(js_code3)
time.sleep(1)
send_key('enter')
time.sleep(3)

print('Done!')
