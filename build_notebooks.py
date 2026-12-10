"""Generate portable Jupyter notebooks and smoke-test their Python cells."""
import argparse
import json
import os
from pathlib import Path

HOME = Path(__file__).resolve().parent
SETUP = """from pathlib import Path
import sqlite3
import sys
import pandas as pd
from IPython.display import display, Image

root = next(path for path in (Path.cwd(), *Path.cwd().parents) if (path / 'pipeline.py').exists())
sys.path.insert(0, str(root))
outputs = root / 'outputs'
if not (root / 'olist.sqlite').is_file():
    raise FileNotFoundError('Run python pipeline.py PATH_TO_ZIP from the project folder first.')

def read(name):
    return pd.read_csv(outputs / (name + '.csv'))

def show_chart(name):
    display(Image(filename=str(outputs / (name + '.png'))))
"""
PAGES = {
    '01_cleaning': ('Cleaning and validation', [
        ('Inspect all nine sources, key quality, and nulls. The pipeline retains raw source grains.',
         "display(read('table_profile'))\ndisplay(read('column_profile').sort_values('nulls', ascending=False).head(12))"),
        ('Review relationship coverage and assertions. Translation and ZIP matches are optional lookups.',
         "display(read('relationships'))\ndisplay(read('validation'))\nassert read('validation')['result'].eq('PASS').all()"),
        ('Verify SQLite order grain and examine how cents are stored.',
         "with sqlite3.connect(root / 'olist.sqlite') as db:\n    display(pd.read_sql_query('SELECT COUNT(*) AS row_count, COUNT(DISTINCT order_id) AS orders FROM order_fact', db))"),
    ]),
    '02_sales_eda': ('Sales, payments and geography', [
        ('Review commercial KPIs. Delivered merchandise is gross item price in BRL.',
         "display(read('02_executive_totals'))\ndisplay(read('06_category_sales').head(10))\nshow_chart('monthly_revenue')"),
        ('Trace payment gaps by status and inspect the geographic footprint.',
         "display(read('24_payment_reconciliation'))\ndisplay(read('08_state_sales').head())\nshow_chart('order_geography')"),
    ]),
    '03_rfm_cohorts': ('RFM and retention', [
        ('Compute RFM from order fact data using the same callable as the pipeline.',
         "from analysis import customer_rfm, cohorts\nwith sqlite3.connect(root / 'olist.sqlite') as db:\n    delivered = pd.read_sql_query('SELECT * FROM delivered', db)\nrfm = customer_rfm(delivered)\ndisplay(rfm.groupby('segment').size().rename('customers').to_frame())"),
        ('Group customers by first purchase month. Month 0 is the cohort denominator. Future ages remain absent.',
         "retention = cohorts(delivered)\ndisplay(retention.query('age_month <= 2').head(9))\nassert retention.query('age_month == 0')['retention'].eq(1).all()\nshow_chart('cohort_heatmap')"),
    ]),
    '04_logistics_sellers': ('Delivery and seller performance', [
        ('Use eligible orders for the SLA and non-negative durations for percentiles.',
         "display(read('13_delivery_sla'))\ndisplay(read('sla_percentiles'))\ndisplay(read('16_shipping_lanes'))\nshow_chart('delay_reviews')"),
        ('Read the seller/order scorecard and concentration. A multi-seller order can appear in several scorecards.',
         "display(read('18_seller_scorecard').head(10))\nshow_chart('seller_concentration')"),
    ]),
    '05_advanced': ('Basket, Pareto and review associations', [
        ('Support uses all delivered orders with item rows. Pairs must occur in at least ten orders.',
         "from analysis import category_pairs\nwith sqlite3.connect(root / 'olist.sqlite') as db:\n    items = pd.read_sql_query('SELECT order_id, category FROM item_fact', db)\npairs = category_pairs(items)\ndisplay(pairs.head(10))"),
        ('Find how many ranked categories reach 80% of item revenue.',
         "pareto = read('26_category_pareto')\nthreshold = pareto['cumulative_pct'].ge(80).to_numpy().argmax() + 1\nprint(f'{threshold} categories out of {len(pareto)} reach 80%')\ndisplay(read('30_review_freight_bands'))"),
    ]),
}
def build(smoke):
    if smoke:
        os.chdir(HOME.parent)
    for name, (title, sections) in PAGES.items():
        cells = []
        def add(kind, source):
            cell = {'cell_type':kind,'id':f'{name}-{len(cells)}','metadata':{},'source':source}
            if kind == 'code':
                cell.update(execution_count=None,outputs=[])
            cells.append(cell)
        add('markdown',f'# {title}\nRun the pipeline first, then run all cells.')
        add('code',SETUP)
        for explanation,code in sections:
            add('markdown',explanation)
            add('code',code)
        notebook = {'cells':cells,'metadata':{'kernelspec':{'display_name':'Python 3','language':'python','name':'python3'}},'nbformat':4,'nbformat_minor':5}
        (HOME/f'{name}.ipynb').write_text(json.dumps(notebook,indent=2),encoding='utf-8')
        if smoke:
            namespace = {}
            for index,cell in enumerate(cells):
                if cell['cell_type']=='code':
                    exec(compile(cell['source'],f'{name}:{index}','exec'),namespace)
            print(f'PASS {name}')

if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--smoke',action='store_true')
    build(parser.parse_args().smoke)
