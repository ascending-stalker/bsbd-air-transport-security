-- ============================================================
-- Проверка согласованности: RLS, аудит, журнал вызовов, JIT, auditor, архивирование
-- Запуск: psql -U postgres -d air_transport_security -f tests_regression.sql
-- ============================================================
BEGIN;

DO $test$
DECLARE
  v_n1     bigint;
  v_n2     bigint;
  v_cnt    integer;
  v_bk     integer;
  v_flight integer;
  v_pass   integer;
  v_id     integer;
  v_exp    timestamptz;
BEGIN
  SELECT min(booking_id) INTO v_bk FROM app.bookings WHERE segment_id = 1;

  SELECT min(f.flight_id) INTO v_flight
  FROM app.flights AS f
  WHERE f.segment_id = 1
    AND f.status IN ('scheduled', 'boarding');

  SELECT min(passenger_id) INTO v_pass FROM app.passengers WHERE segment_id = 1;

  -- 1. RLS: reader видит только свой сегмент
  BEGIN
    SET SESSION AUTHORIZATION test_reader;
    SET ROLE app_reader;
    PERFORM app.set_session_ctx(1, 'test_reader');
    SELECT count(*) INTO v_cnt FROM app.flights WHERE segment_id <> 1;
    SELECT count(*) INTO v_n1  FROM app.flights;
    RESET ROLE; RESET SESSION AUTHORIZATION;
    IF v_cnt = 0 AND v_n1 > 0 THEN
      RAISE INFO 'OK 1: reader видит только сегмент 1 (строк: %)', v_n1;
    ELSE
      RAISE INFO 'FAIL 1: чужих строк %, своих %', v_cnt, v_n1;
    END IF;
  EXCEPTION WHEN OTHERS THEN
    RESET ROLE; RESET SESSION AUTHORIZATION;
    RAISE INFO 'FAIL 1: %', SQLERRM;
  END;

  -- 2. Подмена сегмента без допуска
  BEGIN
    SET SESSION AUTHORIZATION test_writer;
    SET ROLE app_writer;
    PERFORM app.set_session_ctx(2, 'test_writer');
    RESET ROLE; RESET SESSION AUTHORIZATION;
    RAISE INFO 'FAIL 2: допуск к чужому сегменту получен';
  EXCEPTION
    WHEN insufficient_privilege THEN
      RESET ROLE; RESET SESSION AUTHORIZATION;
      RAISE INFO 'OK 2: set_session_ctx для чужого сегмента отклонён (42501)';
    WHEN OTHERS THEN
      RESET ROLE; RESET SESSION AUTHORIZATION;
      RAISE INFO 'FAIL 2: %', SQLERRM;
  END;

  -- 3. Аудит изменений: UPDATE пишет в row_change_log
  BEGIN
    SELECT count(*) INTO v_n1 FROM audit.row_change_log;
    SET SESSION AUTHORIZATION test_writer;
    SET ROLE app_writer;
    PERFORM app.set_session_ctx(1, 'test_writer');
    UPDATE app.bookings SET price = price + 1 WHERE booking_id = v_bk;
    RESET ROLE; RESET SESSION AUTHORIZATION;
    SELECT count(*) INTO v_n2 FROM audit.row_change_log;
    IF v_n2 = v_n1 + 1 THEN
      RAISE INFO 'OK 3: изменение брони % записано в row_change_log', v_bk;
    ELSE
      RAISE INFO 'FAIL 3: записей было %, стало %', v_n1, v_n2;
    END IF;
  EXCEPTION WHEN OTHERS THEN
    RESET ROLE; RESET SESSION AUTHORIZATION;
    RAISE INFO 'FAIL 3: %', SQLERRM;
  END;

  -- 4. Журнал вызовов: create_booking пишет в function_calls
  BEGIN
    SELECT count(*) INTO v_n1 FROM audit.function_calls;
    SET SESSION AUTHORIZATION test_writer;
    SET ROLE app_writer;
    PERFORM app.set_session_ctx(1, 'test_writer');
    v_id := app.create_booking(v_flight, v_pass, '77Q', 5000);
    RESET ROLE; RESET SESSION AUTHORIZATION;
    SELECT count(*) INTO v_n2 FROM audit.function_calls;
    IF v_n2 = v_n1 + 1 THEN
      RAISE INFO 'OK 4: вызов create_booking записан в function_calls (id брони: %)', v_id;
    ELSE
      RAISE INFO 'FAIL 4: записей было %, стало %', v_n1, v_n2;
    END IF;
  EXCEPTION WHEN OTHERS THEN
    RESET ROLE; RESET SESSION AUTHORIZATION;
    RAISE INFO 'FAIL 4: %', SQLERRM;
  END;

  -- 5. JIT: запрос и удаление
  BEGIN
    SET SESSION AUTHORIZATION test_writer;
    SET ROLE app_writer;
    PERFORM app.set_session_ctx(1, 'test_writer');
    v_exp := app.request_temp_privilege('delete_booking', 5);
    PERFORM app.delete_booking_jit(v_bk);
    RESET ROLE; RESET SESSION AUTHORIZATION;
    RAISE INFO 'OK 5: JIT-запрос выдан до %, удаление брони % выполнено', v_exp, v_bk;
  EXCEPTION WHEN OTHERS THEN
    RESET ROLE; RESET SESSION AUTHORIZATION;
    RAISE INFO 'FAIL 5: %', SQLERRM;
  END;

  -- 6. Режим auditor: оба сегмента
  BEGIN
    SET SESSION AUTHORIZATION test_auditor;
    SET ROLE auditor;
    SELECT count(DISTINCT segment_id) INTO v_cnt FROM app.flights;
    RESET ROLE; RESET SESSION AUTHORIZATION;
    IF v_cnt = 2 THEN
      RAISE INFO 'OK 6: auditor видит оба сегмента';
    ELSE
      RAISE INFO 'FAIL 6: сегментов видно %', v_cnt;
    END IF;
  EXCEPTION WHEN OTHERS THEN
    RESET ROLE; RESET SESSION AUTHORIZATION;
    RAISE INFO 'FAIL 6: %', SQLERRM;
  END;

  -- 7. security_admin не пишет в журнал JIT напрямую
  BEGIN
    SET SESSION AUTHORIZATION test_security;
    SET ROLE security_admin;
    INSERT INTO audit.temp_access_log (caller_role, operation, granted, expires_at)
    VALUES ('fake', 'delete_booking', true, now() + interval '1 hour');
    RESET ROLE; RESET SESSION AUTHORIZATION;
    RAISE INFO 'FAIL 7: прямая запись в журнал выполнена';
  EXCEPTION
    WHEN insufficient_privilege THEN
      RESET ROLE; RESET SESSION AUTHORIZATION;
      RAISE INFO 'OK 7: прямая запись в audit.temp_access_log запрещена (42501)';
    WHEN OTHERS THEN
      RESET ROLE; RESET SESSION AUTHORIZATION;
      RAISE INFO 'FAIL 7: %', SQLERRM;
  END;

  -- 8. Архивирование: backup_audit_logs под security_admin
  BEGIN
    SET SESSION AUTHORIZATION test_security;
    SET ROLE security_admin;
    v_n1 := audit.backup_audit_logs(30);
    RESET ROLE; RESET SESSION AUTHORIZATION;
    RAISE INFO 'OK 8: backup_audit_logs(30) выполнена, перенесено строк: %', v_n1;
  EXCEPTION WHEN OTHERS THEN
    RESET ROLE; RESET SESSION AUTHORIZATION;
    RAISE INFO 'FAIL 8: %', SQLERRM;
  END;
END;
$test$;

ROLLBACK;
