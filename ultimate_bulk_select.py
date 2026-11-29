import urllib.request
import json
import time

def click(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({'x': int(x), 'y': int(y)}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def type_text(text):
    req = urllib.request.Request('http://127.0.0.1:8080/type', data=json.dumps({'text': text}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Pressing F5 to refresh...')
send_key('f5')
time.sleep(5)

countries = ['Morocco', 'Egypt', 'Saudi Arabia', 'Turkey']

for i, country in enumerate(countries):
    print(f'Processing {country}...')
    
    if i == 0:
        click_y = 704
    else:
        click_y = 680
        
    print(f'Clicking search box at (1168, {click_y})...')
    click(1168, click_y)
    time.sleep(1)
    
    print('Clearing search box...')
    for _ in range(20):
        send_key('backspace')
    time.sleep(0.5)
    
    print(f'Typing {country}...')
    type_text(country)
    time.sleep(2)
    
    print('Tabbing to checkbox and checking...')
    send_key('tab')
    time.sleep(0.5)
    send_key('space')
    time.sleep(2)

print('Opening bulk edit modal...')
send_key('f3')
time.sleep(0.5)
for _ in range(20):
    send_key('backspace')
time.sleep(0.1)
type_text('Set prices')
time.sleep(1)
send_key('enter')
time.sleep(0.5)
send_key('esc')
time.sleep(0.2)
send_key('enter')
time.sleep(4)
