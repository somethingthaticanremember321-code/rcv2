import os
import io
import time
from fastapi import FastAPI, Request
from fastapi.responses import Response, JSONResponse, HTMLResponse
import uvicorn
import pyautogui
from PIL import ImageGrab

app = FastAPI(title="Desktop Companion API")

@app.get("/")
def read_root():
    return HTMLResponse("""
    <html>
        <head><title>Desktop Companion</title></head>
        <body style="font-family: sans-serif; padding: 2rem;">
            <h2>🚀 Desktop Companion is Running</h2>
            <p>The background agent can now securely connect to this API.</p>
            <ul>
                <li><a href="/status">View Status</a></li>
                <li><a href="/screenshot">View Live Screenshot</a></li>
            </ul>
        </body>
    </html>
    """)

@app.get("/status")
def get_status():
    screen_width, screen_height = pyautogui.size()
    return {
        "status": "RUNNING",
        "session": "Interactive",
        "screen": {"width": screen_width, "height": screen_height}
    }

@app.get("/screenshot")
def get_screenshot():
    try:
        import dxcam
        
        # dxcam uses Windows DXGI (DirectX Desktop Duplication)
        # This completely bypasses the GPU mismatch causing the black screen
        camera = dxcam.create(output_color="BGR")
        frame = camera.grab()
        
        if frame is None:
            # Fallback if first grab is empty
            camera.start(target_fps=10)
            time.sleep(0.2)
            frame = camera.get_latest_frame()
            camera.stop()
            
        if frame is not None:
            # Convert BGR numpy array to JPEG
            import cv2
            _, buffer = cv2.imencode('.jpg', frame, [int(cv2.IMWRITE_JPEG_QUALITY), 85])
            
            # Clean up dxcam to free memory
            del camera
            return Response(content=buffer.tobytes(), media_type="image/jpeg")
        else:
            del camera
            return JSONResponse(status_code=500, content={"error": "DXGI capture returned empty frame."})
            
    except ImportError:
        return JSONResponse(status_code=500, content={"error": "Missing dxcam or opencv. Run: pip install dxcam opencv-python"})
    except Exception as e:
        return JSONResponse(status_code=500, content={"error": str(e)})

@app.get("/cookies")
def get_cookies():
    import os
    import json
    import base64
    import sqlite3
    import win32crypt
    from Cryptodome.Cipher import AES
    import shutil
    
    try:
        # Get encryption key
        local_state_path = os.path.join(os.environ['USERPROFILE'], r'AppData\Local\Google\Chrome\User Data\Local State')
        with open(local_state_path, 'r', encoding='utf-8') as f:
            local_state = json.loads(f.read())
        key = base64.b64decode(local_state['os_crypt']['encrypted_key'])[5:]
        key = win32crypt.CryptUnprotectData(key, None, None, None, 0)[1]
        
        # Copy cookie db
        db_path = os.path.join(os.environ['USERPROFILE'], r'AppData\Local\Google\Chrome\User Data\Default\Network\Cookies')
        temp_db = os.path.join(os.environ['USERPROFILE'], r'AppData\Local\Temp\temp_cookies.db')
        shutil.copyfile(db_path, temp_db)
        
        # Connect and extract
        conn = sqlite3.connect(temp_db)
        cursor = conn.cursor()
        cursor.execute("SELECT host_key, name, encrypted_value FROM cookies WHERE host_key LIKE '%google.com%'")
        
        cookies = []
        for host, name, encrypted_value in cursor.fetchall():
            try:
                iv = encrypted_value[3:15]
                payload = encrypted_value[15:]
                cipher = AES.new(key, AES.MODE_GCM, iv)
                decrypted_value = cipher.decrypt(payload)[:-16].decode()
                cookies.append({"domain": host, "name": name, "value": decrypted_value})
            except Exception:
                pass
                
        conn.close()
        os.remove(temp_db)
        
        return {"cookies": cookies}
    except Exception as e:
        return JSONResponse(status_code=500, content={"error": str(e)})

@app.post("/mouse/click")
async def mouse_click(request: Request):
    data = await request.json()
    x = data.get("x")
    y = data.get("y")
    button = data.get("button", "left")
    
    if x is not None and y is not None:
        pyautogui.click(x=x, y=y, button=button)
        return {"status": "clicked", "x": x, "y": y}
    return JSONResponse(status_code=400, content={"error": "x and y required"})

@app.post("/keyboard/type")
async def keyboard_type(request: Request):
    data = await request.json()
    text = data.get("text")
    if text:
        pyautogui.write(text, interval=0.01)
        return {"status": "typed"}
    return JSONResponse(status_code=400, content={"error": "text required"})

@app.post("/keyboard/press")
async def keyboard_press(request: Request):
    data = await request.json()
    key = data.get("key")
    if key:
        pyautogui.press(key)
        return {"status": "pressed", "key": key}
    return JSONResponse(status_code=400, content={"error": "key required"})

@app.post("/scroll")
async def mouse_scroll(request: Request):
    data = await request.json()
    clicks = data.get("clicks", 0)
    if clicks != 0:
        pyautogui.scroll(clicks)
        return {"status": "scrolled", "clicks": clicks}
    return JSONResponse(status_code=400, content={"error": "clicks required"})

if __name__ == "__main__":
    print("\n" + "="*50)
    print("🚀 YUCK DESKTOP COMPANION SERVER RUNNING 🚀")
    print("="*50)
    print("Listening on http://127.0.0.1:8080")
    print("Leave this terminal window open.\n")
    uvicorn.run(app, host="127.0.0.1", port=8080, log_level="error")
