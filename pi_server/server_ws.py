#!/usr/bin/env python3
"""
Simple WebSocket server that pushes temperature readings to connected clients.
Install: pip install websockets
Run: python3 server_ws.py
"""
import asyncio
import random
import websockets

PORT = 5001

async def send_temps(websocket, path):
    try:
        while True:
            # Replace this with actual sensor reading
            temp = round(36.0 + random.random() * 1.5, 1)
            await websocket.send(str(temp))
            await asyncio.sleep(1)
    except websockets.exceptions.ConnectionClosed:
        pass

async def main():
    async with websockets.serve(send_temps, "0.0.0.0", PORT):
        print(f"WebSocket server listening on ws://0.0.0.0:{PORT}/")
        await asyncio.Future()  # run forever

if __name__ == '__main__':
    asyncio.run(main())
