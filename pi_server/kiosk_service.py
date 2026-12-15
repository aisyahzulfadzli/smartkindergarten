"""
kiosk_service.py

Runs on Raspberry Pi. Responsibilities:
- Camera loop: scan QR codes (pyzbar + OpenCV)
- Trigger buzzer (GPIO) when QR scanned
- Read temperature from K3 or other thermometer (serial) or fallback to simulated
- Serve HTTP endpoints for mobile app to poll: /get_system_data and /get_temp

Usage:
  python3 kiosk_service.py

Adjust `GPIO_BUZZER_PIN`, `SERIAL_PORT`, and camera index as needed.
"""

from flask import Flask, jsonify
from threading import Thread, Lock
import time
import json
import random
import asyncio

# Optional imports; if not running on Pi, these will be handled
try:
    import RPi.GPIO as GPIO
    gpio_available = True
except Exception:
    gpio_available = False

try:
    import cv2
    from pyzbar.pyzbar import decode
    cv_available = True
except Exception:
    cv_available = False

try:
    import serial
    serial_available = True
except Exception:
    serial_available = False

app = Flask(__name__)
state_lock = Lock()

# WebSocket globals
ws_loop = None
ws_clients = set()

# Shared state
last_student_id = "Waiting for Scan..."
last_temperature = "0.0"
waiting_for_temp = False

# Config
GPIO_BUZZER_PIN = 18  # change to your buzzer pin (BCM)
CAMERA_INDEX = 0      # change to 0 or 1 depending on camera
SERIAL_PORT = '/dev/ttyUSB0'  # change for your K3 device if it exposes serial
SERIAL_BAUD = 9600

# Setup GPIO
if gpio_available:
    GPIO.setmode(GPIO.BCM)
    GPIO.setup(GPIO_BUZZER_PIN, GPIO.OUT, initial=GPIO.LOW)


def buzz(duration=0.15):
    """Trigger buzzer for a short duration."""
    if gpio_available:
        GPIO.output(GPIO_BUZZER_PIN, GPIO.HIGH)
        time.sleep(duration)
        GPIO.output(GPIO_BUZZER_PIN, GPIO.LOW)
    else:
        print("[buzz] (simulated)")


def read_temperature_from_serial():
    """Attempt to read temperature from a serial device.
    This function expects the thermometer to send a numeric temp value or a line containing it.
    Adjust parsing according to your thermometer output format.
    Returns string temperature or empty if not available.
    """
    if not serial_available:
        return ""
    try:
        with serial.Serial(SERIAL_PORT, SERIAL_BAUD, timeout=2) as ser:
            # flush
            ser.reset_input_buffer()
            t0 = time.time()
            while time.time() - t0 < 4:
                line = ser.readline().decode(errors='ignore').strip()
                if not line:
                    continue
                # Extract digits and dot
                import re
                m = re.search(r"\d+\.?\d*", line)
                if m:
                    return m.group(0)
    except Exception as e:
        print(f"Serial read error: {e}")
    return ""


def simulated_temperature():
    return f"{round(36.0 + random.random()*1.8, 1)}"


def camera_loop():
    global last_student_id, waiting_for_temp
    if not cv_available:
        print("OpenCV/pyzbar not available — camera loop disabled")
        return

    cap = cv2.VideoCapture(CAMERA_INDEX)
    if not cap.isOpened():
        print("Failed to open camera. Check camera index and drivers.")
        return

    print("Camera loop started — scanning for QR codes...")
    last_seen = None
    last_seen_time = 0

    while True:
        ret, frame = cap.read()
        if not ret:
            time.sleep(0.1)
            continue

        # convert to gray (pyzbar works on color too)
        gray = cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)
        codes = decode(gray)
        if codes:
            # handle first code only
            code = codes[0]
            data = code.data.decode('utf-8').strip()
            now = time.time()
            # simple debounce: ignore repeats within 3 seconds
            if data != last_seen or (now - last_seen_time) > 3:
                print(f"QR detected: {data}")
                last_seen = data
                last_seen_time = now
                with state_lock:
                    last_student_id = data
                    waiting_for_temp = True
                # notify websocket clients about new student id
                try:
                    if ws_loop is not None:
                        # schedule broadcast on the websocket event loop
                        asyncio.run_coroutine_threadsafe(broadcast_state(), ws_loop)
                except Exception as e:
                    print(f"WS notify error: {e}")
                # beep buzzer to indicate QR read
                buzz(0.2)
        time.sleep(0.05)


def temp_reader_loop(poll_interval=1.0):
    global last_temperature, waiting_for_temp
    print("Temperature reader started")
    while True:
        with state_lock:
            need_temp = waiting_for_temp
        if need_temp:
            # try serial read first
            temp = read_temperature_from_serial()
            if not temp:
                # fallback simulated (for testing)
                temp = simulated_temperature()
            with state_lock:
                last_temperature = temp
                waiting_for_temp = False
            # notify websocket clients about updated temperature
            try:
                if ws_loop is not None:
                    asyncio.run_coroutine_threadsafe(broadcast_state(), ws_loop)
            except Exception as e:
                print(f"WS notify error: {e}")
            print(f"Temperature recorded: {temp}")
        time.sleep(poll_interval)


@app.route('/get_temp')
def get_temp():
    with state_lock:
        return jsonify({'temperature': str(last_temperature)})


@app.route('/get_system_data')
def get_system_data():
    with state_lock:
        return jsonify({'student_id': str(last_student_id), 'temperature': str(last_temperature)})


@app.route('/reset', methods=['POST'])
def reset():
    global last_student_id, last_temperature, waiting_for_temp
    with state_lock:
        last_student_id = "Waiting for Scan..."
        last_temperature = "0.0"
        waiting_for_temp = False
    return jsonify({'status': 'ok'})


async def ws_handler(websocket, path):
    # register
    ws_clients.add(websocket)
    try:
        # keep the connection open; echo nothing, just wait for client
        async for _ in websocket:
            pass
    except Exception:
        pass
    finally:
        ws_clients.discard(websocket)


async def broadcast_state():
    if not ws_clients:
        return
    with state_lock:
        payload = json.dumps({
            'student_id': str(last_student_id),
            'temperature': str(last_temperature)
        })
    dead = []
    for ws in list(ws_clients):
        try:
            await ws.send(payload)
        except Exception:
            dead.append(ws)
    for d in dead:
        ws_clients.discard(d)


def start_ws_server(host='0.0.0.0', port=5001):
    global ws_loop
    import websockets
    async def _run():
        server = await websockets.serve(ws_handler, host, port)
        print(f"WebSocket server listening on ws://{host}:{port}")
        await server.wait_closed()

    # Run asyncio loop in this thread
    loop = asyncio.new_event_loop()
    ws_loop = loop
    asyncio.set_event_loop(loop)
    try:
        loop.run_until_complete(_run())
    finally:
        loop.close()


if __name__ == '__main__':
    # Start camera and temp threads
    cam_thread = Thread(target=camera_loop, daemon=True)
    cam_thread.start()

    temp_thread = Thread(target=temp_reader_loop, daemon=True)
    temp_thread.start()

    # Start Flask server
    # Bind to 0.0.0.0 so your phone can reach it on LAN
    print("Starting HTTP server on 0.0.0.0:5000")
    app.run(host='0.0.0.0', port=5000)
