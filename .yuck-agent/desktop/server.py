from fastapi import FastAPI, Request
from fastapi.responses import Response, JSONResponse
import uvicorn
import time
from capture import CaptureService
from input import InputService

app = FastAPI(title='Interactive Desktop Agent')
capture_svc = CaptureService()
input_svc = InputService()

@app.get('/status')
def get_status():
    import pyautogui
    w, h = pyautogui.size()
    return {
        'running': True,
        'interactive_session': True,
        'screen': {'width': w, 'height': h},
        'capture_available': capture_svc.dxcam is not None,
        'input_available': True,
        'active_user': True,
        'timestamp': time.time()
    }

@app.get('/screenshot')
def get_screenshot():
    img_bytes, is_dxgi = capture_svc.grab()
    if img_bytes:
        return Response(content=img_bytes, media_type='image/jpeg')
    return JSONResponse(status_code=500, content={'error': 'All capture methods failed'})

@app.post('/click')
async def click(request: Request):
    data = await request.json()
    input_svc.click(data.get('x'), data.get('y'), clicks=1)
    return {'status': 'success'}

@app.post('/move')
async def move(request: Request):
    data = await request.json()
    import pyautogui
    pyautogui.moveTo(data.get('x'), data.get('y'))
    return {'status': 'success'}

@app.post('/type')
async def type_text(request: Request):
    data = await request.json()
    input_svc.type_text(data.get('text', ''))
    return {'status': 'success'}

@app.post('/key')
async def key(request: Request):
    data = await request.json()
    input_svc.press_key(data.get('key', ''))
    return {'status': 'success'}

@app.post('/hotkey')
async def hotkey(request: Request):
    data = await request.json()
    import pyautogui
    pyautogui.hotkey(*data.get('keys', []))
    return {'status': 'success'}

if __name__ == '__main__':
    print('==================================================')
    print('?? INTERACTIVE DESKTOP AGENT (DXGI ENABLED) ??')
    print('==================================================')
    print('Starting on http://127.0.0.1:8080...')
    uvicorn.run(app, host='127.0.0.1', port=8080, log_level='error')
