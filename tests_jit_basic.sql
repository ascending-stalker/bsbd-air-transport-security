-- ============================================================
-- Тест JIT: запрос -> выполнение -> истечение -> ошибка (с откатом)
-- Запуск под postgres: psql -U postgres -d air_transport_security -f tests_jit_basic.sql
-- ============================================================
BEGIN;

DO $test$
DECLARE
  v_own1    integer;
  v_own2    integer;
  v_foreign integer;
  v_exp     timestamptz;
  v_cnt     integer;
BEGIN
  SELECT min(booking_id) INTO v_own1    FROM app.bookings WHERE segment_id = 1;
  SELECT max(booking_id) INTO v_own2    FROM app.bookings WHERE segment_id = 1;
  SELECT min(booking_id) INTO v_foreign FROM app.bookings WHERE segment_id = 2;

  -- 1. Прямой DELETE у app_writer запрещён
  BEGIN
    SET SESSION AUTHORIZATION test_writer;
    SET ROLE app_writer;
    PERFORM app.set_session_ctx(1, 'test_writer');
    DELETE FROM app.bookings WHERE booking_id = v_own1;
    RESET ROLE; RESET SESSION AUTHORIZATION;
    RAISE INFO 'FAIL 1: app_writer удалил бронь напрямую';
  EXCEPTION
    WHEN insufficient_privilege THEN
      RESET ROLE; RESET SESSION AUTHORIZATION;
      RAISE INFO 'OK 1: прямой DELETE запрещён (42501)';
    WHEN OTHERS THEN
      RESET ROLE; RESET SESSION AUTHORIZATION;
      RAISE INFO 'FAIL 1: %', SQLERRM;
  END;

  -- 2. Удаление через функцию без привилегии
  BEGIN
    SET SESSION AUTHORIZATION test_writer;
    SET ROLE app_writer;
    PERFORM app.set_session_ctx(1, 'test_writer');
    PERFORM app.delete_booking_jit(v_own1);
    RESET ROLE; RESET SESSION AUTHORIZATION;
    RAISE INFO 'FAIL 2: удаление без привилегии прошло';
  EXCEPTION
    WHEN insufficient_privilege THEN
      RESET ROLE; RESET SESSION AUTHORIZATION;
      RAISE INFO 'OK 2: без привилегии отказ (42501)';
    WHEN OTHERS THEN
      RESET ROLE; RESET SESSION AUTHORIZATION;
      RAISE INFO 'FAIL 2: %', SQLERRM;
  END;

  -- 3. Запрос неразрешённой операции
  BEGIN
    SET SESSION AUTHORIZATION test_writer;
    SET ROLE app_writer;
    PERFORM app.set_session_ctx(1, 'test_writer');
    v_exp := app.request_temp_privilege('truncate_table', 5);
    RESET ROLE; RESET SESSION AUTHORIZATION;
    IF v_exp IS NULL THEN
      RAISE INFO 'OK 3: неразрешённая операция отклонена';
    ELSE
      RAISE INFO 'FAIL 3: выдано до %', v_exp;
    END IF;
  END;

  -- 4. Превышение максимального срока
  BEGIN
    SET SESSION AUTHORIZATION test_writer;
    SET ROLE app_writer;
    PERFORM app.set_session_ctx(1, 'test_writer');
    v_exp := app.request_temp_privilege('delete_booking', 45);
    RESET ROLE; RESET SESSION AUTHORIZATION;
    IF v_exp IS NULL THEN
      RAISE INFO 'OK 4: срок 45 мин отклонён (максимум 30)';
    ELSE
      RAISE INFO 'FAIL 4: выдано до %', v_exp;
    END IF;
  END;

  -- 5. Корректный запрос на 5 минут
  BEGIN
    SET SESSION AUTHORIZATION test_writer;
    SET ROLE app_writer;
    PERFORM app.set_session_ctx(1, 'test_writer');
    v_exp := app.request_temp_privilege('delete_booking', 5);
    RESET ROLE; RESET SESSION AUTHORIZATION;
    IF v_exp IS NOT NULL THEN
      RAISE INFO 'OK 5: привилегия выдана до %', v_exp;
    ELSE
      RAISE INFO 'FAIL 5: запрос отклонён';
    END IF;
  END;

  -- 6. Удаление своей брони при активной привилегии
  BEGIN
    SET SESSION AUTHORIZATION test_writer;
    SET ROLE app_writer;
    PERFORM app.set_session_ctx(1, 'test_writer');
    PERFORM app.delete_booking_jit(v_own1);
    RESET ROLE; RESET SESSION AUTHORIZATION;
    SELECT count(*) INTO v_cnt FROM app.bookings WHERE booking_id = v_own1;
    IF v_cnt = 0 THEN
      RAISE INFO 'OK 6: бронь % удалена при активной привилегии', v_own1;
    ELSE
      RAISE INFO 'FAIL 6: бронь осталась';
    END IF;
  EXCEPTION
    WHEN OTHERS THEN
      RESET ROLE; RESET SESSION AUTHORIZATION;
      RAISE INFO 'FAIL 6: %', SQLERRM;
  END;

  -- 7. Бронь чужого сегмента при активной привилегии (RLS)
  BEGIN
    SET SESSION AUTHORIZATION test_writer;
    SET ROLE app_writer;
    PERFORM app.set_session_ctx(1, 'test_writer');
    PERFORM app.delete_booking_jit(v_foreign);
    RESET ROLE; RESET SESSION AUTHORIZATION;
    RAISE INFO 'FAIL 7: удалена бронь чужого сегмента';
  EXCEPTION
    WHEN insufficient_privilege THEN
      RESET ROLE; RESET SESSION AUTHORIZATION;
      RAISE INFO 'OK 7: чужой сегмент недоступен, RLS действует (42501)';
    WHEN OTHERS THEN
      RESET ROLE; RESET SESSION AUTHORIZATION;
      RAISE INFO 'FAIL 7: %', SQLERRM;
  END;

  -- 8. Истечение срока (имитация сдвигом expires_at) и повторное удаление
  UPDATE audit.temp_access_log
  SET expires_at = clock_timestamp() - interval '1 second'
  WHERE caller_role = 'test_writer'
    AND granted;

  BEGIN
    SET SESSION AUTHORIZATION test_writer;
    SET ROLE app_writer;
    PERFORM app.set_session_ctx(1, 'test_writer');
    PERFORM app.delete_booking_jit(v_own2);
    RESET ROLE; RESET SESSION AUTHORIZATION;
    RAISE INFO 'FAIL 8: удаление после истечения прошло';
  EXCEPTION
    WHEN insufficient_privilege THEN
      RESET ROLE; RESET SESSION AUTHORIZATION;
      SELECT count(*) INTO v_cnt FROM app.bookings WHERE booking_id = v_own2;
      RAISE INFO 'OK 8: после истечения отказ (42501), бронь % на месте: %', v_own2, v_cnt = 1;
    WHEN OTHERS THEN
      RESET ROLE; RESET SESSION AUTHORIZATION;
      RAISE INFO 'FAIL 8: %', SQLERRM;
  END;
END;
$test$;

ROLLBACK;
