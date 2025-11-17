import pandas as pd
import psycopg2
import plotly.express as px


connection = psycopg2.connect("dbname=sga_test_database user=sakethkoona host=localhost")

top10 = pd.read_sql("""
SELECT o.org_name, o.org_id, SUM(s.total_amount_requested) AS requested, SUM(s.reviewer_adjusted_total) AS reviewer_adjusted_total,
SUM(s.total_amount_requested) - SUM(s.reviewer_adjusted_total) AS diff FROM sga_document s JOIN organization o on s.org_id = o.org_id
GROUP BY o.org_id
ORDER BY (SUM(s.total_amount_requested) - SUM(s.reviewer_adjusted_total))
DESC
LIMIT 10;
                    """, connection)


print(top10.head())

fig = px.bar(top10, x="org_name", y=['requested', 'reviewer_adjusted_total', 'diff'], barmode="group")

fig.show()