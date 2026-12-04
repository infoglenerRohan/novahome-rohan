#!/usr/bin/env python3
"""Generate NovaHome sample data for `sf data import tree`.

All data is FICTIONAL: invented names, example.com emails (reserved domain,
never delivers), 555-01xx phone numbers (reserved for fiction), made-up order,
serial and tracking numbers.

Dates are relative to the day you run this, so warranties land in a useful mix
of Active / expiring-soon / Expired.

    python3 scripts/generate-sample-data.py            # writes data/*.json
    sf data import tree --plan data/novahome-plan.json -o agentforceTrain1
"""
import json
import os
from datetime import date, timedelta

TODAY = date.today()
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data")


def d(days_from_today):
    return (TODAY + timedelta(days=days_from_today)).isoformat()


def add_years(dt, years):
    try:
        return dt.replace(year=dt.year + years)
    except ValueError:  # 29-Feb
        return dt.replace(year=dt.year + years, day=28)


def rec(sobject, ref, **fields):
    return {"attributes": {"type": sobject, "referenceId": ref}, **fields}


# ---------------------------------------------------------------- Accounts (4)
regions = ["North", "South", "East", "West"]
accounts = [rec("Account", f"Acc{r}", Name=f"NovaHome Customers - {r}",
                Description=f"Retail customer group, {r} region (sample data).")
            for r in regions]

# ---------------------------------------------------------------- Contacts (10)
people = [  # first, last, region, loyalty tier, points, member-since (days ago)
    ("Priya", "Natarajan", "North", "Gold", 12450, 1400),
    ("Marcus", "Bell", "North", "Silver", 4300, 800),
    ("Elena", "Kovac", "South", "Gold", 9800, 1100),
    ("Tomas", "Reyes", "South", "Bronze", 650, 120),
    ("Aisha", "Bello", "East", "Silver", 3900, 600),
    ("Liam", "Doherty", "East", "Bronze", 0, 30),
    ("Mei", "Chen", "West", "Gold", 15200, 1800),
    ("Jonas", "Weber", "West", "Silver", 2750, 500),
    ("Sofia", "Marin", "North", "Bronze", 900, 200),
    ("Daniel", "Okafor", "South", "Silver", 5100, 950),
]
contacts, loyalty = [], []
for i, (fn, ln, region, tier, pts, since) in enumerate(people, start=1):
    contacts.append(rec("Contact", f"Con{i}", FirstName=fn, LastName=ln,
                        Email=f"{fn.lower()}.{ln.lower()}@example.com",
                        Phone=f"555-01{i:02d}", AccountId=f"@Acc{region}"))
    loyalty.append(rec("Loyalty_Member__c", f"Loy{i}", Contact__c=f"@Con{i}",
                       Tier__c=tier, Points__c=pts, Member_Since__c=d(-since)))
tier_of = {f"Con{i}": p[3] for i, p in enumerate(people, start=1)}

# ---------------------------------------------------------------- Products (6)
products_def = [  # ref, name, code, major?
    ("ProdFridge", "NovaHome FrostLine Refrigerator", "REF-200", True),
    ("ProdWasher", "NovaHome AquaWave Washer", "WSH-310", True),
    ("ProdDryer", "NovaHome DryPro Dryer", "DRY-320", True),
    ("ProdOven", "NovaHome ChefMaster Oven", "OVN-410", True),
    ("ProdDish", "NovaHome CleanSweep Dishwasher", "DSH-220", True),
    ("ProdKettle", "NovaHome BrewQuick Kettle", "KET-050", False),
]
major = {ref: m for ref, _, _, m in products_def}
products = [rec("Product2", ref, Name=name, ProductCode=code, IsActive=True,
                Description=("Major appliance: 2-year warranty (3 for Gold members)."
                             if m else "Small appliance: 1-year replacement-only warranty."))
            for ref, name, code, m in products_def]

# ---------------------------------------------------------------- Warranties (10)
# (contact, product, purchased N days ago, forced status or None, internal note)
warranty_def = [
    ("Con1", "ProdFridge", 540, None, None),            # Gold, active 3y
    ("Con2", "ProdWasher", 700, None, None),            # Silver, expires ~in 30 days
    ("Con3", "ProdOven", 1000, None, None),              # Gold extended, still active
    ("Con4", "ProdKettle", 400, None, None),             # small appliance, expired
    ("Con5", "ProdDish", 200, None, None),               # active
    ("Con6", "ProdDryer", 800, None, None),              # expired (2y)
    ("Con7", "ProdWasher", 1080, None, None),            # Gold, expires ~in 15 days
    ("Con8", "ProdFridge", 300, "Claimed", "Compressor fault reported; claim approved, technician booked."),
    ("Con9", "ProdOven", 90, "Void", "Unit damaged by power surge per technician report: excluded under policy."),
    ("Con10", "ProdDish", 450, None, None),              # active
]
warranties, orders = [], {}
for i, (con, prod, ago, forced, note) in enumerate(warranty_def, start=1):
    purchase = TODAY - timedelta(days=ago)
    gold = tier_of[con] == "Gold" and major[prod]
    years = (3 if gold else 2) if major[prod] else 1
    expiry = add_years(purchase, years)
    status = forced or ("Active" if expiry >= TODAY else "Expired")
    order_no = f"NH-{100200 + i}"
    orders[con] = (order_no, prod, purchase)
    fields = dict(Contact__c=f"@{con}", Product__c=f"@{prod}", Order_Number__c=order_no,
                  Serial_Number__c=f"SN{prod[4:7].upper()}{730000 + i * 137}",
                  Purchase_Date__c=purchase.isoformat(), Expiry_Date__c=expiry.isoformat(),
                  Coverage_Type__c="Gold Extended" if gold else "Standard", Status__c=status)
    if note:
        fields["Internal_Notes__c"] = note
    warranties.append(rec("Warranty__c", f"War{i}", **fields))

# ---------------------------------------------------------------- Shipments (10)
carriers = ["NovaHome Delivery", "DHL", "FedEx", "UPS"]
shipments = []
# 5 historic deliveries tied to warranty orders above
for i, con in enumerate(["Con1", "Con3", "Con5", "Con8", "Con10"], start=1):
    order_no, prod, purchase = orders[con]
    ship = purchase + timedelta(days=1)
    shipments.append(rec("Shipment__c", f"Shp{i}", Contact__c=f"@{con}", Product__c=f"@{prod}",
                         Order_Number__c=order_no, Carrier__c=carriers[i % 4],
                         Tracking_Number__c=f"TRK{880000 + i * 211}", Status__c="Delivered",
                         Ship_Date__c=ship.isoformat(),
                         Estimated_Delivery__c=(ship + timedelta(days=3)).isoformat()))
# 5 open orders in different states
open_orders = [  # contact, product, status, ship offset, eta offset
    ("Con2", "ProdDryer", "In Transit", -2, 2),
    ("Con4", "ProdFridge", "Shipped", -1, 4),
    ("Con6", "ProdKettle", "Processing", None, 5),
    ("Con7", "ProdOven", "Delayed", -6, 3),   # ETA slipped
    ("Con9", "ProdWasher", "Delivered", -10, -7),
]
for j, (con, prod, status, ship_off, eta_off) in enumerate(open_orders, start=6):
    fields = dict(Contact__c=f"@{con}", Product__c=f"@{prod}", Order_Number__c=f"NH-{100300 + j}",
                  Carrier__c=carriers[j % 4], Status__c=status, Estimated_Delivery__c=d(eta_off))
    if ship_off is not None:
        fields["Ship_Date__c"] = d(ship_off)
        fields["Tracking_Number__c"] = f"TRK{880000 + j * 211}"
    shipments.append(rec("Shipment__c", f"Shp{j}", **fields))

# ---------------------------------------------------------------- write files
os.makedirs(OUT, exist_ok=True)
files = [("Account", accounts), ("Contact", contacts), ("Product2", products),
         ("Loyalty_Member__c", loyalty), ("Warranty__c", warranties), ("Shipment__c", shipments)]
plan = []
for sobject, records in files:
    fname = f"{sobject}.json"
    with open(os.path.join(OUT, fname), "w") as fh:
        json.dump({"records": records}, fh, indent=2)
        fh.write("\n")
    plan.append({"sobject": sobject, "saveRefs": True, "resolveRefs": True, "files": [fname]})
with open(os.path.join(OUT, "novahome-plan.json"), "w") as fh:
    json.dump(plan, fh, indent=2)
    fh.write("\n")

total = sum(len(r) for _, r in files)
print(f"Wrote {total} records to {os.path.normpath(OUT)} (as of {TODAY.isoformat()})")
for sobject, records in files:
    print(f"  {sobject:<18} {len(records)}")
