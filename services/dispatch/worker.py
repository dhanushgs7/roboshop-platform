"""Small RoboShop order-consumption demo; uses no external shipping or payment API."""
import json
import logging
import os
import signal
import time
from pathlib import Path

LOG = logging.getLogger("dispatch")
READY = Path("/tmp/dispatch-ready")


def order_id(body):
    """Validate the order envelope and return a safe identifier for evidence."""
    data = json.loads(body)
    value = data.get("orderid") if isinstance(data, dict) else None
    if not isinstance(value, str) or not value or len(value) > 128 or not all(c.isalnum() or c in "-_" for c in value):
        raise ValueError("Invalid order identifier")
    if not isinstance(data.get("cart"), dict):
        raise ValueError("Missing cart")
    return value


def consume(channel, method, properties, body):
    try:
        identifier = order_id(body)
    except (ValueError, TypeError, UnicodeError):
        LOG.warning("Rejecting malformed order")
        channel.basic_nack(delivery_tag=method.delivery_tag, requeue=False)
        return
    # Acknowledgement after demonstrable processing; no claim of real fulfilment.
    LOG.info("Order %s processed", identifier)
    channel.basic_ack(delivery_tag=method.delivery_tag)


def main():
    import pika
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
    host = os.environ["AMQP_HOST"]
    credentials = pika.PlainCredentials(os.environ["AMQP_USER"], os.environ["AMQP_PASS"])
    stop = False
    conn = None
    def shutdown(*_):
        nonlocal stop
        stop = True
        if conn and conn.is_open:
            conn.add_callback_threadsafe(lambda: conn.close())
    signal.signal(signal.SIGTERM, shutdown)
    signal.signal(signal.SIGINT, shutdown)
    delay = 1
    while not stop:
        READY.unlink(missing_ok=True)
        try:
            conn = pika.BlockingConnection(pika.ConnectionParameters(host=host, credentials=credentials, heartbeat=30, blocked_connection_timeout=30, socket_timeout=10))
            ch = conn.channel()
            ch.exchange_declare(exchange="robot-shop", exchange_type="direct", durable=True)
            ch.queue_declare(queue="orders", durable=True)
            ch.queue_bind(queue="orders", exchange="robot-shop", routing_key="orders")
            ch.basic_qos(prefetch_count=1)
            ch.basic_consume(queue="orders", on_message_callback=consume, auto_ack=False)
            READY.touch()
            LOG.info("RabbitMQ order consumer ready")
            delay = 1
            ch.start_consuming()
        except (pika.exceptions.AMQPError, OSError):
            if not stop:
                LOG.warning("RabbitMQ connection unavailable; retrying")
        finally:
            READY.unlink(missing_ok=True)
            if conn and conn.is_open:
                conn.close()
        if not stop:
            time.sleep(delay)
            delay = min(delay * 2, 30)


if __name__ == "__main__":
    main()
