import azure.functions as func
import logging
import datetime

app = func.FunctionApp()

# 1. Ingest Flyer (HTTP Trigger)
@app.route(route="ingest_flyer", auth_level=func.AuthLevel.FUNCTION)
def ingest_flyer(req: func.HttpRequest) -> func.HttpResponse:
    logging.info('ingest_flyer triggered.')
    # Placeholder: Logic to save flyer to Blob Storage
    return func.HttpResponse("Flyer received", status_code=200)

# 2. OCR Flyer (Blob Trigger)
@app.blob_trigger(arg_name="myblob", path="flyers/{name}", connection="AzureWebJobsStorage")
def ocr_flyer(myblob: func.InputStream):
    logging.info(f"ocr_flyer triggered. Name: {myblob.name} Size: {myblob.length}")
    # Placeholder: IO processing

# 3. Extract Deals (Queue Trigger Placeholder)
# Using a timer for now or disabled queue trigger as placeholder
# Prompt: "Queue/Event placeholder"
# I'll use a queue trigger on 'ocr-completed-queue' (assuming it exists or will exist)
@app.queue_trigger(arg_name="msg", queue_name="ocr-text", connection="AzureWebJobsStorage")
def extract_deals(msg: func.QueueMessage):
    logging.info('extract_deals triggered.')

# 4. Score Confidence (Timer Placeholder)
# Runs every hour
@app.timer_trigger(schedule="0 0 * * * *", arg_name="myTimer", run_on_startup=False,
              use_monitor=False)
def score_confidence(myTimer: func.TimerRequest) -> None:
    logging.info('score_confidence triggered.')

# 5. Verify Deals (Timer Placeholder)
# Runs daily at midnight
@app.timer_trigger(schedule="0 0 0 * * *", arg_name="myTimer", run_on_startup=False,
              use_monitor=False)
def verify_deals(myTimer: func.TimerRequest) -> None:
    logging.info('verify_deals triggered.')

# 6. Serve Deals API (HTTP Trigger)
@app.route(route="serve_deals", auth_level=func.AuthLevel.ANONYMOUS)
def serve_deals_api(req: func.HttpRequest) -> func.HttpResponse:
    logging.info('serve_deals_api triggered.')
    return func.HttpResponse(
        "[{'id': '1', 'name': 'Sample Deal', 'price': 9.99}]",
        mimetype="application/json",
        status_code=200
    )
