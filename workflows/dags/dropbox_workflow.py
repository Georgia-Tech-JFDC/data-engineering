import pandas as pd
import numpy as np
import os
import requests
import re
import string
from itertools import product
import json
# from airflow import DAG
from datetime import datetime, timedelta
# from tempfile import NamedTemporaryFile
# from airflow.decorators import dag, task
# from airflow.providers.postgres.hooks.postgres import PostgresHook
# from rapidfuzz import fuzz, process

# from airflow.models import DagRun
# from airflow.utils.state import State
# from airflow.utils.session import provide_session

import dropbox
import dropbox.files
from pprint import pprint


TOKEN = ''
#DONT PUSH WITH THIS HERE ILL EAT YOUR BUTT

dbx = dropbox.Dropbox(TOKEN)


# dbx = dropbox.Dropbox(
#     oauth2_access_token="EXPIRED_TOKEN",
#     oauth2_refresh_token="YOUR_REFRESH_TOKEN",
#     app_key="YOUR_APP_KEY",
#     app_secret="YOUR_APP_SECRET"
# )


def upload_local_files(local_path, dropbox_path):
    with open(local_path, 'rb') as f:
        dbx.files_upload(f.read(), dropbox_path)
    print(f"Uploaded {local_path} to {dropbox_path}")

def download_files(dropbox_path):
    dir = '../data/dropbox'
    os.makedirs(dir, exist_ok=True)
    # Ensure the directory exists
    
    local_path = dir + dropbox_path
    with open(local_path, 'wb') as f:
        metadata, res = dbx.files_download(dropbox_path)
        f.write(res.content)
    print(f"Downloaded {dropbox_path} to {local_path}")
    return local_path

def find_most_recent_file(folder_path=''):
    
    file_list = dbx.files_list_folder(folder_path).entries
    sorted_files = sorted(file_list, key=lambda x: x.client_modified, reverse=True)
    print(f"Most recent file: '{sorted_files[0].path_display}', uploaded on {sorted_files[0].client_modified}")
    return sorted_files[0].path_display



#can compore content hashs to see if there is a # difference in the file, if so upload it again

#can check file types on whether to download


'''
FileMetadata(client_modified=datetime.datetime(2025, 7, 18, 18, 29, 56), 
content_hash='4c2f2442f0ecd9a5ab6921dc19f5670ddf0b10fb857d718e545dd4195e82e2e7', 
export_info=NOT_SET, file_lock_info=NOT_SET, 
has_explicit_shared_members=NOT_SET, id='id:C-tPueA1j6AAAAAAAAAABg', 
is_downloadable=True, media_info=NOT_SET, 
name='sga_docs_data.csv', 
parent_shared_folder_id=NOT_SET, 
path_display='/sga_docs_data.csv', 
path_lower='/sga_docs_data.csv', 
preview_url=NOT_SET, 
property_groups=NOT_SET, 
rev='0163a385020a8a500000002f344c2d3', 
server_modified=datetime.datetime(2025, 7, 18, 18, 29, 57), 
sharing_info=NOT_SET, 
size=378838, 
symlink_info=NOT_SET)

'''

#gets all of the information of every file in dropbox
def get_all_file_data(folder_path=''):

    return [(i.content_hash, i.path_lower, i.client_modified) for i in dbx.files_list_folder(folder_path).entries]



# @provide_session
# def get_most_recent_dag_run(dag_id, session=None):
#     return session.query(DagRun) \
#         .filter(DagRun.dag_id == dag_id, DagRun.state == State.SUCCESS) \
#         .order_by(DagRun.execution_date.desc()) \
#         .first()

def download_files_after_airflow():
    most_recent_dag = datetime(2025, 7, 18, 18, 40, 2) #get_most_recent_dag_run("we'll figigure it out")
    
    files_list = get_all_file_data()
    
    files_after_dag = []
    for file in files_list:
        if file[2] > most_recent_dag:
            print(f"File {file[1]} was modified after the last DAG run.")
            files_after_dag.append(file)
        # else:
        #     print(f"File {file[1]} was not modified after the last DAG run.")

    print(files_after_dag)
    with open('../data/dropbox/previous_files/hash.csv', 'a') as f:
        for item in files_after_dag:
            download_files(item[1])
            f.write(f"{item[0]},{item[1]},{item[2]}\n")
    
# upload_local_files('../data/staging/stg_sga_docs_data.csv', '/sga_docs_data.csv')
# download_files('/yt-video-test.xlsx')

# print( dbx.files_list_folder(''))
# print('-------------')

    
    
if __name__ == "__main__":
    download_files_after_airflow()


    # @dag(
    # dag_id='JFDC_Insertion_ETL',
    # default_args=DAG_DEFAULT_ARGS,
    # start_date=datetime(2025, 1, 1),
    # schedule="@daily",
    # catchup=False
    # )