/* DuckDB's C API on QNX: open, create, insert, query, close.
 * duckdb.h comes first: on QNX it must be included before system headers
 * (see README, "What broke" #7). */
#include "duckdb.h"

#include <stdio.h>

int main(void) {
    duckdb_database db;
    duckdb_connection con;
    duckdb_result res;
    if (duckdb_open("/tmp/duck/capi.db", &db) != DuckDBSuccess) { puts("open failed"); return 1; }
    if (duckdb_connect(db, &con) != DuckDBSuccess) { puts("connect failed"); return 1; }
    duckdb_query(con, "DROP TABLE IF EXISTS readings", NULL);
    duckdb_query(con, "CREATE TABLE readings(cycle INTEGER, volts DOUBLE)", NULL);
    duckdb_query(con, "INSERT INTO readings VALUES (1, 4.2), (1, 3.9), (2, 4.1), (2, 3.7)", NULL);
    if (duckdb_query(con, "SELECT cycle, round(avg(volts), 2) FROM readings GROUP BY cycle ORDER BY cycle",
                     &res) != DuckDBSuccess) {
        printf("query failed: %s\n", duckdb_result_error(&res));
        return 1;
    }
    for (idx_t r = 0; r < duckdb_row_count(&res); r++)
        printf("cycle %d: average %.2f V\n", (int)duckdb_value_int32(&res, 0, r), duckdb_value_double(&res, 1, r));
    duckdb_destroy_result(&res);
    duckdb_disconnect(&con);
    duckdb_close(&db);
    return 0;
}
