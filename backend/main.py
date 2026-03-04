import os
import shutil
import uuid
import pandas as pd
from fastapi import FastAPI, UploadFile, Form, BackgroundTasks
from pydantic import BaseModel
import torch
import traceback

app = FastAPI(title="DORZ Zebrafish Analysis Backend")

# Ensure GPU availability
if not torch.cuda.is_available():
    print("WARNING: CUDA is not available. GPU acceleration is mandatory for optimal speed.")
else:
    print(f"CUDA is available! Using GPU: {torch.cuda.get_device_name(0)}")

# Dummy stub for the tracker (In real scenario, use DeepLabCut, idtracker.ai, sleap, etc.)
def run_id_tracker(video_path: str, output_csv: str):
    """
    Simulates a GPU-accelerated ID tracking process. 
    In reality, this would spawn a subprocess or call a tracking library that uses CUDA.
    """
    print(f"Tracking video {video_path} on GPU...")
    # Simulate processing time depending on the length of video (it's fast because of CUDA :))
    # For now, just generate a dummy RAW CSV with noise and null values
    import time
    time.sleep(2)
    
    with open(output_csv, 'w') as f:
        f.write("frame,time,x,y,speed\n")
        f.write("0,0.0,10,15,2.1\n")
        f.write("1,0.5,12,17,2.8\n")
        f.write("2,1.0,12,17,0.0\n")
        f.write("3,1.5,15,19,3.2\n")
        f.write("4,2.0,,,\n") # Null values
        f.write("5,2.5,16,20,None\n")
        f.write("6,3.0,18,22,2.9\n")
        f.write("7,3.5,20,25,0.0\n")
        f.write("8,4.0,22,28,3.0\n")

def clean_and_smooth_data(input_csv: str, output_csv: str):
    """
    Data cleaning:
    - Load raw CSV.
    - Remove null values.
    - Smooth the data (moving average or interpolation).
    """
    try:
        df = pd.read_csv(input_csv)
        
        # 1. Cleaning: Clean numeric strings and handle 'None'/empty strings 
        df['speed'] = pd.to_numeric(df['speed'], errors='coerce')
        
        # 2. Removing null values (Alternatively we could interpolate them)
        df_cleaned = df.dropna(subset=['speed'])
        
        # 3. Smoothing (Moving Average with window=2 in this example)
        df_cleaned['speed_smoothed'] = df_cleaned['speed'].rolling(window=2, min_periods=1).mean()
        
        # Save processed data
        df_cleaned.to_csv(output_csv, index=False)
        print(f"Cleaned and smoothed data saved to {output_csv}")
    except Exception as e:
        print(f"Error processing CSV: {traceback.format_exc()}")


def process_video_task(experiment_id: str, video_path: str):
    """
    Background task to process the video using CUDA and then clean the data.
    """
    print(f"--- Starting Task for Experiment {experiment_id} ---")
    
    os.makedirs("results", exist_ok=True)
    raw_csv_path = f"results/{experiment_id}_raw.csv"
    processed_csv_path = f"results/{experiment_id}_processed.csv"
    
    # Run the tracker (GPU)
    run_id_tracker(video_path, raw_csv_path)
    
    # Process the CSV data
    clean_and_smooth_data(raw_csv_path, processed_csv_path)
    
    # Here you would typically upload the processed_csv_path to Supabase 
    # and update the experiment status to 'completed_python'
    print(f"--- Completed Task for Experiment {experiment_id} ---")

@app.post("/analyze-video/")
async def analyze_video(
    experiment_id: str = Form(...),
    video: UploadFile = Form(...)
):
    os.makedirs("uploads", exist_ok=True)
    video_path = f"uploads/{experiment_id}_{video.filename}"
    
    with open(video_path, "wb") as buffer:
        shutil.copyfileobj(video.file, buffer)
        
    print(f"Received video {video.filename} for experiment {experiment_id}")
    
    # Process synchronously
    process_video_task(experiment_id, video_path)
    
    processed_csv_path = f"results/{experiment_id}_processed.csv"
    
    from fastapi.responses import FileResponse
    return FileResponse(
        processed_csv_path, 
        media_type='text/csv', 
        filename=f"{experiment_id}_processed.csv"
    )

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
