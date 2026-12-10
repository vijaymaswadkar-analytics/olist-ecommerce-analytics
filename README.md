# Olist E-Commerce Sales, Customer & Business Performance Analytics

A reproducible marketplace analysis for a data analyst portfolio. The project answers how sales changed, where customer and seller activity concentrates, and how delivery outcomes relate to reviews.

## Reproduce

1. Obtain the nine-file archive from [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce). This analysis uses the supplied archive, fingerprinted in `outputs/run_manifest.json`. Keep the raw data and data-bearing derivatives out of a public repo unless permitted by the source terms. Public portfolio code can point to the original source.
2. Use Python 3.11 or newer with SQLite 3.25 or newer. Extract this project ZIP and open a terminal inside the `olist` folder.
3. Create a virtual environment with `python -m venv .venv`. Activate it with `.venv\Scripts\activate` in Windows Command Prompt or `source .venv/bin/activate` in Bash. Then run the following commands. On Windows, replace the archive path with your own quoted path. The supplied database and outputs are prebuilt and can be rebuilt.

```bash
python -m pip install -r requirements.txt
python pipeline.py "/path/to/archive.zip"
python notebooks/build_notebooks.py --smoke
python -m notebook
```

In Jupyter, open the notebooks in numerical order. To run a SQL question by itself, open `olist.sqlite` in a SQLite client and copy one named block from `sql/questions.sql`.

| Location | What to open |
|---|---|
| `docs/Executive_Report.md` | Business outcomes, numeric evidence and priorities |
| `docs/Data_Model.md` | Grains, keys and ER diagram |
| `docs/KPI_Dictionary.md` | Cohort, revenue, SLA and other metric definitions |
| `pipeline.py`, `analysis.py` | Data load, checks, analysis exports and chart generation |
| `sql/model.sql`, `sql/questions.sql` | Grain-safe views and 33 executable business questions |
| `notebooks/` | Cleaning, sales and payments, RFM/cohorts, logistics/sellers, and advanced analyses |
| `outputs/` | SQL result CSVs, charts, data profiles, validation and runtime manifest |
| `powerbi/` | CSV model, relationship and page instructions, Power Query, DAX and theme |
| `docs/Verification.md` | Verification scope and outstanding desktop checks |

## Portfolio bullets

- Built a reproducible Python and SQLite pipeline for nine Olist sources, profiling keys and nulls and reconciling metrics across order, item, payment and review grains.
- Wrote 33 executable SQLite business queries and produced verified analyses covering 96,478 delivered orders, RFM, cohorts, seller concentration, freight and delivery SLAs.
- Prepared a four-page Power BI build package with typed sources, DAX measures and documented star-schema relationships. Update this bullet after personally building and testing the PBIX.

For a GitHub portfolio, create an empty repo and push the source, notebooks, documentation, and selected permitted aggregate outputs. The bundled ignore rules keep generated database and CSV assets out by default. The project archive contains the database and derived outputs for local inspection.
