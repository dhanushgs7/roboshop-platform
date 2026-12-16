import unittest
from types import SimpleNamespace
from unittest.mock import Mock
import worker

class WorkerTests(unittest.TestCase):
    def test_valid_order(self):
        self.assertEqual(worker.order_id(b'{"orderid":"demo-123","cart":{"items":[]}}'),"demo-123")
    def test_reject_bad_id(self):
        with self.assertRaises(ValueError):worker.order_id(b'{"orderid":"line\\nfeed","cart":{}}')
    def test_reject_missing_cart(self):
        with self.assertRaises(ValueError):worker.order_id(b'{"orderid":"abc"}')
    def test_ack_order(self):
        channel=Mock()
        worker.consume(channel,SimpleNamespace(delivery_tag=10),None,b'{"orderid":"demo","cart":{}}')
        channel.basic_ack.assert_called_once_with(delivery_tag=10)
    def test_nack_invalid(self):
        channel=Mock()
        worker.consume(channel,SimpleNamespace(delivery_tag=11),None,b'bad json')
        channel.basic_nack.assert_called_once_with(delivery_tag=11,requeue=False)
if __name__=="__main__":unittest.main()
