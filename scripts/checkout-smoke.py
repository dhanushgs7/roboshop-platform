"""Exercise a fake purchase through the actual frontend reverse proxy."""
import argparse
import json
from urllib.parse import quote
from urllib.request import Request, urlopen

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--base", required=True)
    args=p.parse_args()
    if args.base != "http://127.0.0.1:18081":
        p.error("Only the local forwarded demo endpoint is supported")
    def get(path, payload=None):
        data=json.dumps(payload).encode() if payload is not None else None
        with urlopen(Request(args.base+"/api/"+path, data=data, headers={"Content-Type":"application/json"}),timeout=30) as res:
            return json.load(res)
    products=get("catalogue/products")
    assert isinstance(products,list) and products,"No seeded catalogue products"
    sku=next(x["sku"] for x in products if x.get("stock",1)>0)
    anon=get("user/uniqueid")["uuid"]
    q=lambda x:quote(str(x),safe="")
    cart=get(f"cart/add/{q(anon)}/{q(sku)}/1")
    assert cart.get("items"),"Cart is empty"
    cities=get("shipping/match/US/New")
    assert cities,"Shipping seed data unavailable"
    city=cities[0]
    shipping=get(f"shipping/calc/{q(city['uuid'])}")
    shipping["location"]=city.get("name","Test city")
    cart=get(f"shipping/confirm/{q(anon)}",shipping)
    assert any(x.get("sku")=="SHIP" for x in cart["items"]),"Shipping charge absent"
    order=get(f"payment/pay/{q(anon)}",cart)
    assert isinstance(order.get("orderid"),str) and order["orderid"],"No order ID returned"
    print(json.dumps({"orderid":order["orderid"],"sku":sku,"result":"Demo checkout created order"}))
if __name__=="__main__":
    main()
