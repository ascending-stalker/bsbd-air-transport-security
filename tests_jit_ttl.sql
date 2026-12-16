-- ============================================================
-- Тест JIT с реальным сроком действия (TTL = 1 мин, около 65 секунд)
-- Запуск: psql -U postgres -d air_transport_security -f tests_jit_ttl.sql
-- ============================================================
DO $ttl$
DECLARE
  v_flight integer;
  v_pass   integer;
  v1       integer;
  v2       integer;
  v_exp    timestamptz;
BEGIN
  SELECT min(f.flight_id) INTO v_flight
  FROM app.flights AS f
  WHERE f.segment_id = 1
    AND f.status IN ('scheduled', 'boarding');

  SELECT min(passenger_id) INTO v_pass
  FROM app.passengers
  WHERE segment_id = 1;

  -- Подготовка: две тестовые брони сегмента 1
  SET SESSION AUTHORIZATION test_writer;
  SET ROLE app_writer;
  PERFORM app.set_session_ctx(1, 'test_writer');
  v1 := app.create_booking(v_flight, v_pass, '41C', 5000);
  v2 := app.create_booking(v_flight, v_pass, '41D', 5000);
  RESET ROLE; RESET SESSION AUTHORIZATION;

  IF v1 IS NULL OR v2 IS NULL THEN
    RAISE EXCEPTION 'Тестовые брони не созданы';
  END IF;

  -- 1. Запрос привилегии на 1 минуту
  SET SESSION AUTHORIZATION test_writer;
  SET ROLE app_writer;
  PERFORM app.set_session_ctx(1, 'test_writer');
  v_exp := app.request_temp_privilege('delete_booking', 1);
  RESET ROLE; RESET SESSION AUTHORIZATION;
  RAISE INFO 'OK 1: запрос выполнен %, привилегия до %',
    to_char(clock_timestamp(), 'HH24:MI:SS'),
    to_char(v_exp, 'HH24:MI:SS');

  -- 2. Удаление при активной привилегии
  SET SESSION AUTHORIZATION test_writer;
  SET ROLE app_writer;
  PERFORM app.set_session_ctx(1, 'test_writer');
  PERFORM app.delete_booking_jit(v1);
  RESET ROLE; RESET SESSION AUTHORIZATION;
  RAISE INFO 'OK 2: бронь % удалена в %',
    v1, to_char(clock_timestamp(), 'HH24:MI:SS');

  -- 3. Ожидание истечения срока
  PERFORM pg_sleep(62);

  -- 4. Попытка удаления после истечения
  BEGIN
    SET SESSION AUTHORIZATION test_writer;
    SET ROLE app_writer;
    PERFORM app.set_session_ctx(1, 'test_writer');
    PERFORM app.delete_booking_jit(v2);
    RESET ROLE; RESET SESSION AUTHORIZATION;
    RAISE INFO 'FAIL 3: удаление после истечения выполнено';
  EXCEPTION
    WHEN insufficient_privilege THEN
      RESET ROLE; RESET SESSION AUTHORIZATION;
      RAISE INFO 'OK 3: в % отказ, привилегия истекла (42501)',
        to_char(clock_timestamp(), 'HH24:MI:SS');
    WHEN OTHERS THEN
      RESET ROLE; RESET SESSION AUTHORIZATION;
      RAISE INFO 'FAIL 3: %', SQLERRM;
  END;

  -- Очистка: удаление служебной брони владельцем
  DELETE FROM app.bookings WHERE booking_id = v2;
END;
$ttl$;
