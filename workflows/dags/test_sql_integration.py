from airflow import DAG
from airflow.decorators import dag, task
from airflow.providers.postgres.hooks.postgres import PostgresHook
from datetime import datetime


@dag(
    dag_id='postgres_hook_test_v1',
    start_date=datetime(2021, 12, 19),
    schedule='@daily',
    catchup=False,
)
def postgres_hook_example():

    @task()
    def query_organization():
        hook = PostgresHook(postgres_conn_id="test_pg")
        conn = hook.get_conn()
        cursor = conn.cursor()
        cursor.execute("SELECT * FROM organization;")
        results = cursor.fetchall()
        for row in results:
            print(row)
        cursor.close()
        conn.close()

    query_organization()


dag = postgres_hook_example()
