# Original local dispatch worker

The prior image `joindevops/dispatch:1.0` failed to pull publicly in the disposable runtime CI run. This small platform-owned worker implements the RoboShop queue contract (exchange `robot-shop`, routing key and durable queue `orders`) with secret-backed RabbitMQ credentials. It acknowledges valid synthetic order envelopes and logs the identifier, not real shipment fulfilment. It makes no external requests.

Run `python3 -m unittest discover -s services/dispatch -p 'test_*.py'` and `docker build -t roboshop-local/dispatch:1.0.0 services/dispatch`. For kind, load the local image into the node via `scripts/preload-kind-images.sh`. For EKS publish the image with an explicit Jenkins ECR release and promote the immutable digest; it is not assumed to exist in a public registry.
