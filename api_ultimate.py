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

countries = ['Morocco', 'Egypt', 'Saudi Arabia', 'Turkey']
# Note: blue bar might obscure the bottom. Let's make sure we click the right search box.
# In set_prices_modal.jpg, the search box is around X=1500, Y=880. Let's use 1460, 880.
search_x = 1460
search_y = 880

for i, country in enumerate(countries):
    print(f'Processing {country}...')
    
    # Click search box
    print(f'Clicking search box at ({search_x}, {search_y})...')
    click(search_x, search_y)
    time.sleep(1)
    
    # Clear search box
    print('Clearing search box...')
    for _ in range(20):
        send_key('backspace')
    time.sleep(0.5)
    
    # Type country
    print(f'Typing {country}...')
    type_text(country)
    time.sleep(2)
    
    # Tab to checkbox and check
    print('Tabbing to checkbox and checking...')
    send_key('tab')
    time.sleep(0.5)
    send_key('space')
    time.sleep(2)
