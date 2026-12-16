-- ============================================================
-- Замеры CHECK и триггера: 4 прогона, 2 метода, 2 сценария, 10 000 строк
-- Таблицы stg.bench_flights, stg.bench_flights_trg, stg.bench_results созданы в rgz.sql
-- Запуск: psql -U postgres -d air_transport_security -f tests_bench.sql
-- ============================================================
TRUNCATE stg.bench_results;

DO $bench$
DECLARE
  v_run    integer;
  v_method text;
  v_tbl    text;
  v_t0     timestamptz;
  v_err    integer;
  v_dep    timestamp;
  v_arr    timestamp;
  i        integer;
BEGIN
  FOR v_run IN 1..4 LOOP
    FOREACH v_method IN ARRAY ARRAY['check', 'trigger'] LOOP
      v_tbl := CASE v_method
                 WHEN 'check' THEN 'stg.bench_flights'
                 ELSE 'stg.bench_flights_trg'
               END;

      -- Сценарий 1: корректные данные, один INSERT
      EXECUTE format('TRUNCATE %s', v_tbl);
      v_t0 := clock_timestamp();
      EXECUTE format(
        'INSERT INTO %s (departure_time, arrival_time)
         SELECT ts, ts + interval ''2 hours''
         FROM (
           SELECT timestamp ''2026-01-01'' + g * interval ''1 minute'' AS ts
           FROM generate_series(1, 10000) AS g
         ) AS s', v_tbl);
      INSERT INTO stg.bench_results (scenario, method, run_no, rows_cnt, errors_cnt, duration_ms)
      VALUES (
        'valid', v_method, v_run, 10000, 0,
        round((extract(epoch FROM clock_timestamp() - v_t0) * 1000)::numeric, 1)
      );

      -- Сценарий 2: каждая третья строка нарушает правило
      EXECUTE format('TRUNCATE %s', v_tbl);
      v_err := 0;
      v_t0  := clock_timestamp();
      FOR i IN 1..10000 LOOP
        v_dep := timestamp '2026-01-01' + i * interval '1 minute';
        v_arr := CASE WHEN i % 3 = 0
                      THEN v_dep - interval '1 hour'
                      ELSE v_dep + interval '2 hours'
                 END;
        BEGIN
          EXECUTE format(
            'INSERT INTO %s (departure_time, arrival_time) VALUES ($1, $2)', v_tbl)
          USING v_dep, v_arr;
        EXCEPTION
          WHEN check_violation THEN
            v_err := v_err + 1;
        END;
      END LOOP;
      INSERT INTO stg.bench_results (scenario, method, run_no, rows_cnt, errors_cnt, duration_ms)
      VALUES (
        'invalid', v_method, v_run, 10000, v_err,
        round((extract(epoch FROM clock_timestamp() - v_t0) * 1000)::numeric, 1)
      );
    END LOOP;
  END LOOP;
END;
$bench$;

SELECT
  scenario,
  method,
  count(*)                   AS runs,
  max(rows_cnt)              AS rows_cnt,
  max(errors_cnt)            AS errors_cnt,
  min(duration_ms)           AS min_ms,
  round(avg(duration_ms), 1) AS avg_ms,
  max(duration_ms)           AS max_ms
FROM stg.bench_results
GROUP BY scenario, method
ORDER BY scenario, method;
