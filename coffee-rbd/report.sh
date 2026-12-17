#!/bin/bash
# Автор: Мухаметзянова Дильбар, группа БАСБ252
# Сводные отчеты на центре: bash report.sh
cd "$(dirname "$0")"; source lib.sh
sql center -t < sql/30_reports.sql
