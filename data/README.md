# Raw data (synthetic, uncleaned)

Nine data files exactly as generated, including 360 documented formatting exceptions (see 99_data_exceptions_log.csv). Cleaning is done in SQL (sql/02_data_cleaning.sql) via views; raw files are never edited.

04_repayment_transactions.zip contains the 32 MB CSV. It is zipped only because GitHub's web upload limit is 25 MB per file. Unzip it before loading to BigQuery.

All data is synthetic and does not represent any real bank.
