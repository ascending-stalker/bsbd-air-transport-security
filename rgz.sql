-- ============================================================
-- БСБД. РГЗ. Модель безопасности БД воздушного транспорта
-- СУБД: PostgreSQL 18.6, расширение pgcrypto
-- Запуск (под суперпользователем, через psql):
--   psql -U postgres -v test_pwd='ВАШ_ПАРОЛЬ' -f rgz.sql
-- Скрипт создаёт роли, базу air_transport_security, схемы app/ref/audit/stg,
-- RLS, функции, журналы, JIT-доступ и тестовые данные.
-- ============================================================

\set ON_ERROR_STOP on

-- Пароль тестовых логинов: по умолчанию заглушка, задаётся ключом -v
\if :{?test_pwd}
\else
  \set test_pwd 'CHANGE_ME'
\endif

-- ============================================================
-- 1. Роли кластера (NOLOGIN NOINHERIT; логины test_* с NOINHERIT)
-- ============================================================

CREATE ROLE app_analyst;
CREATE ROLE app_owner;
CREATE ROLE app_reader;
CREATE ROLE app_writer;
CREATE ROLE auditor;
CREATE ROLE ddl_admin;
CREATE ROLE definer_owner;
CREATE ROLE dml_admin;
CREATE ROLE security_admin;
CREATE ROLE test_analyst;
CREATE ROLE test_auditor;
CREATE ROLE test_owner;
CREATE ROLE test_reader;
CREATE ROLE test_reader_s7;
CREATE ROLE test_security;
CREATE ROLE test_writer;
CREATE ROLE test_writer_s7;

ALTER ROLE app_analyst WITH NOSUPERUSER NOINHERIT NOCREATEROLE NOCREATEDB NOLOGIN NOREPLICATION NOBYPASSRLS;
ALTER ROLE app_owner WITH NOSUPERUSER NOINHERIT NOCREATEROLE NOCREATEDB NOLOGIN NOREPLICATION NOBYPASSRLS;
ALTER ROLE app_reader WITH NOSUPERUSER NOINHERIT NOCREATEROLE NOCREATEDB NOLOGIN NOREPLICATION NOBYPASSRLS;
ALTER ROLE app_writer WITH NOSUPERUSER NOINHERIT NOCREATEROLE NOCREATEDB NOLOGIN NOREPLICATION NOBYPASSRLS;
ALTER ROLE auditor WITH NOSUPERUSER NOINHERIT NOCREATEROLE NOCREATEDB NOLOGIN NOREPLICATION NOBYPASSRLS;
ALTER ROLE ddl_admin WITH NOSUPERUSER NOINHERIT NOCREATEROLE NOCREATEDB NOLOGIN NOREPLICATION NOBYPASSRLS;
ALTER ROLE definer_owner WITH NOSUPERUSER NOINHERIT NOCREATEROLE NOCREATEDB NOLOGIN NOREPLICATION NOBYPASSRLS;
ALTER ROLE dml_admin WITH NOSUPERUSER NOINHERIT NOCREATEROLE NOCREATEDB NOLOGIN NOREPLICATION NOBYPASSRLS;
ALTER ROLE security_admin WITH NOSUPERUSER NOINHERIT CREATEROLE NOCREATEDB NOLOGIN NOREPLICATION NOBYPASSRLS;
ALTER ROLE test_analyst WITH NOSUPERUSER NOINHERIT NOCREATEROLE NOCREATEDB LOGIN NOREPLICATION NOBYPASSRLS;
ALTER ROLE test_auditor WITH NOSUPERUSER NOINHERIT NOCREATEROLE NOCREATEDB LOGIN NOREPLICATION NOBYPASSRLS;
ALTER ROLE test_owner WITH NOSUPERUSER NOINHERIT NOCREATEROLE NOCREATEDB LOGIN NOREPLICATION NOBYPASSRLS;
ALTER ROLE test_reader WITH NOSUPERUSER NOINHERIT NOCREATEROLE NOCREATEDB LOGIN NOREPLICATION NOBYPASSRLS;
ALTER ROLE test_reader_s7 WITH NOSUPERUSER NOINHERIT NOCREATEROLE NOCREATEDB LOGIN NOREPLICATION NOBYPASSRLS;
ALTER ROLE test_security WITH NOSUPERUSER NOINHERIT NOCREATEROLE NOCREATEDB LOGIN NOREPLICATION NOBYPASSRLS;
ALTER ROLE test_writer WITH NOSUPERUSER NOINHERIT NOCREATEROLE NOCREATEDB LOGIN NOREPLICATION NOBYPASSRLS;
ALTER ROLE test_writer_s7 WITH NOSUPERUSER NOINHERIT NOCREATEROLE NOCREATEDB LOGIN NOREPLICATION NOBYPASSRLS;

COMMENT ON ROLE app_owner IS 'Полные права на объекты схемы app (владелец)';
COMMENT ON ROLE app_reader IS 'Только чтение бизнес-данных (app, ref)';
COMMENT ON ROLE app_writer IS 'Чтение и запись бизнес-данных (app)';
COMMENT ON ROLE auditor IS 'Только чтение схемы audit';
COMMENT ON ROLE ddl_admin IS 'Роль разделения обязанностей: управление структурой (DDL)';
COMMENT ON ROLE definer_owner IS 'Владелец SECURITY DEFINER-функций аудита и контекста сеанса; без LOGIN и BYPASSRLS';
COMMENT ON ROLE dml_admin IS 'Роль разделения обязанностей: массовые операции DML';
COMMENT ON ROLE security_admin IS 'Роль разделения обязанностей: управление ролями и политиками безопасности';
COMMENT ON ROLE test_auditor IS 'Тестовый пользователь для проверки прав auditor';
COMMENT ON ROLE test_owner IS 'Тестовый пользователь для проверки прав app_owner';
COMMENT ON ROLE test_reader IS 'Тестовый пользователь для проверки прав app_reader';
COMMENT ON ROLE test_security IS 'Тестовый пользователь для проверки прав security_admin';
COMMENT ON ROLE test_writer IS 'Тестовый пользователь для проверки прав app_writer';

-- Пароли тестовых логинов
ALTER ROLE test_analyst PASSWORD :'test_pwd';
ALTER ROLE test_auditor PASSWORD :'test_pwd';
ALTER ROLE test_owner PASSWORD :'test_pwd';
ALTER ROLE test_reader PASSWORD :'test_pwd';
ALTER ROLE test_reader_s7 PASSWORD :'test_pwd';
ALTER ROLE test_security PASSWORD :'test_pwd';
ALTER ROLE test_writer PASSWORD :'test_pwd';
ALTER ROLE test_writer_s7 PASSWORD :'test_pwd';

-- Членство: права выдаются ролями, переключение через SET ROLE
GRANT app_analyst TO test_analyst WITH INHERIT FALSE;
GRANT app_owner TO test_owner WITH INHERIT FALSE;
GRANT app_reader TO test_reader WITH INHERIT FALSE;
GRANT app_reader TO test_reader_s7 WITH INHERIT FALSE;
GRANT app_writer TO test_writer WITH INHERIT FALSE;
GRANT app_writer TO test_writer_s7 WITH INHERIT FALSE;
GRANT auditor TO test_auditor WITH INHERIT FALSE;
GRANT security_admin TO test_security WITH INHERIT FALSE;

-- ============================================================
-- 2. База данных и запрет PUBLIC
-- ============================================================

CREATE DATABASE air_transport_security ENCODING 'UTF8';

\connect air_transport_security

REVOKE ALL ON DATABASE air_transport_security FROM PUBLIC;

GRANT CONNECT ON DATABASE air_transport_security TO
  app_analyst,
  app_owner,
  app_reader,
  app_writer,
  auditor,
  definer_owner,
  dml_admin,
  security_admin,
  test_analyst,
  test_auditor,
  test_owner,
  test_reader,
  test_reader_s7,
  test_security,
  test_writer,
  test_writer_s7;

-- ============================================================
-- 3. Схемы, таблицы, функции, триггеры, политики RLS, права
-- ============================================================

-- Структура выгружена из рабочей БД (pg_dump --schema-only)

--
-- PostgreSQL database dump
--



SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: app; Type: SCHEMA; Schema: -; Owner: postgres
--

CREATE SCHEMA app;


ALTER SCHEMA app OWNER TO postgres;

--
-- Name: audit; Type: SCHEMA; Schema: -; Owner: postgres
--

CREATE SCHEMA audit;


ALTER SCHEMA audit OWNER TO postgres;

--
-- Name: pgtemp; Type: SCHEMA; Schema: -; Owner: postgres
--

CREATE SCHEMA pgtemp;


ALTER SCHEMA pgtemp OWNER TO postgres;

--
-- Name: ref; Type: SCHEMA; Schema: -; Owner: postgres
--

CREATE SCHEMA ref;


ALTER SCHEMA ref OWNER TO postgres;

--
-- Name: stg; Type: SCHEMA; Schema: -; Owner: postgres
--

CREATE SCHEMA stg;


ALTER SCHEMA stg OWNER TO postgres;

--
-- Name: pgcrypto; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;


--
-- Name: EXTENSION pgcrypto; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION pgcrypto IS 'cryptographic functions';


--
-- Name: can_access_segment(integer); Type: FUNCTION; Schema: app; Owner: definer_owner
--

CREATE FUNCTION app.can_access_segment(p_segment_id integer) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'app', 'public'
    AS $$
    SELECT p_segment_id IS NOT NULL
       AND p_segment_id::TEXT = NULLIF(current_setting('app.segment_id', true), '')
       AND EXISTS (
           SELECT 1
           FROM ref.segment_access AS a
           WHERE a.login_role = session_user
             AND a.segment_id = p_segment_id
             AND a.actor_id = NULLIF(current_setting('app.actor_id', true), '')
       );
$$;


ALTER FUNCTION app.can_access_segment(p_segment_id integer) OWNER TO definer_owner;

--
-- Name: FUNCTION can_access_segment(p_segment_id integer); Type: COMMENT; Schema: app; Owner: definer_owner
--

COMMENT ON FUNCTION app.can_access_segment(p_segment_id integer) IS 'Проверка доступа к сегменту строки по GUC и ref.segment_access (для политик RLS)';


--
-- Name: create_booking(integer, integer, text, numeric); Type: FUNCTION; Schema: app; Owner: app_owner
--

CREATE FUNCTION app.create_booking(p_flight_id integer, p_passenger_id integer, p_seat text, p_price numeric) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'app', 'public'
    AS $_$
DECLARE
    v_params  JSONB;
    v_status  TEXT;
    v_id      INTEGER;
BEGIN
    v_params := jsonb_build_object('flight_id', p_flight_id, 'passenger_id', p_passenger_id,
                                   'seat', p_seat, 'price', p_price);

    IF p_flight_id IS NULL OR p_passenger_id IS NULL OR p_seat IS NULL OR p_price IS NULL THEN
        RAISE EXCEPTION 'Все параметры обязательны';
    END IF;
    IF p_price < 0 THEN
        RAISE EXCEPTION 'Цена не может быть отрицательной: %', p_price;
    END IF;
    IF p_seat !~ '^[0-9]{1,2}[A-K]$' THEN
        RAISE EXCEPTION 'Неверный формат места: % (ожидается, например, 12A)', p_seat;
    END IF;

    SELECT status INTO v_status FROM app.flights WHERE flight_id = p_flight_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Рейс % не найден', p_flight_id;
    END IF;
    IF v_status NOT IN ('scheduled', 'boarding') THEN
        RAISE EXCEPTION 'Бронирование невозможно: статус рейса %', v_status;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM app.passengers WHERE passenger_id = p_passenger_id) THEN
        RAISE EXCEPTION 'Пассажир % не найден', p_passenger_id;
    END IF;
    IF EXISTS (SELECT 1 FROM app.bookings WHERE flight_id = p_flight_id AND seat_number = p_seat) THEN
        RAISE EXCEPTION 'Место % на рейсе % уже занято', p_seat, p_flight_id;
    END IF;

    INSERT INTO app.bookings (flight_id, passenger_id, seat_number, booking_status, price)
    VALUES (p_flight_id, p_passenger_id, p_seat, 'confirmed', p_price)
    RETURNING booking_id INTO v_id;

    PERFORM audit.log_function_call('app.create_booking', v_params, TRUE);
    RETURN v_id;
EXCEPTION WHEN OTHERS THEN
    PERFORM audit.log_function_call('app.create_booking', v_params, FALSE, SQLERRM);
    RAISE NOTICE 'create_booking: %', SQLERRM;
    RETURN NULL;
END;
$_$;


ALTER FUNCTION app.create_booking(p_flight_id integer, p_passenger_id integer, p_seat text, p_price numeric) OWNER TO app_owner;

--
-- Name: FUNCTION create_booking(p_flight_id integer, p_passenger_id integer, p_seat text, p_price numeric); Type: COMMENT; Schema: app; Owner: app_owner
--

COMMENT ON FUNCTION app.create_booking(p_flight_id integer, p_passenger_id integer, p_seat text, p_price numeric) IS 'Создание бронирования с проверкой рейса, пассажира, места и цены (SECURITY DEFINER)';


--
-- Name: delete_booking(integer); Type: FUNCTION; Schema: app; Owner: app_owner
--

CREATE FUNCTION app.delete_booking(p_booking_id integer) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO 'app', 'public'
    AS $$
BEGIN
    DELETE FROM app.bookings WHERE booking_id = p_booking_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Бронь % недоступна: строка отсутствует или не принадлежит сегменту (RLS)', p_booking_id
            USING ERRCODE = '42501';
    END IF;
END
$$;


ALTER FUNCTION app.delete_booking(p_booking_id integer) OWNER TO app_owner;

--
-- Name: FUNCTION delete_booking(p_booking_id integer); Type: COMMENT; Schema: app; Owner: app_owner
--

COMMENT ON FUNCTION app.delete_booking(p_booking_id integer) IS 'Удаление брони с явной ошибкой 42501, если строка недоступна политикой RLS (ЛР4)';


--
-- Name: delete_booking_jit(integer); Type: FUNCTION; Schema: app; Owner: app_owner
--

CREATE FUNCTION app.delete_booking_jit(p_booking_id integer) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'app', 'public'
    AS $$
BEGIN
  -- Проверка активной привилегии при каждом вызове
  IF NOT app.has_active_temp_privilege('delete_booking') THEN
    RAISE EXCEPTION 'Нет активной временной привилегии delete_booking'
      USING ERRCODE = '42501';
  END IF;

  DELETE FROM app.bookings
  WHERE booking_id = p_booking_id;

  -- Строка чужого сегмента скрыта политикой lr3_delete
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Бронь % не найдена или недоступна по RLS', p_booking_id
      USING ERRCODE = '42501';
  END IF;
END;
$$;


ALTER FUNCTION app.delete_booking_jit(p_booking_id integer) OWNER TO app_owner;

--
-- Name: FUNCTION delete_booking_jit(p_booking_id integer); Type: COMMENT; Schema: app; Owner: app_owner
--

COMMENT ON FUNCTION app.delete_booking_jit(p_booking_id integer) IS 'JIT: удаление брони при активной привилегии delete_booking; RLS по сегменту применяется';


--
-- Name: fn_set_segment_from_parent(); Type: FUNCTION; Schema: app; Owner: app_owner
--

CREATE FUNCTION app.fn_set_segment_from_parent() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'app', 'public'
    AS $$
BEGIN
    IF NEW.segment_id IS NULL THEN
        IF TG_TABLE_NAME = 'bookings' THEN
            SELECT f.segment_id INTO NEW.segment_id
            FROM app.flights AS f
            WHERE f.flight_id = NEW.flight_id;
        ELSIF TG_TABLE_NAME = 'aircraft_maintenance' THEN
            SELECT a.segment_id INTO NEW.segment_id
            FROM app.aircraft AS a
            WHERE a.aircraft_id = NEW.aircraft_id;
        END IF;
    END IF;
    RETURN NEW;
END;
$$;


ALTER FUNCTION app.fn_set_segment_from_parent() OWNER TO app_owner;

--
-- Name: FUNCTION fn_set_segment_from_parent(); Type: COMMENT; Schema: app; Owner: app_owner
--

COMMENT ON FUNCTION app.fn_set_segment_from_parent() IS 'Подстановка segment_id из родительской строки при вставке';


--
-- Name: has_active_temp_privilege(text); Type: FUNCTION; Schema: app; Owner: definer_owner
--

CREATE FUNCTION app.has_active_temp_privilege(p_operation text) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'app', 'public'
    AS $$
BEGIN
  RETURN EXISTS (
    SELECT 1
    FROM audit.temp_access_log AS l
    WHERE l.caller_role = session_user::text
      AND l.operation   = p_operation
      AND l.granted
      AND l.expires_at  > clock_timestamp()
      AND l.segment_id IS NOT DISTINCT FROM
          NULLIF(current_setting('app.segment_id', true), '')::integer
  );
END;
$$;


ALTER FUNCTION app.has_active_temp_privilege(p_operation text) OWNER TO definer_owner;

--
-- Name: FUNCTION has_active_temp_privilege(p_operation text); Type: COMMENT; Schema: app; Owner: definer_owner
--

COMMENT ON FUNCTION app.has_active_temp_privilege(p_operation text) IS 'JIT: проверка активной временной привилегии вызывающего';


--
-- Name: register_maintenance(integer, text, date, date, text, text); Type: FUNCTION; Schema: app; Owner: app_owner
--

CREATE FUNCTION app.register_maintenance(p_aircraft_id integer, p_type text, p_date date, p_next_due date, p_performer text, p_description text DEFAULT NULL::text) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'app', 'public'
    AS $$
DECLARE
    v_params JSONB;
    v_state  TEXT;
    v_id     INTEGER;
BEGIN
    v_params := jsonb_build_object('aircraft_id', p_aircraft_id, 'type', p_type, 'date', p_date,
                                   'next_due', p_next_due, 'performer', p_performer,
                                   'description', p_description);

    IF p_aircraft_id IS NULL OR p_type IS NULL OR p_date IS NULL
       OR p_performer IS NULL OR btrim(p_performer) = '' THEN
        RAISE EXCEPTION 'Обязательны: борт, тип ТО, дата и исполнитель';
    END IF;
    IF p_type NOT IN ('scheduled','unscheduled','inspection','repair') THEN
        RAISE EXCEPTION 'Недопустимый тип ТО: %', p_type;
    END IF;
    IF p_date > CURRENT_DATE THEN
        RAISE EXCEPTION 'Дата ТО % находится в будущем', p_date;
    END IF;
    IF p_next_due IS NOT NULL AND p_next_due <= p_date THEN
        RAISE EXCEPTION 'Дата следующего ТО (%) должна быть позже даты ТО (%)', p_next_due, p_date;
    END IF;

    SELECT status INTO v_state FROM app.aircraft WHERE aircraft_id = p_aircraft_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Борт % не найден', p_aircraft_id;
    END IF;
    IF v_state = 'decommissioned' THEN
        RAISE EXCEPTION 'Борт % списан, регистрация ТО запрещена', p_aircraft_id;
    END IF;

    INSERT INTO app.aircraft_maintenance
        (aircraft_id, maintenance_date, maintenance_type, description, next_due_date, performed_by)
    VALUES (p_aircraft_id, p_date, p_type, p_description, p_next_due, btrim(p_performer))
    RETURNING maintenance_id INTO v_id;

    IF p_type = 'repair' THEN
        UPDATE app.aircraft SET status = 'maintenance' WHERE aircraft_id = p_aircraft_id;
    END IF;

    PERFORM audit.log_function_call('app.register_maintenance', v_params, TRUE);
    RETURN v_id;
EXCEPTION WHEN OTHERS THEN
    PERFORM audit.log_function_call('app.register_maintenance', v_params, FALSE, SQLERRM);
    RAISE NOTICE 'register_maintenance: %', SQLERRM;
    RETURN NULL;
END;
$$;


ALTER FUNCTION app.register_maintenance(p_aircraft_id integer, p_type text, p_date date, p_next_due date, p_performer text, p_description text) OWNER TO app_owner;

--
-- Name: FUNCTION register_maintenance(p_aircraft_id integer, p_type text, p_date date, p_next_due date, p_performer text, p_description text); Type: COMMENT; Schema: app; Owner: app_owner
--

COMMENT ON FUNCTION app.register_maintenance(p_aircraft_id integer, p_type text, p_date date, p_next_due date, p_performer text, p_description text) IS 'Регистрация ТО воздушного судна; ремонт переводит борт в статус maintenance (SECURITY DEFINER)';


--
-- Name: request_temp_privilege(text, integer); Type: FUNCTION; Schema: app; Owner: definer_owner
--

CREATE FUNCTION app.request_temp_privilege(operation_name text, duration_min integer) RETURNS timestamp with time zone
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'app', 'public'
    AS $$
DECLARE
  v_op      text        := operation_name;
  v_dur     integer     := duration_min;
  v_caller  text        := session_user::text;
  v_eff     text        := NULLIF(current_setting('role', true), 'none');
  v_seg     integer     := NULLIF(current_setting('app.segment_id', true), '')::integer;
  v_actor   text        := NULLIF(current_setting('app.actor_id', true), '');
  v_max     integer;
  v_expires timestamptz;
  v_reason  text;
BEGIN
  -- Проверки: контекст, допуск к сегменту, параметры, политика
  IF v_seg IS NULL OR v_actor IS NULL THEN
    v_reason := 'не задан контекст сеанса';
  ELSIF NOT app.can_access_segment(v_seg) THEN
    v_reason := 'нет допуска к сегменту';
  ELSIF v_op IS NULL OR v_dur IS NULL OR v_dur <= 0 THEN
    v_reason := 'некорректные параметры';
  ELSE
    SELECT max(p.max_minutes)
    INTO v_max
    FROM ref.temp_operation_policy AS p
    WHERE p.operation_name = v_op
      AND pg_has_role(v_caller::name, p.role_name::name, 'MEMBER');

    IF v_max IS NULL THEN
      v_reason := 'операция не разрешена роли';
    ELSIF v_dur > v_max THEN
      v_reason := format('превышен максимум: %s мин', v_max);
    END IF;
  END IF;

  -- Отказ: запись в журнал без исключения (иначе откатится и запись)
  IF v_reason IS NOT NULL THEN
    INSERT INTO audit.temp_access_log (
      caller_role, effective_role, operation, duration_min,
      segment_id, actor_id, granted, reason
    )
    VALUES (
      v_caller, v_eff, coalesce(v_op, '?'), v_dur,
      v_seg, v_actor, false, v_reason
    );
    RAISE NOTICE 'Отказ: %', v_reason;
    RETURN NULL;
  END IF;

  -- Выдача: срок считается по реальному времени
  v_expires := clock_timestamp() + make_interval(mins => v_dur);

  INSERT INTO audit.temp_access_log (
    caller_role, effective_role, operation, duration_min,
    expires_at, segment_id, actor_id, granted, reason
  )
  VALUES (
    v_caller, v_eff, v_op, v_dur,
    v_expires, v_seg, v_actor, true, 'выдано'
  );

  -- Справочная метка срока (источник истины — журнал)
  PERFORM set_config('app.temp_privilege_until', v_expires::text, false);

  RETURN v_expires;
END;
$$;


ALTER FUNCTION app.request_temp_privilege(operation_name text, duration_min integer) OWNER TO definer_owner;

--
-- Name: FUNCTION request_temp_privilege(operation_name text, duration_min integer); Type: COMMENT; Schema: app; Owner: definer_owner
--

COMMENT ON FUNCTION app.request_temp_privilege(operation_name text, duration_min integer) IS 'JIT: выдача временной привилегии на операцию, запись в audit.temp_access_log';


--
-- Name: set_flight_status(integer, text); Type: FUNCTION; Schema: app; Owner: app_owner
--

CREATE FUNCTION app.set_flight_status(p_flight_id integer, p_new_status text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'app', 'public'
    AS $$
DECLARE
    v_params   JSONB;
    v_old      TEXT;
    v_number   TEXT;
    v_aircraft INTEGER;
    v_ac_state TEXT;
    v_msg      TEXT;
BEGIN
    v_params := jsonb_build_object('flight_id', p_flight_id, 'new_status', p_new_status);

    IF p_flight_id IS NULL OR p_new_status IS NULL THEN
        RAISE EXCEPTION 'Параметры flight_id и new_status обязательны';
    END IF;
    IF p_new_status NOT IN ('scheduled','boarding','departed','arrived','cancelled') THEN
        RAISE EXCEPTION 'Недопустимый статус рейса: %', p_new_status;
    END IF;

    SELECT status, flight_number, aircraft_id INTO v_old, v_number, v_aircraft
    FROM app.flights WHERE flight_id = p_flight_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Рейс % не найден', p_flight_id;
    END IF;

    IF v_old = p_new_status THEN
        RAISE EXCEPTION 'Рейс % уже имеет статус %', v_number, v_old;
    END IF;
    IF v_old IN ('arrived','cancelled') THEN
        RAISE EXCEPTION 'Статус % конечный, изменение рейса % запрещено', v_old, v_number;
    END IF;
    IF NOT ((v_old = 'scheduled' AND p_new_status IN ('boarding','cancelled'))
         OR (v_old = 'boarding'  AND p_new_status IN ('departed','cancelled'))
         OR (v_old = 'departed'  AND p_new_status = 'arrived')) THEN
        RAISE EXCEPTION 'Переход % -> % недопустим', v_old, p_new_status;
    END IF;

    IF p_new_status = 'boarding' THEN
        SELECT status INTO v_ac_state FROM app.aircraft WHERE aircraft_id = v_aircraft;
        IF v_ac_state <> 'active' THEN
            RAISE EXCEPTION 'Посадка невозможна: статус борта %', v_ac_state;
        END IF;
    END IF;

    UPDATE app.flights SET status = p_new_status WHERE flight_id = p_flight_id;

    v_msg := format('Рейс %s: %s -> %s', v_number, v_old, p_new_status);
    PERFORM audit.log_function_call('app.set_flight_status', v_params, TRUE);
    RETURN v_msg;
EXCEPTION WHEN OTHERS THEN
    PERFORM audit.log_function_call('app.set_flight_status', v_params, FALSE, SQLERRM);
    RAISE NOTICE 'set_flight_status: %', SQLERRM;
    RETURN NULL;
END;
$$;


ALTER FUNCTION app.set_flight_status(p_flight_id integer, p_new_status text) OWNER TO app_owner;

--
-- Name: FUNCTION set_flight_status(p_flight_id integer, p_new_status text); Type: COMMENT; Schema: app; Owner: app_owner
--

COMMENT ON FUNCTION app.set_flight_status(p_flight_id integer, p_new_status text) IS 'Смена статуса рейса по допустимым переходам (SECURITY DEFINER)';


--
-- Name: set_session_ctx(integer, text); Type: FUNCTION; Schema: app; Owner: definer_owner
--

CREATE FUNCTION app.set_session_ctx(p_segment_id integer, p_actor_id text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'app', 'public'
    AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM ref.segment_access AS a
        WHERE a.login_role = session_user
          AND a.segment_id = p_segment_id
          AND a.actor_id = p_actor_id
    ) THEN
        RAISE EXCEPTION 'Нет доступа к сегменту % для учётной записи %', p_segment_id, session_user
            USING ERRCODE = '42501';
    END IF;

    PERFORM set_config('app.segment_id', p_segment_id::TEXT, true);
    PERFORM set_config('app.actor_id', p_actor_id, true);
END;
$$;


ALTER FUNCTION app.set_session_ctx(p_segment_id integer, p_actor_id text) OWNER TO definer_owner;

--
-- Name: FUNCTION set_session_ctx(p_segment_id integer, p_actor_id text); Type: COMMENT; Schema: app; Owner: definer_owner
--

COMMENT ON FUNCTION app.set_session_ctx(p_segment_id integer, p_actor_id text) IS 'Проверенная установка контекста сегмента на время транзакции';


--
-- Name: backup_audit_logs(integer); Type: FUNCTION; Schema: audit; Owner: definer_owner
--

CREATE FUNCTION audit.backup_audit_logs(days_interval integer) RETURNS bigint
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'app', 'public'
    AS $$
DECLARE
    v_cnt bigint;
BEGIN
    IF days_interval IS NULL OR days_interval < 0 THEN
        RAISE EXCEPTION 'days_interval должен быть неотрицательным числом' USING ERRCODE = '22023';
    END IF;

    WITH moved AS (
        DELETE FROM audit.row_change_log
        WHERE changed_at < now() - make_interval(days => days_interval)
        RETURNING audit_id, changed_at, db_username, effective_role, client_ip, application_name,
                  segment_id, schema_name, table_name, operation, row_pk, old_data, new_data
    )
    INSERT INTO audit.row_change_log_archive
        (audit_id, changed_at, db_username, effective_role, client_ip, application_name,
         segment_id, schema_name, table_name, operation, row_pk, old_data, new_data)
    SELECT audit_id, changed_at, db_username, effective_role, client_ip, application_name,
           segment_id, schema_name, table_name, operation, row_pk, old_data, new_data
    FROM moved;

    GET DIAGNOSTICS v_cnt = ROW_COUNT;
    RETURN v_cnt;
END
$$;


ALTER FUNCTION audit.backup_audit_logs(days_interval integer) OWNER TO definer_owner;

--
-- Name: FUNCTION backup_audit_logs(days_interval integer); Type: COMMENT; Schema: audit; Owner: definer_owner
--

COMMENT ON FUNCTION audit.backup_audit_logs(days_interval integer) IS 'Перенос записей старше N дней из row_change_log в архив одним атомарным оператором (ЛР4)';


--
-- Name: fn_log_changes(); Type: FUNCTION; Schema: audit; Owner: definer_owner
--

CREATE FUNCTION audit.fn_log_changes() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'app', 'public'
    AS $$
DECLARE
  v_cols text[];
  v_old  jsonb;
  v_new  jsonb;
BEGIN
  v_cols := CASE TG_TABLE_NAME
    WHEN 'passengers' THEN ARRAY[
      'last_name', 'first_name', 'middle_name',
      'passport_encrypted', 'date_of_birth', 'phone', 'email']
    WHEN 'crew_members' THEN ARRAY[
      'last_name', 'first_name', 'middle_name',
      'passport_encrypted', 'medical_cert_expiry']
    WHEN 'bookings' THEN ARRAY['price']
    ELSE ARRAY[]::text[]
  END;

  IF TG_OP IN ('UPDATE', 'DELETE') THEN
    v_old := audit.mask_jsonb(to_jsonb(OLD), v_cols);
  END IF;

  IF TG_OP IN ('INSERT', 'UPDATE') THEN
    v_new := audit.mask_jsonb(to_jsonb(NEW), v_cols);
  END IF;

  INSERT INTO audit.data_changes (table_name, operation, changed_by, old_data, new_data)
  VALUES (TG_TABLE_NAME, TG_OP, session_user, v_old, v_new);

  RETURN NULL;
END;
$$;


ALTER FUNCTION audit.fn_log_changes() OWNER TO definer_owner;

--
-- Name: FUNCTION fn_log_changes(); Type: COMMENT; Schema: audit; Owner: definer_owner
--

COMMENT ON FUNCTION audit.fn_log_changes() IS 'Триггерная функция аудита изменений (SECURITY DEFINER)';


--
-- Name: fn_on_login(); Type: FUNCTION; Schema: audit; Owner: definer_owner
--

CREATE FUNCTION audit.fn_on_login() RETURNS event_trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'app', 'public'
    AS $$
BEGIN
    INSERT INTO audit.login_log (username, client_ip)
    VALUES (session_user, inet_client_addr());
EXCEPTION WHEN OTHERS THEN
    RAISE WARNING 'login_log: %', SQLERRM;
END;
$$;


ALTER FUNCTION audit.fn_on_login() OWNER TO definer_owner;

--
-- Name: FUNCTION fn_on_login(); Type: COMMENT; Schema: audit; Owner: definer_owner
--

COMMENT ON FUNCTION audit.fn_on_login() IS 'Запись факта подключения в audit.login_log';


--
-- Name: log_function_call(text, jsonb, boolean, text); Type: FUNCTION; Schema: audit; Owner: definer_owner
--

CREATE FUNCTION audit.log_function_call(p_function_name text, p_input_params jsonb, p_success boolean, p_error text DEFAULT NULL::text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'app', 'public'
    AS $$
BEGIN
    INSERT INTO audit.function_calls (function_name, caller_role, input_params, success, error_message)
    VALUES (p_function_name, session_user, p_input_params, p_success, p_error);
END;
$$;


ALTER FUNCTION audit.log_function_call(p_function_name text, p_input_params jsonb, p_success boolean, p_error text) OWNER TO definer_owner;

--
-- Name: FUNCTION log_function_call(p_function_name text, p_input_params jsonb, p_success boolean, p_error text); Type: COMMENT; Schema: audit; Owner: definer_owner
--

COMMENT ON FUNCTION audit.log_function_call(p_function_name text, p_input_params jsonb, p_success boolean, p_error text) IS 'Запись вызова SECURITY DEFINER-функции в audit.function_calls';


--
-- Name: log_row_change_masked(); Type: FUNCTION; Schema: audit; Owner: definer_owner
--

CREATE FUNCTION audit.log_row_change_masked() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'app', 'public'
    AS $$
DECLARE
    v_pk_col text   := TG_ARGV[0];
    v_masked text[] := string_to_array(TG_ARGV[1], ',');
    v_old    jsonb;
    v_new    jsonb;
    v_src    jsonb;
    k        text;
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN v_old := to_jsonb(OLD); END IF;
    IF TG_OP = 'UPDATE' THEN v_new := to_jsonb(NEW); END IF;
    v_src := COALESCE(v_old, v_new);

    FOREACH k IN ARRAY v_masked LOOP
        IF v_old IS NOT NULL AND v_old ->> k IS NOT NULL THEN
            v_old := jsonb_set(v_old, ARRAY[k], to_jsonb('sha256:' ||
                     left(encode(hmac(v_old ->> k, 'lr4_audit_key', 'sha256'), 'hex'), 16)));
        END IF;
        IF v_new IS NOT NULL AND v_new ->> k IS NOT NULL THEN
            v_new := jsonb_set(v_new, ARRAY[k], to_jsonb('sha256:' ||
                     left(encode(hmac(v_new ->> k, 'lr4_audit_key', 'sha256'), 'hex'), 16)));
        END IF;
    END LOOP;

    INSERT INTO audit.row_change_log
        (changed_at, db_username, effective_role, client_ip, application_name,
         segment_id, schema_name, table_name, operation, row_pk, old_data, new_data)
    VALUES
        (now(), session_user,
         COALESCE(NULLIF(current_setting('role'), 'none'), session_user),
         inet_client_addr(), current_setting('application_name', true),
         NULLIF(v_src ->> 'segment_id', '')::integer,
         TG_TABLE_SCHEMA, TG_TABLE_NAME, TG_OP,
         jsonb_build_object(v_pk_col, v_src ->> v_pk_col), v_old, v_new);
    RETURN NULL;
END
$$;


ALTER FUNCTION audit.log_row_change_masked() OWNER TO definer_owner;

--
-- Name: FUNCTION log_row_change_masked(); Type: COMMENT; Schema: audit; Owner: definer_owner
--

COMMENT ON FUNCTION audit.log_row_change_masked() IS 'Триггерная функция журнала изменений с HMAC-маскированием чувствительных полей (ЛР4)';


--
-- Name: mask_jsonb(jsonb, text[]); Type: FUNCTION; Schema: audit; Owner: definer_owner
--

CREATE FUNCTION audit.mask_jsonb(p_data jsonb, p_cols text[]) RETURNS jsonb
    LANGUAGE plpgsql IMMUTABLE
    SET search_path TO 'public'
    AS $$
DECLARE
  v_res jsonb := p_data;
  k     text;
BEGIN
  IF p_data IS NULL THEN
    RETURN NULL;
  END IF;

  FOREACH k IN ARRAY p_cols LOOP
    IF v_res ->> k IS NOT NULL THEN
      v_res := jsonb_set(
        v_res,
        ARRAY[k],
        to_jsonb('sha256:' ||
          left(encode(hmac(v_res ->> k, 'lr4_audit_key', 'sha256'), 'hex'), 16))
      );
    END IF;
  END LOOP;

  RETURN v_res;
END;
$$;


ALTER FUNCTION audit.mask_jsonb(p_data jsonb, p_cols text[]) OWNER TO definer_owner;

--
-- Name: FUNCTION mask_jsonb(p_data jsonb, p_cols text[]); Type: COMMENT; Schema: audit; Owner: definer_owner
--

COMMENT ON FUNCTION audit.mask_jsonb(p_data jsonb, p_cols text[]) IS 'Маскирование полей jsonb усечённым HMAC-SHA256 (единый формат аудита)';


--
-- Name: leak(text); Type: FUNCTION; Schema: pgtemp; Owner: postgres
--

CREATE FUNCTION pgtemp.leak(t text) RETURNS boolean
    LANGUAGE plpgsql COST 0.0001
    AS $$
BEGIN
    RAISE NOTICE 'LEAK: %', t;
    RETURN true;
END
$$;


ALTER FUNCTION pgtemp.leak(t text) OWNER TO postgres;

--
-- Name: fn_bench_check(); Type: FUNCTION; Schema: stg; Owner: postgres
--

CREATE FUNCTION stg.fn_bench_check() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF NEW.arrival_time <= NEW.departure_time THEN
    RAISE EXCEPTION 'arrival_time должно быть больше departure_time'
      USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END;
$$;


ALTER FUNCTION stg.fn_bench_check() OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: aircraft; Type: TABLE; Schema: app; Owner: postgres
--

CREATE TABLE app.aircraft (
    aircraft_id integer NOT NULL,
    tail_number character varying(10) NOT NULL,
    model_id integer NOT NULL,
    manufacture_year smallint NOT NULL,
    status character varying(20) DEFAULT 'active'::character varying NOT NULL,
    segment_id integer NOT NULL,
    CONSTRAINT aircraft_manufacture_year_check CHECK (((manufacture_year >= 1950) AND (manufacture_year <= 2026))),
    CONSTRAINT aircraft_status_check CHECK (((status)::text = ANY ((ARRAY['active'::character varying, 'maintenance'::character varying, 'decommissioned'::character varying])::text[])))
);

ALTER TABLE ONLY app.aircraft FORCE ROW LEVEL SECURITY;


ALTER TABLE app.aircraft OWNER TO postgres;

--
-- Name: TABLE aircraft; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON TABLE app.aircraft IS 'Конкретные воздушные суда авиакомпании';


--
-- Name: COLUMN aircraft.tail_number; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON COLUMN app.aircraft.tail_number IS 'Бортовой номер ВС (регистрационный знак)';


--
-- Name: COLUMN aircraft.status; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON COLUMN app.aircraft.status IS 'Текущий эксплуатационный статус ВС';


--
-- Name: COLUMN aircraft.segment_id; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON COLUMN app.aircraft.segment_id IS 'Авиакомпания-владелец (сегмент RLS)';


--
-- Name: aircraft_aircraft_id_seq; Type: SEQUENCE; Schema: app; Owner: postgres
--

CREATE SEQUENCE app.aircraft_aircraft_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE app.aircraft_aircraft_id_seq OWNER TO postgres;

--
-- Name: aircraft_aircraft_id_seq; Type: SEQUENCE OWNED BY; Schema: app; Owner: postgres
--

ALTER SEQUENCE app.aircraft_aircraft_id_seq OWNED BY app.aircraft.aircraft_id;


--
-- Name: aircraft_maintenance; Type: TABLE; Schema: app; Owner: postgres
--

CREATE TABLE app.aircraft_maintenance (
    maintenance_id integer NOT NULL,
    aircraft_id integer NOT NULL,
    maintenance_date date NOT NULL,
    maintenance_type character varying(50) NOT NULL,
    description text,
    next_due_date date,
    performed_by character varying(150) NOT NULL,
    segment_id integer NOT NULL,
    CONSTRAINT aircraft_maintenance_maintenance_type_check CHECK (((maintenance_type)::text = ANY ((ARRAY['scheduled'::character varying, 'unscheduled'::character varying, 'inspection'::character varying, 'repair'::character varying])::text[]))),
    CONSTRAINT chk_next_due_after_date CHECK (((next_due_date IS NULL) OR (next_due_date > maintenance_date)))
);

ALTER TABLE ONLY app.aircraft_maintenance FORCE ROW LEVEL SECURITY;


ALTER TABLE app.aircraft_maintenance OWNER TO postgres;

--
-- Name: TABLE aircraft_maintenance; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON TABLE app.aircraft_maintenance IS 'История и план технического обслуживания воздушных судов';


--
-- Name: COLUMN aircraft_maintenance.next_due_date; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON COLUMN app.aircraft_maintenance.next_due_date IS 'Дата следующего планового ТО';


--
-- Name: COLUMN aircraft_maintenance.segment_id; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON COLUMN app.aircraft_maintenance.segment_id IS 'Авиакомпания-владелец (сегмент RLS)';


--
-- Name: aircraft_maintenance_maintenance_id_seq; Type: SEQUENCE; Schema: app; Owner: postgres
--

CREATE SEQUENCE app.aircraft_maintenance_maintenance_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE app.aircraft_maintenance_maintenance_id_seq OWNER TO postgres;

--
-- Name: aircraft_maintenance_maintenance_id_seq; Type: SEQUENCE OWNED BY; Schema: app; Owner: postgres
--

ALTER SEQUENCE app.aircraft_maintenance_maintenance_id_seq OWNED BY app.aircraft_maintenance.maintenance_id;


--
-- Name: bookings; Type: TABLE; Schema: app; Owner: postgres
--

CREATE TABLE app.bookings (
    booking_id integer NOT NULL,
    flight_id integer NOT NULL,
    passenger_id integer NOT NULL,
    seat_number character varying(5) NOT NULL,
    booking_status character varying(20) DEFAULT 'confirmed'::character varying NOT NULL,
    price numeric(10,2) NOT NULL,
    booking_date timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    segment_id integer NOT NULL,
    CONSTRAINT bookings_booking_status_check CHECK (((booking_status)::text = ANY ((ARRAY['confirmed'::character varying, 'cancelled'::character varying, 'checked_in'::character varying])::text[]))),
    CONSTRAINT bookings_price_check CHECK ((price >= (0)::numeric))
);

ALTER TABLE ONLY app.bookings FORCE ROW LEVEL SECURITY;


ALTER TABLE app.bookings OWNER TO postgres;

--
-- Name: TABLE bookings; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON TABLE app.bookings IS 'Бронирования пассажиров на рейсы (включая данные билета)';


--
-- Name: COLUMN bookings.price; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON COLUMN app.bookings.price IS 'Confidential: стоимость билета';


--
-- Name: COLUMN bookings.segment_id; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON COLUMN app.bookings.segment_id IS 'Сегмент рейса и пассажира (RLS)';


--
-- Name: bookings_booking_id_seq; Type: SEQUENCE; Schema: app; Owner: postgres
--

CREATE SEQUENCE app.bookings_booking_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE app.bookings_booking_id_seq OWNER TO postgres;

--
-- Name: bookings_booking_id_seq; Type: SEQUENCE OWNED BY; Schema: app; Owner: postgres
--

ALTER SEQUENCE app.bookings_booking_id_seq OWNED BY app.bookings.booking_id;


--
-- Name: crew_members; Type: TABLE; Schema: app; Owner: postgres
--

CREATE TABLE app.crew_members (
    crew_id integer NOT NULL,
    "position" character varying(30) NOT NULL,
    passport_encrypted bytea NOT NULL,
    medical_cert_expiry date NOT NULL,
    hire_date date DEFAULT CURRENT_DATE NOT NULL,
    last_name character varying(50) NOT NULL,
    first_name character varying(50) NOT NULL,
    middle_name character varying(50),
    segment_id integer NOT NULL,
    CONSTRAINT chk_medical_future CHECK ((medical_cert_expiry >= hire_date)),
    CONSTRAINT crew_members_position_check CHECK ((("position")::text = ANY ((ARRAY['pilot'::character varying, 'co-pilot'::character varying, 'navigator'::character varying, 'flight_attendant'::character varying])::text[])))
);

ALTER TABLE ONLY app.crew_members FORCE ROW LEVEL SECURITY;


ALTER TABLE app.crew_members OWNER TO postgres;

--
-- Name: TABLE crew_members; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON TABLE app.crew_members IS 'Экипаж авиакомпании (Restricted: паспортные данные зашифрованы)';


--
-- Name: COLUMN crew_members.passport_encrypted; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON COLUMN app.crew_members.passport_encrypted IS 'Паспортные данные, зашифрованные через pgcrypto (pgp_sym_encrypt)';


--
-- Name: COLUMN crew_members.medical_cert_expiry; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON COLUMN app.crew_members.medical_cert_expiry IS 'Дата окончания медицинского допуска к полётам';


--
-- Name: COLUMN crew_members.last_name; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON COLUMN app.crew_members.last_name IS 'Фамилия члена экипажа';


--
-- Name: COLUMN crew_members.first_name; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON COLUMN app.crew_members.first_name IS 'Имя члена экипажа';


--
-- Name: COLUMN crew_members.middle_name; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON COLUMN app.crew_members.middle_name IS 'Отчество члена экипажа (может отсутствовать)';


--
-- Name: COLUMN crew_members.segment_id; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON COLUMN app.crew_members.segment_id IS 'Авиакомпания-работодатель (сегмент RLS)';


--
-- Name: crew_members_crew_id_seq; Type: SEQUENCE; Schema: app; Owner: postgres
--

CREATE SEQUENCE app.crew_members_crew_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE app.crew_members_crew_id_seq OWNER TO postgres;

--
-- Name: crew_members_crew_id_seq; Type: SEQUENCE OWNED BY; Schema: app; Owner: postgres
--

ALTER SEQUENCE app.crew_members_crew_id_seq OWNED BY app.crew_members.crew_id;


--
-- Name: flight_crew; Type: TABLE; Schema: app; Owner: postgres
--

CREATE TABLE app.flight_crew (
    flight_id integer NOT NULL,
    crew_id integer NOT NULL,
    role_on_board character varying(30) NOT NULL,
    segment_id integer NOT NULL,
    CONSTRAINT flight_crew_role_on_board_check CHECK (((role_on_board)::text = ANY ((ARRAY['captain'::character varying, 'co-pilot'::character varying, 'navigator'::character varying, 'flight_attendant'::character varying])::text[])))
);

ALTER TABLE ONLY app.flight_crew FORCE ROW LEVEL SECURITY;


ALTER TABLE app.flight_crew OWNER TO postgres;

--
-- Name: TABLE flight_crew; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON TABLE app.flight_crew IS 'Связь M:N между рейсами и членами экипажа';


--
-- Name: COLUMN flight_crew.role_on_board; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON COLUMN app.flight_crew.role_on_board IS 'Роль члена экипажа конкретно на этом рейсе';


--
-- Name: COLUMN flight_crew.segment_id; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON COLUMN app.flight_crew.segment_id IS 'Сегмент рейса и члена экипажа (RLS)';


--
-- Name: flights; Type: TABLE; Schema: app; Owner: postgres
--

CREATE TABLE app.flights (
    flight_id integer NOT NULL,
    flight_number character varying(10) NOT NULL,
    departure_airport_id integer NOT NULL,
    arrival_airport_id integer NOT NULL,
    aircraft_id integer NOT NULL,
    departure_time timestamp without time zone NOT NULL,
    arrival_time timestamp without time zone NOT NULL,
    status character varying(20) DEFAULT 'scheduled'::character varying NOT NULL,
    segment_id integer NOT NULL,
    CONSTRAINT chk_arrival_after_departure CHECK ((arrival_time > departure_time)),
    CONSTRAINT chk_diff_airports CHECK ((departure_airport_id <> arrival_airport_id)),
    CONSTRAINT flights_status_check CHECK (((status)::text = ANY ((ARRAY['scheduled'::character varying, 'boarding'::character varying, 'departed'::character varying, 'arrived'::character varying, 'cancelled'::character varying])::text[])))
);

ALTER TABLE ONLY app.flights FORCE ROW LEVEL SECURITY;


ALTER TABLE app.flights OWNER TO postgres;

--
-- Name: TABLE flights; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON TABLE app.flights IS 'Рейсы авиакомпании';


--
-- Name: COLUMN flights.flight_number; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON COLUMN app.flights.flight_number IS 'Номер рейса, например SU1234';


--
-- Name: COLUMN flights.status; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON COLUMN app.flights.status IS 'Текущий статус выполнения рейса';


--
-- Name: COLUMN flights.segment_id; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON COLUMN app.flights.segment_id IS 'Авиакомпания-перевозчик (сегмент RLS)';


--
-- Name: flights_flight_id_seq; Type: SEQUENCE; Schema: app; Owner: postgres
--

CREATE SEQUENCE app.flights_flight_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE app.flights_flight_id_seq OWNER TO postgres;

--
-- Name: flights_flight_id_seq; Type: SEQUENCE OWNED BY; Schema: app; Owner: postgres
--

ALTER SEQUENCE app.flights_flight_id_seq OWNED BY app.flights.flight_id;


--
-- Name: passengers; Type: TABLE; Schema: app; Owner: postgres
--

CREATE TABLE app.passengers (
    passenger_id integer NOT NULL,
    passport_encrypted bytea NOT NULL,
    date_of_birth date NOT NULL,
    phone character varying(20),
    email character varying(150),
    last_name character varying(50) NOT NULL,
    first_name character varying(50) NOT NULL,
    middle_name character varying(50),
    segment_id integer NOT NULL,
    CONSTRAINT passengers_date_of_birth_check CHECK ((date_of_birth < CURRENT_DATE)),
    CONSTRAINT passengers_email_check CHECK (((email)::text ~ '^[^@]+@[^@]+\.[^@]+$'::text))
);

ALTER TABLE ONLY app.passengers FORCE ROW LEVEL SECURITY;


ALTER TABLE app.passengers OWNER TO postgres;

--
-- Name: TABLE passengers; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON TABLE app.passengers IS 'Пассажиры (Restricted: паспортные данные зашифрованы)';


--
-- Name: COLUMN passengers.passport_encrypted; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON COLUMN app.passengers.passport_encrypted IS 'Паспортные данные, зашифрованные через pgcrypto (pgp_sym_encrypt)';


--
-- Name: COLUMN passengers.last_name; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON COLUMN app.passengers.last_name IS 'Фамилия пассажира';


--
-- Name: COLUMN passengers.first_name; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON COLUMN app.passengers.first_name IS 'Имя пассажира';


--
-- Name: COLUMN passengers.middle_name; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON COLUMN app.passengers.middle_name IS 'Отчество пассажира (может отсутствовать)';


--
-- Name: COLUMN passengers.segment_id; Type: COMMENT; Schema: app; Owner: postgres
--

COMMENT ON COLUMN app.passengers.segment_id IS 'Авиакомпания, обслуживающая пассажира (сегмент RLS)';


--
-- Name: passengers_passenger_id_seq; Type: SEQUENCE; Schema: app; Owner: postgres
--

CREATE SEQUENCE app.passengers_passenger_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE app.passengers_passenger_id_seq OWNER TO postgres;

--
-- Name: passengers_passenger_id_seq; Type: SEQUENCE OWNED BY; Schema: app; Owner: postgres
--

ALTER SEQUENCE app.passengers_passenger_id_seq OWNED BY app.passengers.passenger_id;


--
-- Name: perf_records; Type: TABLE; Schema: app; Owner: app_owner
--

CREATE TABLE app.perf_records (
    rec_id bigint NOT NULL,
    segment_id integer NOT NULL,
    status smallint NOT NULL,
    booking_id integer NOT NULL,
    examined_at timestamp with time zone NOT NULL,
    note text
);

ALTER TABLE ONLY app.perf_records FORCE ROW LEVEL SECURITY;


ALTER TABLE app.perf_records OWNER TO app_owner;

--
-- Name: TABLE perf_records; Type: COMMENT; Schema: app; Owner: app_owner
--

COMMENT ON TABLE app.perf_records IS 'Тестовая таблица для анализа влияния RLS на производительность (ЛР4)';


--
-- Name: perf_records_rec_id_seq; Type: SEQUENCE; Schema: app; Owner: app_owner
--

ALTER TABLE app.perf_records ALTER COLUMN rec_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME app.perf_records_rec_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: v_bookings_stats; Type: VIEW; Schema: app; Owner: app_owner
--

CREATE VIEW app.v_bookings_stats WITH (security_barrier='true') AS
 SELECT segment_id,
    booking_status,
    count(*) AS bookings_cnt,
    sum(price) AS total_price
   FROM app.bookings
  GROUP BY segment_id, booking_status;


ALTER VIEW app.v_bookings_stats OWNER TO app_owner;

--
-- Name: VIEW v_bookings_stats; Type: COMMENT; Schema: app; Owner: app_owner
--

COMMENT ON VIEW app.v_bookings_stats IS 'Агрегаты бронирований, SECURITY BARRIER, без детальных строк (ЛР4)';


--
-- Name: v_bookings_work; Type: VIEW; Schema: app; Owner: app_owner
--

CREATE VIEW app.v_bookings_work WITH (security_invoker='true', security_barrier='true') AS
 SELECT booking_id,
    flight_id,
    passenger_id,
    seat_number,
    booking_status,
    booking_date,
    segment_id
   FROM app.bookings
  WHERE ((booking_status)::text <> 'cancelled'::text)
  WITH CASCADED CHECK OPTION;


ALTER VIEW app.v_bookings_work OWNER TO app_owner;

--
-- Name: VIEW v_bookings_work; Type: COMMENT; Schema: app; Owner: app_owner
--

COMMENT ON VIEW app.v_bookings_work IS 'Рабочее обновляемое представление бронирований без поля price, WITH CHECK OPTION (ЛР4)';


--
-- Name: data_changes; Type: TABLE; Schema: audit; Owner: postgres
--

CREATE TABLE audit.data_changes (
    change_id bigint NOT NULL,
    changed_at timestamp with time zone DEFAULT now() NOT NULL,
    table_name text NOT NULL,
    operation text NOT NULL,
    changed_by text NOT NULL,
    old_data jsonb,
    new_data jsonb,
    CONSTRAINT data_changes_operation_check CHECK ((operation = ANY (ARRAY['INSERT'::text, 'UPDATE'::text, 'DELETE'::text])))
);


ALTER TABLE audit.data_changes OWNER TO postgres;

--
-- Name: TABLE data_changes; Type: COMMENT; Schema: audit; Owner: postgres
--

COMMENT ON TABLE audit.data_changes IS 'Журнал изменений бизнес-данных (заполняется только триггерами)';


--
-- Name: data_changes_change_id_seq; Type: SEQUENCE; Schema: audit; Owner: postgres
--

CREATE SEQUENCE audit.data_changes_change_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE audit.data_changes_change_id_seq OWNER TO postgres;

--
-- Name: data_changes_change_id_seq; Type: SEQUENCE OWNED BY; Schema: audit; Owner: postgres
--

ALTER SEQUENCE audit.data_changes_change_id_seq OWNED BY audit.data_changes.change_id;


--
-- Name: function_calls; Type: TABLE; Schema: audit; Owner: postgres
--

CREATE TABLE audit.function_calls (
    call_id bigint NOT NULL,
    call_time timestamp with time zone DEFAULT now() NOT NULL,
    function_name text NOT NULL,
    caller_role text NOT NULL,
    input_params jsonb,
    success boolean NOT NULL,
    error_message text
);


ALTER TABLE audit.function_calls OWNER TO postgres;

--
-- Name: TABLE function_calls; Type: COMMENT; Schema: audit; Owner: postgres
--

COMMENT ON TABLE audit.function_calls IS 'Журнал вызовов SECURITY DEFINER-функций';


--
-- Name: COLUMN function_calls.caller_role; Type: COMMENT; Schema: audit; Owner: postgres
--

COMMENT ON COLUMN audit.function_calls.caller_role IS 'Логин вызывающего (session_user), так как внутри DEFINER-функции current_user равен владельцу';


--
-- Name: function_calls_call_id_seq; Type: SEQUENCE; Schema: audit; Owner: postgres
--

CREATE SEQUENCE audit.function_calls_call_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE audit.function_calls_call_id_seq OWNER TO postgres;

--
-- Name: function_calls_call_id_seq; Type: SEQUENCE OWNED BY; Schema: audit; Owner: postgres
--

ALTER SEQUENCE audit.function_calls_call_id_seq OWNED BY audit.function_calls.call_id;


--
-- Name: login_log; Type: TABLE; Schema: audit; Owner: postgres
--

CREATE TABLE audit.login_log (
    log_id bigint NOT NULL,
    login_time timestamp with time zone DEFAULT now() NOT NULL,
    username text NOT NULL,
    client_ip inet
);


ALTER TABLE audit.login_log OWNER TO postgres;

--
-- Name: TABLE login_log; Type: COMMENT; Schema: audit; Owner: postgres
--

COMMENT ON TABLE audit.login_log IS 'Журнал подключений пользователей к БД';


--
-- Name: COLUMN login_log.client_ip; Type: COMMENT; Schema: audit; Owner: postgres
--

COMMENT ON COLUMN audit.login_log.client_ip IS 'IP клиента; NULL при подключении через unix-сокет';


--
-- Name: login_log_log_id_seq; Type: SEQUENCE; Schema: audit; Owner: postgres
--

CREATE SEQUENCE audit.login_log_log_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE audit.login_log_log_id_seq OWNER TO postgres;

--
-- Name: login_log_log_id_seq; Type: SEQUENCE OWNED BY; Schema: audit; Owner: postgres
--

ALTER SEQUENCE audit.login_log_log_id_seq OWNED BY audit.login_log.log_id;


--
-- Name: row_change_log; Type: TABLE; Schema: audit; Owner: postgres
--

CREATE TABLE audit.row_change_log (
    audit_id bigint NOT NULL,
    changed_at timestamp with time zone DEFAULT now() NOT NULL,
    db_username text NOT NULL,
    effective_role text NOT NULL,
    client_ip inet,
    application_name text,
    segment_id integer,
    schema_name text NOT NULL,
    table_name text NOT NULL,
    operation text NOT NULL,
    row_pk jsonb NOT NULL,
    old_data jsonb,
    new_data jsonb,
    CONSTRAINT chk_row_change_op CHECK ((operation = ANY (ARRAY['UPDATE'::text, 'DELETE'::text])))
);


ALTER TABLE audit.row_change_log OWNER TO postgres;

--
-- Name: TABLE row_change_log; Type: COMMENT; Schema: audit; Owner: postgres
--

COMMENT ON TABLE audit.row_change_log IS 'Журнал изменений (UPDATE/DELETE) критичных таблиц; чувствительные поля заменены HMAC-хэшами (ЛР4)';


--
-- Name: COLUMN row_change_log.row_pk; Type: COMMENT; Schema: audit; Owner: postgres
--

COMMENT ON COLUMN audit.row_change_log.row_pk IS 'Первичный ключ изменённой строки (jsonb)';


--
-- Name: COLUMN row_change_log.old_data; Type: COMMENT; Schema: audit; Owner: postgres
--

COMMENT ON COLUMN audit.row_change_log.old_data IS 'Старые значения строки, чувствительные поля замаскированы';


--
-- Name: COLUMN row_change_log.new_data; Type: COMMENT; Schema: audit; Owner: postgres
--

COMMENT ON COLUMN audit.row_change_log.new_data IS 'Новые значения строки (только UPDATE), чувствительные поля замаскированы';


--
-- Name: row_change_log_archive; Type: TABLE; Schema: audit; Owner: postgres
--

CREATE TABLE audit.row_change_log_archive (
    audit_id bigint CONSTRAINT row_change_log_audit_id_not_null NOT NULL,
    changed_at timestamp with time zone DEFAULT now() CONSTRAINT row_change_log_changed_at_not_null NOT NULL,
    db_username text CONSTRAINT row_change_log_db_username_not_null NOT NULL,
    effective_role text CONSTRAINT row_change_log_effective_role_not_null NOT NULL,
    client_ip inet,
    application_name text,
    segment_id integer,
    schema_name text CONSTRAINT row_change_log_schema_name_not_null NOT NULL,
    table_name text CONSTRAINT row_change_log_table_name_not_null NOT NULL,
    operation text CONSTRAINT row_change_log_operation_not_null NOT NULL,
    row_pk jsonb CONSTRAINT row_change_log_row_pk_not_null NOT NULL,
    old_data jsonb,
    new_data jsonb,
    archived_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE audit.row_change_log_archive OWNER TO postgres;

--
-- Name: TABLE row_change_log_archive; Type: COMMENT; Schema: audit; Owner: postgres
--

COMMENT ON TABLE audit.row_change_log_archive IS 'Архив записей журнала изменений, перенесённых функцией backup_audit_logs (ЛР4)';


--
-- Name: row_change_log_audit_id_seq; Type: SEQUENCE; Schema: audit; Owner: postgres
--

CREATE SEQUENCE audit.row_change_log_audit_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE audit.row_change_log_audit_id_seq OWNER TO postgres;

--
-- Name: row_change_log_audit_id_seq; Type: SEQUENCE OWNED BY; Schema: audit; Owner: postgres
--

ALTER SEQUENCE audit.row_change_log_audit_id_seq OWNED BY audit.row_change_log.audit_id;


--
-- Name: temp_access_log; Type: TABLE; Schema: audit; Owner: postgres
--

CREATE TABLE audit.temp_access_log (
    request_id bigint NOT NULL,
    request_time timestamp with time zone DEFAULT now() NOT NULL,
    caller_role text NOT NULL,
    effective_role text,
    operation text NOT NULL,
    duration_min integer,
    expires_at timestamp with time zone,
    segment_id integer,
    actor_id text,
    granted boolean NOT NULL,
    reason text,
    CONSTRAINT chk_temp_access_expires CHECK (((NOT granted) OR (expires_at IS NOT NULL)))
);


ALTER TABLE audit.temp_access_log OWNER TO postgres;

--
-- Name: TABLE temp_access_log; Type: COMMENT; Schema: audit; Owner: postgres
--

COMMENT ON TABLE audit.temp_access_log IS 'Журнал запросов временных привилегий (JIT). Запись только через app.request_temp_privilege. Класс: Confidential';


--
-- Name: COLUMN temp_access_log.caller_role; Type: COMMENT; Schema: audit; Owner: postgres
--

COMMENT ON COLUMN audit.temp_access_log.caller_role IS 'Логин сеанса (session_user)';


--
-- Name: COLUMN temp_access_log.expires_at; Type: COMMENT; Schema: audit; Owner: postgres
--

COMMENT ON COLUMN audit.temp_access_log.expires_at IS 'Момент истечения привилегии; NULL у отклонённых запросов';


--
-- Name: temp_access_log_request_id_seq; Type: SEQUENCE; Schema: audit; Owner: postgres
--

ALTER TABLE audit.temp_access_log ALTER COLUMN request_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME audit.temp_access_log_request_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: aircraft_models; Type: TABLE; Schema: ref; Owner: postgres
--

CREATE TABLE ref.aircraft_models (
    model_id integer NOT NULL,
    manufacturer character varying(100) NOT NULL,
    model_name character varying(100) NOT NULL,
    capacity smallint NOT NULL,
    CONSTRAINT aircraft_models_capacity_check CHECK ((capacity > 0))
);


ALTER TABLE ref.aircraft_models OWNER TO postgres;

--
-- Name: TABLE aircraft_models; Type: COMMENT; Schema: ref; Owner: postgres
--

COMMENT ON TABLE ref.aircraft_models IS 'Справочник моделей воздушных судов';


--
-- Name: COLUMN aircraft_models.capacity; Type: COMMENT; Schema: ref; Owner: postgres
--

COMMENT ON COLUMN ref.aircraft_models.capacity IS 'Максимальная пассажировместимость';


--
-- Name: aircraft_models_model_id_seq; Type: SEQUENCE; Schema: ref; Owner: postgres
--

CREATE SEQUENCE ref.aircraft_models_model_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE ref.aircraft_models_model_id_seq OWNER TO postgres;

--
-- Name: aircraft_models_model_id_seq; Type: SEQUENCE OWNED BY; Schema: ref; Owner: postgres
--

ALTER SEQUENCE ref.aircraft_models_model_id_seq OWNED BY ref.aircraft_models.model_id;


--
-- Name: airports; Type: TABLE; Schema: ref; Owner: postgres
--

CREATE TABLE ref.airports (
    airport_id integer NOT NULL,
    iata_code character(3) NOT NULL,
    name character varying(150) NOT NULL,
    city character varying(100) NOT NULL,
    country character varying(100) NOT NULL,
    CONSTRAINT chk_iata_format CHECK ((iata_code ~ '^[A-Z]{3}$'::text))
);


ALTER TABLE ref.airports OWNER TO postgres;

--
-- Name: TABLE airports; Type: COMMENT; Schema: ref; Owner: postgres
--

COMMENT ON TABLE ref.airports IS 'Справочник аэропортов вылета и прилёта';


--
-- Name: COLUMN airports.iata_code; Type: COMMENT; Schema: ref; Owner: postgres
--

COMMENT ON COLUMN ref.airports.iata_code IS 'Трёхбуквенный IATA-код аэропорта';


--
-- Name: airports_airport_id_seq; Type: SEQUENCE; Schema: ref; Owner: postgres
--

CREATE SEQUENCE ref.airports_airport_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE ref.airports_airport_id_seq OWNER TO postgres;

--
-- Name: airports_airport_id_seq; Type: SEQUENCE OWNED BY; Schema: ref; Owner: postgres
--

ALTER SEQUENCE ref.airports_airport_id_seq OWNED BY ref.airports.airport_id;


--
-- Name: segment; Type: TABLE; Schema: ref; Owner: postgres
--

CREATE TABLE ref.segment (
    segment_id integer NOT NULL,
    code character varying(10) NOT NULL,
    name character varying(100) NOT NULL
);


ALTER TABLE ref.segment OWNER TO postgres;

--
-- Name: TABLE segment; Type: COMMENT; Schema: ref; Owner: postgres
--

COMMENT ON TABLE ref.segment IS 'Справочник авиакомпаний (ось сегментации RLS)';


--
-- Name: COLUMN segment.code; Type: COMMENT; Schema: ref; Owner: postgres
--

COMMENT ON COLUMN ref.segment.code IS 'Код авиакомпании (префикс номера рейса)';


--
-- Name: segment_access; Type: TABLE; Schema: ref; Owner: postgres
--

CREATE TABLE ref.segment_access (
    access_id integer NOT NULL,
    login_role name NOT NULL,
    segment_id integer NOT NULL,
    actor_id text NOT NULL
);


ALTER TABLE ref.segment_access OWNER TO postgres;

--
-- Name: TABLE segment_access; Type: COMMENT; Schema: ref; Owner: postgres
--

COMMENT ON TABLE ref.segment_access IS 'Допуск логин-ролей к сегментам (проверяется set_session_ctx и политиками RLS)';


--
-- Name: segment_access_access_id_seq; Type: SEQUENCE; Schema: ref; Owner: postgres
--

CREATE SEQUENCE ref.segment_access_access_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE ref.segment_access_access_id_seq OWNER TO postgres;

--
-- Name: segment_access_access_id_seq; Type: SEQUENCE OWNED BY; Schema: ref; Owner: postgres
--

ALTER SEQUENCE ref.segment_access_access_id_seq OWNED BY ref.segment_access.access_id;


--
-- Name: segment_segment_id_seq; Type: SEQUENCE; Schema: ref; Owner: postgres
--

CREATE SEQUENCE ref.segment_segment_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE ref.segment_segment_id_seq OWNER TO postgres;

--
-- Name: segment_segment_id_seq; Type: SEQUENCE OWNED BY; Schema: ref; Owner: postgres
--

ALTER SEQUENCE ref.segment_segment_id_seq OWNED BY ref.segment.segment_id;


--
-- Name: temp_operation_policy; Type: TABLE; Schema: ref; Owner: postgres
--

CREATE TABLE ref.temp_operation_policy (
    role_name text NOT NULL,
    operation_name text NOT NULL,
    max_minutes integer NOT NULL,
    CONSTRAINT chk_temp_policy_minutes CHECK (((max_minutes >= 1) AND (max_minutes <= 120)))
);


ALTER TABLE ref.temp_operation_policy OWNER TO postgres;

--
-- Name: TABLE temp_operation_policy; Type: COMMENT; Schema: ref; Owner: postgres
--

COMMENT ON TABLE ref.temp_operation_policy IS 'Операции, которые роль может запросить временно, и максимальный срок (мин). Класс: Internal';


--
-- Name: bench_flights; Type: TABLE; Schema: stg; Owner: postgres
--

CREATE TABLE stg.bench_flights (
    bench_id integer NOT NULL,
    departure_time timestamp without time zone NOT NULL,
    arrival_time timestamp without time zone NOT NULL,
    CONSTRAINT chk_bench_arrival CHECK ((arrival_time > departure_time))
);


ALTER TABLE stg.bench_flights OWNER TO postgres;

--
-- Name: TABLE bench_flights; Type: COMMENT; Schema: stg; Owner: postgres
--

COMMENT ON TABLE stg.bench_flights IS 'Стенд замеров: контроль правила через CHECK';


--
-- Name: bench_flights_bench_id_seq; Type: SEQUENCE; Schema: stg; Owner: postgres
--

CREATE SEQUENCE stg.bench_flights_bench_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE stg.bench_flights_bench_id_seq OWNER TO postgres;

--
-- Name: bench_flights_bench_id_seq; Type: SEQUENCE OWNED BY; Schema: stg; Owner: postgres
--

ALTER SEQUENCE stg.bench_flights_bench_id_seq OWNED BY stg.bench_flights.bench_id;


--
-- Name: bench_flights_trg; Type: TABLE; Schema: stg; Owner: postgres
--

CREATE TABLE stg.bench_flights_trg (
    bench_id integer NOT NULL,
    departure_time timestamp without time zone NOT NULL,
    arrival_time timestamp without time zone NOT NULL
);


ALTER TABLE stg.bench_flights_trg OWNER TO postgres;

--
-- Name: TABLE bench_flights_trg; Type: COMMENT; Schema: stg; Owner: postgres
--

COMMENT ON TABLE stg.bench_flights_trg IS 'Стенд замеров: контроль правила через триггер';


--
-- Name: bench_flights_trg_bench_id_seq; Type: SEQUENCE; Schema: stg; Owner: postgres
--

CREATE SEQUENCE stg.bench_flights_trg_bench_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE stg.bench_flights_trg_bench_id_seq OWNER TO postgres;

--
-- Name: bench_flights_trg_bench_id_seq; Type: SEQUENCE OWNED BY; Schema: stg; Owner: postgres
--

ALTER SEQUENCE stg.bench_flights_trg_bench_id_seq OWNED BY stg.bench_flights_trg.bench_id;


--
-- Name: bench_results; Type: TABLE; Schema: stg; Owner: postgres
--

CREATE TABLE stg.bench_results (
    run_id integer NOT NULL,
    scenario text NOT NULL,
    method text NOT NULL,
    run_no integer NOT NULL,
    rows_cnt integer NOT NULL,
    errors_cnt integer NOT NULL,
    duration_ms numeric(10,1) NOT NULL
);


ALTER TABLE stg.bench_results OWNER TO postgres;

--
-- Name: TABLE bench_results; Type: COMMENT; Schema: stg; Owner: postgres
--

COMMENT ON TABLE stg.bench_results IS 'Результаты замеров CHECK и триггера';


--
-- Name: bench_results_run_id_seq; Type: SEQUENCE; Schema: stg; Owner: postgres
--

ALTER TABLE stg.bench_results ALTER COLUMN run_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME stg.bench_results_run_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: flights_import; Type: TABLE; Schema: stg; Owner: postgres
--

CREATE TABLE stg.flights_import (
    import_id bigint NOT NULL,
    flight_number text NOT NULL,
    departure_iata text NOT NULL,
    arrival_iata text NOT NULL,
    departure_time text NOT NULL,
    arrival_time text NOT NULL,
    loaded_at timestamp with time zone DEFAULT now() NOT NULL,
    is_processed boolean DEFAULT false NOT NULL
);


ALTER TABLE stg.flights_import OWNER TO postgres;

--
-- Name: TABLE flights_import; Type: COMMENT; Schema: stg; Owner: postgres
--

COMMENT ON TABLE stg.flights_import IS 'Буфер загрузки рейсов из внешних файлов до валидации и переноса в app.flights';


--
-- Name: flights_import_import_id_seq; Type: SEQUENCE; Schema: stg; Owner: postgres
--

CREATE SEQUENCE stg.flights_import_import_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE stg.flights_import_import_id_seq OWNER TO postgres;

--
-- Name: flights_import_import_id_seq; Type: SEQUENCE OWNED BY; Schema: stg; Owner: postgres
--

ALTER SEQUENCE stg.flights_import_import_id_seq OWNED BY stg.flights_import.import_id;


--
-- Name: aircraft aircraft_id; Type: DEFAULT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.aircraft ALTER COLUMN aircraft_id SET DEFAULT nextval('app.aircraft_aircraft_id_seq'::regclass);


--
-- Name: aircraft_maintenance maintenance_id; Type: DEFAULT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.aircraft_maintenance ALTER COLUMN maintenance_id SET DEFAULT nextval('app.aircraft_maintenance_maintenance_id_seq'::regclass);


--
-- Name: bookings booking_id; Type: DEFAULT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.bookings ALTER COLUMN booking_id SET DEFAULT nextval('app.bookings_booking_id_seq'::regclass);


--
-- Name: crew_members crew_id; Type: DEFAULT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.crew_members ALTER COLUMN crew_id SET DEFAULT nextval('app.crew_members_crew_id_seq'::regclass);


--
-- Name: flights flight_id; Type: DEFAULT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.flights ALTER COLUMN flight_id SET DEFAULT nextval('app.flights_flight_id_seq'::regclass);


--
-- Name: passengers passenger_id; Type: DEFAULT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.passengers ALTER COLUMN passenger_id SET DEFAULT nextval('app.passengers_passenger_id_seq'::regclass);


--
-- Name: data_changes change_id; Type: DEFAULT; Schema: audit; Owner: postgres
--

ALTER TABLE ONLY audit.data_changes ALTER COLUMN change_id SET DEFAULT nextval('audit.data_changes_change_id_seq'::regclass);


--
-- Name: function_calls call_id; Type: DEFAULT; Schema: audit; Owner: postgres
--

ALTER TABLE ONLY audit.function_calls ALTER COLUMN call_id SET DEFAULT nextval('audit.function_calls_call_id_seq'::regclass);


--
-- Name: login_log log_id; Type: DEFAULT; Schema: audit; Owner: postgres
--

ALTER TABLE ONLY audit.login_log ALTER COLUMN log_id SET DEFAULT nextval('audit.login_log_log_id_seq'::regclass);


--
-- Name: row_change_log audit_id; Type: DEFAULT; Schema: audit; Owner: postgres
--

ALTER TABLE ONLY audit.row_change_log ALTER COLUMN audit_id SET DEFAULT nextval('audit.row_change_log_audit_id_seq'::regclass);


--
-- Name: aircraft_models model_id; Type: DEFAULT; Schema: ref; Owner: postgres
--

ALTER TABLE ONLY ref.aircraft_models ALTER COLUMN model_id SET DEFAULT nextval('ref.aircraft_models_model_id_seq'::regclass);


--
-- Name: airports airport_id; Type: DEFAULT; Schema: ref; Owner: postgres
--

ALTER TABLE ONLY ref.airports ALTER COLUMN airport_id SET DEFAULT nextval('ref.airports_airport_id_seq'::regclass);


--
-- Name: segment segment_id; Type: DEFAULT; Schema: ref; Owner: postgres
--

ALTER TABLE ONLY ref.segment ALTER COLUMN segment_id SET DEFAULT nextval('ref.segment_segment_id_seq'::regclass);


--
-- Name: segment_access access_id; Type: DEFAULT; Schema: ref; Owner: postgres
--

ALTER TABLE ONLY ref.segment_access ALTER COLUMN access_id SET DEFAULT nextval('ref.segment_access_access_id_seq'::regclass);


--
-- Name: bench_flights bench_id; Type: DEFAULT; Schema: stg; Owner: postgres
--

ALTER TABLE ONLY stg.bench_flights ALTER COLUMN bench_id SET DEFAULT nextval('stg.bench_flights_bench_id_seq'::regclass);


--
-- Name: bench_flights_trg bench_id; Type: DEFAULT; Schema: stg; Owner: postgres
--

ALTER TABLE ONLY stg.bench_flights_trg ALTER COLUMN bench_id SET DEFAULT nextval('stg.bench_flights_trg_bench_id_seq'::regclass);


--
-- Name: flights_import import_id; Type: DEFAULT; Schema: stg; Owner: postgres
--

ALTER TABLE ONLY stg.flights_import ALTER COLUMN import_id SET DEFAULT nextval('stg.flights_import_import_id_seq'::regclass);


--
-- Name: aircraft_maintenance aircraft_maintenance_pkey; Type: CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.aircraft_maintenance
    ADD CONSTRAINT aircraft_maintenance_pkey PRIMARY KEY (maintenance_id);


--
-- Name: aircraft aircraft_pkey; Type: CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.aircraft
    ADD CONSTRAINT aircraft_pkey PRIMARY KEY (aircraft_id);


--
-- Name: aircraft aircraft_tail_number_key; Type: CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.aircraft
    ADD CONSTRAINT aircraft_tail_number_key UNIQUE (tail_number);


--
-- Name: bookings bookings_pkey; Type: CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.bookings
    ADD CONSTRAINT bookings_pkey PRIMARY KEY (booking_id);


--
-- Name: crew_members crew_members_pkey; Type: CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.crew_members
    ADD CONSTRAINT crew_members_pkey PRIMARY KEY (crew_id);


--
-- Name: flight_crew flight_crew_pkey; Type: CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.flight_crew
    ADD CONSTRAINT flight_crew_pkey PRIMARY KEY (flight_id, crew_id);


--
-- Name: flights flights_pkey; Type: CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.flights
    ADD CONSTRAINT flights_pkey PRIMARY KEY (flight_id);


--
-- Name: passengers passengers_pkey; Type: CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.passengers
    ADD CONSTRAINT passengers_pkey PRIMARY KEY (passenger_id);


--
-- Name: perf_records perf_records_pkey; Type: CONSTRAINT; Schema: app; Owner: app_owner
--

ALTER TABLE ONLY app.perf_records
    ADD CONSTRAINT perf_records_pkey PRIMARY KEY (rec_id);


--
-- Name: aircraft uq_aircraft_seg; Type: CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.aircraft
    ADD CONSTRAINT uq_aircraft_seg UNIQUE (segment_id, aircraft_id);


--
-- Name: crew_members uq_crew_seg; Type: CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.crew_members
    ADD CONSTRAINT uq_crew_seg UNIQUE (segment_id, crew_id);


--
-- Name: flights uq_flight_number_date; Type: CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.flights
    ADD CONSTRAINT uq_flight_number_date UNIQUE (flight_number, departure_time);


--
-- Name: bookings uq_flight_seat; Type: CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.bookings
    ADD CONSTRAINT uq_flight_seat UNIQUE (flight_id, seat_number);


--
-- Name: flights uq_flights_seg; Type: CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.flights
    ADD CONSTRAINT uq_flights_seg UNIQUE (segment_id, flight_id);


--
-- Name: passengers uq_passengers_seg; Type: CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.passengers
    ADD CONSTRAINT uq_passengers_seg UNIQUE (segment_id, passenger_id);


--
-- Name: data_changes data_changes_pkey; Type: CONSTRAINT; Schema: audit; Owner: postgres
--

ALTER TABLE ONLY audit.data_changes
    ADD CONSTRAINT data_changes_pkey PRIMARY KEY (change_id);


--
-- Name: function_calls function_calls_pkey; Type: CONSTRAINT; Schema: audit; Owner: postgres
--

ALTER TABLE ONLY audit.function_calls
    ADD CONSTRAINT function_calls_pkey PRIMARY KEY (call_id);


--
-- Name: login_log login_log_pkey; Type: CONSTRAINT; Schema: audit; Owner: postgres
--

ALTER TABLE ONLY audit.login_log
    ADD CONSTRAINT login_log_pkey PRIMARY KEY (log_id);


--
-- Name: row_change_log_archive row_change_log_archive_pkey; Type: CONSTRAINT; Schema: audit; Owner: postgres
--

ALTER TABLE ONLY audit.row_change_log_archive
    ADD CONSTRAINT row_change_log_archive_pkey PRIMARY KEY (audit_id);


--
-- Name: row_change_log row_change_log_pkey; Type: CONSTRAINT; Schema: audit; Owner: postgres
--

ALTER TABLE ONLY audit.row_change_log
    ADD CONSTRAINT row_change_log_pkey PRIMARY KEY (audit_id);


--
-- Name: temp_access_log temp_access_log_pkey; Type: CONSTRAINT; Schema: audit; Owner: postgres
--

ALTER TABLE ONLY audit.temp_access_log
    ADD CONSTRAINT temp_access_log_pkey PRIMARY KEY (request_id);


--
-- Name: aircraft_models aircraft_models_pkey; Type: CONSTRAINT; Schema: ref; Owner: postgres
--

ALTER TABLE ONLY ref.aircraft_models
    ADD CONSTRAINT aircraft_models_pkey PRIMARY KEY (model_id);


--
-- Name: airports airports_iata_code_key; Type: CONSTRAINT; Schema: ref; Owner: postgres
--

ALTER TABLE ONLY ref.airports
    ADD CONSTRAINT airports_iata_code_key UNIQUE (iata_code);


--
-- Name: airports airports_pkey; Type: CONSTRAINT; Schema: ref; Owner: postgres
--

ALTER TABLE ONLY ref.airports
    ADD CONSTRAINT airports_pkey PRIMARY KEY (airport_id);


--
-- Name: temp_operation_policy pk_temp_operation_policy; Type: CONSTRAINT; Schema: ref; Owner: postgres
--

ALTER TABLE ONLY ref.temp_operation_policy
    ADD CONSTRAINT pk_temp_operation_policy PRIMARY KEY (role_name, operation_name);


--
-- Name: segment_access segment_access_pkey; Type: CONSTRAINT; Schema: ref; Owner: postgres
--

ALTER TABLE ONLY ref.segment_access
    ADD CONSTRAINT segment_access_pkey PRIMARY KEY (access_id);


--
-- Name: segment segment_code_key; Type: CONSTRAINT; Schema: ref; Owner: postgres
--

ALTER TABLE ONLY ref.segment
    ADD CONSTRAINT segment_code_key UNIQUE (code);


--
-- Name: segment segment_pkey; Type: CONSTRAINT; Schema: ref; Owner: postgres
--

ALTER TABLE ONLY ref.segment
    ADD CONSTRAINT segment_pkey PRIMARY KEY (segment_id);


--
-- Name: aircraft_models uq_manufacturer_model; Type: CONSTRAINT; Schema: ref; Owner: postgres
--

ALTER TABLE ONLY ref.aircraft_models
    ADD CONSTRAINT uq_manufacturer_model UNIQUE (manufacturer, model_name);


--
-- Name: segment_access uq_segment_access; Type: CONSTRAINT; Schema: ref; Owner: postgres
--

ALTER TABLE ONLY ref.segment_access
    ADD CONSTRAINT uq_segment_access UNIQUE (login_role, segment_id);


--
-- Name: bench_flights bench_flights_pkey; Type: CONSTRAINT; Schema: stg; Owner: postgres
--

ALTER TABLE ONLY stg.bench_flights
    ADD CONSTRAINT bench_flights_pkey PRIMARY KEY (bench_id);


--
-- Name: bench_flights_trg bench_flights_trg_pkey; Type: CONSTRAINT; Schema: stg; Owner: postgres
--

ALTER TABLE ONLY stg.bench_flights_trg
    ADD CONSTRAINT bench_flights_trg_pkey PRIMARY KEY (bench_id);


--
-- Name: bench_results bench_results_pkey; Type: CONSTRAINT; Schema: stg; Owner: postgres
--

ALTER TABLE ONLY stg.bench_results
    ADD CONSTRAINT bench_results_pkey PRIMARY KEY (run_id);


--
-- Name: flights_import flights_import_pkey; Type: CONSTRAINT; Schema: stg; Owner: postgres
--

ALTER TABLE ONLY stg.flights_import
    ADD CONSTRAINT flights_import_pkey PRIMARY KEY (import_id);


--
-- Name: idx_bookings_flight; Type: INDEX; Schema: app; Owner: postgres
--

CREATE INDEX idx_bookings_flight ON app.bookings USING btree (flight_id);


--
-- Name: idx_bookings_passenger; Type: INDEX; Schema: app; Owner: postgres
--

CREATE INDEX idx_bookings_passenger ON app.bookings USING btree (passenger_id);


--
-- Name: idx_bookings_seg; Type: INDEX; Schema: app; Owner: postgres
--

CREATE INDEX idx_bookings_seg ON app.bookings USING btree (segment_id, flight_id);


--
-- Name: idx_flight_crew_crew; Type: INDEX; Schema: app; Owner: postgres
--

CREATE INDEX idx_flight_crew_crew ON app.flight_crew USING btree (crew_id);


--
-- Name: idx_flight_crew_seg; Type: INDEX; Schema: app; Owner: postgres
--

CREATE INDEX idx_flight_crew_seg ON app.flight_crew USING btree (segment_id, flight_id, crew_id);


--
-- Name: idx_flights_aircraft; Type: INDEX; Schema: app; Owner: postgres
--

CREATE INDEX idx_flights_aircraft ON app.flights USING btree (aircraft_id);


--
-- Name: idx_flights_arrival_airport; Type: INDEX; Schema: app; Owner: postgres
--

CREATE INDEX idx_flights_arrival_airport ON app.flights USING btree (arrival_airport_id);


--
-- Name: idx_flights_departure_airport; Type: INDEX; Schema: app; Owner: postgres
--

CREATE INDEX idx_flights_departure_airport ON app.flights USING btree (departure_airport_id);


--
-- Name: idx_maintenance_aircraft; Type: INDEX; Schema: app; Owner: postgres
--

CREATE INDEX idx_maintenance_aircraft ON app.aircraft_maintenance USING btree (aircraft_id);


--
-- Name: idx_maintenance_seg; Type: INDEX; Schema: app; Owner: postgres
--

CREATE INDEX idx_maintenance_seg ON app.aircraft_maintenance USING btree (segment_id, aircraft_id);


--
-- Name: idx_perf_records_seg_status; Type: INDEX; Schema: app; Owner: app_owner
--

CREATE INDEX idx_perf_records_seg_status ON app.perf_records USING btree (segment_id, status);


--
-- Name: idx_row_change_log_changed_at; Type: INDEX; Schema: audit; Owner: postgres
--

CREATE INDEX idx_row_change_log_changed_at ON audit.row_change_log USING btree (changed_at);


--
-- Name: idx_temp_access_lookup; Type: INDEX; Schema: audit; Owner: postgres
--

CREATE INDEX idx_temp_access_lookup ON audit.temp_access_log USING btree (caller_role, operation, expires_at DESC) WHERE granted;


--
-- Name: bookings trg_audit_bookings; Type: TRIGGER; Schema: app; Owner: postgres
--

CREATE TRIGGER trg_audit_bookings AFTER INSERT ON app.bookings FOR EACH ROW EXECUTE FUNCTION audit.fn_log_changes();


--
-- Name: flights trg_audit_flights; Type: TRIGGER; Schema: app; Owner: postgres
--

CREATE TRIGGER trg_audit_flights AFTER INSERT OR DELETE OR UPDATE ON app.flights FOR EACH ROW EXECUTE FUNCTION audit.fn_log_changes();


--
-- Name: aircraft_maintenance trg_audit_maintenance; Type: TRIGGER; Schema: app; Owner: postgres
--

CREATE TRIGGER trg_audit_maintenance AFTER INSERT OR DELETE OR UPDATE ON app.aircraft_maintenance FOR EACH ROW EXECUTE FUNCTION audit.fn_log_changes();


--
-- Name: passengers trg_audit_passengers; Type: TRIGGER; Schema: app; Owner: postgres
--

CREATE TRIGGER trg_audit_passengers AFTER INSERT ON app.passengers FOR EACH ROW EXECUTE FUNCTION audit.fn_log_changes();


--
-- Name: bookings trg_bookings_set_segment; Type: TRIGGER; Schema: app; Owner: postgres
--

CREATE TRIGGER trg_bookings_set_segment BEFORE INSERT ON app.bookings FOR EACH ROW EXECUTE FUNCTION app.fn_set_segment_from_parent();


--
-- Name: aircraft_maintenance trg_maintenance_set_segment; Type: TRIGGER; Schema: app; Owner: postgres
--

CREATE TRIGGER trg_maintenance_set_segment BEFORE INSERT ON app.aircraft_maintenance FOR EACH ROW EXECUTE FUNCTION app.fn_set_segment_from_parent();


--
-- Name: bookings trg_rowlog_bookings; Type: TRIGGER; Schema: app; Owner: postgres
--

CREATE TRIGGER trg_rowlog_bookings AFTER DELETE OR UPDATE ON app.bookings FOR EACH ROW EXECUTE FUNCTION audit.log_row_change_masked('booking_id', 'price');


--
-- Name: crew_members trg_rowlog_crew; Type: TRIGGER; Schema: app; Owner: postgres
--

CREATE TRIGGER trg_rowlog_crew AFTER DELETE OR UPDATE ON app.crew_members FOR EACH ROW EXECUTE FUNCTION audit.log_row_change_masked('crew_id', 'last_name,first_name,middle_name,passport_encrypted,medical_cert_expiry');


--
-- Name: passengers trg_rowlog_passengers; Type: TRIGGER; Schema: app; Owner: postgres
--

CREATE TRIGGER trg_rowlog_passengers AFTER DELETE OR UPDATE ON app.passengers FOR EACH ROW EXECUTE FUNCTION audit.log_row_change_masked('passenger_id', 'last_name,first_name,middle_name,passport_encrypted,date_of_birth,phone,email');


--
-- Name: bench_flights_trg trg_bench_arrival; Type: TRIGGER; Schema: stg; Owner: postgres
--

CREATE TRIGGER trg_bench_arrival BEFORE INSERT OR UPDATE ON stg.bench_flights_trg FOR EACH ROW EXECUTE FUNCTION stg.fn_bench_check();


--
-- Name: aircraft_maintenance aircraft_maintenance_aircraft_id_fkey; Type: FK CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.aircraft_maintenance
    ADD CONSTRAINT aircraft_maintenance_aircraft_id_fkey FOREIGN KEY (aircraft_id) REFERENCES app.aircraft(aircraft_id);


--
-- Name: aircraft_maintenance aircraft_maintenance_segment_id_fkey; Type: FK CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.aircraft_maintenance
    ADD CONSTRAINT aircraft_maintenance_segment_id_fkey FOREIGN KEY (segment_id) REFERENCES ref.segment(segment_id);


--
-- Name: aircraft aircraft_model_id_fkey; Type: FK CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.aircraft
    ADD CONSTRAINT aircraft_model_id_fkey FOREIGN KEY (model_id) REFERENCES ref.aircraft_models(model_id);


--
-- Name: aircraft aircraft_segment_id_fkey; Type: FK CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.aircraft
    ADD CONSTRAINT aircraft_segment_id_fkey FOREIGN KEY (segment_id) REFERENCES ref.segment(segment_id);


--
-- Name: bookings bookings_flight_id_fkey; Type: FK CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.bookings
    ADD CONSTRAINT bookings_flight_id_fkey FOREIGN KEY (flight_id) REFERENCES app.flights(flight_id);


--
-- Name: bookings bookings_passenger_id_fkey; Type: FK CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.bookings
    ADD CONSTRAINT bookings_passenger_id_fkey FOREIGN KEY (passenger_id) REFERENCES app.passengers(passenger_id);


--
-- Name: bookings bookings_segment_id_fkey; Type: FK CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.bookings
    ADD CONSTRAINT bookings_segment_id_fkey FOREIGN KEY (segment_id) REFERENCES ref.segment(segment_id);


--
-- Name: crew_members crew_members_segment_id_fkey; Type: FK CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.crew_members
    ADD CONSTRAINT crew_members_segment_id_fkey FOREIGN KEY (segment_id) REFERENCES ref.segment(segment_id);


--
-- Name: bookings fk_bookings_flight_seg; Type: FK CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.bookings
    ADD CONSTRAINT fk_bookings_flight_seg FOREIGN KEY (segment_id, flight_id) REFERENCES app.flights(segment_id, flight_id);


--
-- Name: bookings fk_bookings_passenger_seg; Type: FK CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.bookings
    ADD CONSTRAINT fk_bookings_passenger_seg FOREIGN KEY (segment_id, passenger_id) REFERENCES app.passengers(segment_id, passenger_id);


--
-- Name: flight_crew fk_flight_crew_crew_seg; Type: FK CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.flight_crew
    ADD CONSTRAINT fk_flight_crew_crew_seg FOREIGN KEY (segment_id, crew_id) REFERENCES app.crew_members(segment_id, crew_id);


--
-- Name: flight_crew fk_flight_crew_flight_seg; Type: FK CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.flight_crew
    ADD CONSTRAINT fk_flight_crew_flight_seg FOREIGN KEY (segment_id, flight_id) REFERENCES app.flights(segment_id, flight_id);


--
-- Name: flights fk_flights_aircraft_seg; Type: FK CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.flights
    ADD CONSTRAINT fk_flights_aircraft_seg FOREIGN KEY (segment_id, aircraft_id) REFERENCES app.aircraft(segment_id, aircraft_id);


--
-- Name: aircraft_maintenance fk_maintenance_aircraft_seg; Type: FK CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.aircraft_maintenance
    ADD CONSTRAINT fk_maintenance_aircraft_seg FOREIGN KEY (segment_id, aircraft_id) REFERENCES app.aircraft(segment_id, aircraft_id);


--
-- Name: flight_crew flight_crew_crew_id_fkey; Type: FK CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.flight_crew
    ADD CONSTRAINT flight_crew_crew_id_fkey FOREIGN KEY (crew_id) REFERENCES app.crew_members(crew_id);


--
-- Name: flight_crew flight_crew_flight_id_fkey; Type: FK CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.flight_crew
    ADD CONSTRAINT flight_crew_flight_id_fkey FOREIGN KEY (flight_id) REFERENCES app.flights(flight_id);


--
-- Name: flight_crew flight_crew_segment_id_fkey; Type: FK CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.flight_crew
    ADD CONSTRAINT flight_crew_segment_id_fkey FOREIGN KEY (segment_id) REFERENCES ref.segment(segment_id);


--
-- Name: flights flights_aircraft_id_fkey; Type: FK CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.flights
    ADD CONSTRAINT flights_aircraft_id_fkey FOREIGN KEY (aircraft_id) REFERENCES app.aircraft(aircraft_id);


--
-- Name: flights flights_arrival_airport_id_fkey; Type: FK CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.flights
    ADD CONSTRAINT flights_arrival_airport_id_fkey FOREIGN KEY (arrival_airport_id) REFERENCES ref.airports(airport_id);


--
-- Name: flights flights_departure_airport_id_fkey; Type: FK CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.flights
    ADD CONSTRAINT flights_departure_airport_id_fkey FOREIGN KEY (departure_airport_id) REFERENCES ref.airports(airport_id);


--
-- Name: flights flights_segment_id_fkey; Type: FK CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.flights
    ADD CONSTRAINT flights_segment_id_fkey FOREIGN KEY (segment_id) REFERENCES ref.segment(segment_id);


--
-- Name: passengers passengers_segment_id_fkey; Type: FK CONSTRAINT; Schema: app; Owner: postgres
--

ALTER TABLE ONLY app.passengers
    ADD CONSTRAINT passengers_segment_id_fkey FOREIGN KEY (segment_id) REFERENCES ref.segment(segment_id);


--
-- Name: perf_records perf_records_segment_id_fkey; Type: FK CONSTRAINT; Schema: app; Owner: app_owner
--

ALTER TABLE ONLY app.perf_records
    ADD CONSTRAINT perf_records_segment_id_fkey FOREIGN KEY (segment_id) REFERENCES ref.segment(segment_id);


--
-- Name: segment_access segment_access_segment_id_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: postgres
--

ALTER TABLE ONLY ref.segment_access
    ADD CONSTRAINT segment_access_segment_id_fkey FOREIGN KEY (segment_id) REFERENCES ref.segment(segment_id);


--
-- Name: aircraft; Type: ROW SECURITY; Schema: app; Owner: postgres
--

ALTER TABLE app.aircraft ENABLE ROW LEVEL SECURITY;

--
-- Name: aircraft_maintenance; Type: ROW SECURITY; Schema: app; Owner: postgres
--

ALTER TABLE app.aircraft_maintenance ENABLE ROW LEVEL SECURITY;

--
-- Name: bookings; Type: ROW SECURITY; Schema: app; Owner: postgres
--

ALTER TABLE app.bookings ENABLE ROW LEVEL SECURITY;

--
-- Name: crew_members; Type: ROW SECURITY; Schema: app; Owner: postgres
--

ALTER TABLE app.crew_members ENABLE ROW LEVEL SECURITY;

--
-- Name: flight_crew; Type: ROW SECURITY; Schema: app; Owner: postgres
--

ALTER TABLE app.flight_crew ENABLE ROW LEVEL SECURITY;

--
-- Name: flights; Type: ROW SECURITY; Schema: app; Owner: postgres
--

ALTER TABLE app.flights ENABLE ROW LEVEL SECURITY;

--
-- Name: aircraft lr3_auditor_select; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_auditor_select ON app.aircraft FOR SELECT TO auditor USING ((CURRENT_USER = 'auditor'::name));


--
-- Name: aircraft_maintenance lr3_auditor_select; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_auditor_select ON app.aircraft_maintenance FOR SELECT TO auditor USING ((CURRENT_USER = 'auditor'::name));


--
-- Name: bookings lr3_auditor_select; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_auditor_select ON app.bookings FOR SELECT TO auditor USING ((CURRENT_USER = 'auditor'::name));


--
-- Name: crew_members lr3_auditor_select; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_auditor_select ON app.crew_members FOR SELECT TO auditor USING ((CURRENT_USER = 'auditor'::name));


--
-- Name: flight_crew lr3_auditor_select; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_auditor_select ON app.flight_crew FOR SELECT TO auditor USING ((CURRENT_USER = 'auditor'::name));


--
-- Name: flights lr3_auditor_select; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_auditor_select ON app.flights FOR SELECT TO auditor USING ((CURRENT_USER = 'auditor'::name));


--
-- Name: passengers lr3_auditor_select; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_auditor_select ON app.passengers FOR SELECT TO auditor USING ((CURRENT_USER = 'auditor'::name));


--
-- Name: aircraft lr3_delete; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_delete ON app.aircraft FOR DELETE TO app_owner, dml_admin USING (app.can_access_segment(segment_id));


--
-- Name: aircraft_maintenance lr3_delete; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_delete ON app.aircraft_maintenance FOR DELETE TO app_owner, dml_admin USING (app.can_access_segment(segment_id));


--
-- Name: bookings lr3_delete; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_delete ON app.bookings FOR DELETE TO app_owner, dml_admin USING (app.can_access_segment(segment_id));


--
-- Name: crew_members lr3_delete; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_delete ON app.crew_members FOR DELETE TO app_owner, dml_admin USING (app.can_access_segment(segment_id));


--
-- Name: flight_crew lr3_delete; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_delete ON app.flight_crew FOR DELETE TO app_owner, dml_admin USING (app.can_access_segment(segment_id));


--
-- Name: flights lr3_delete; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_delete ON app.flights FOR DELETE TO app_owner, dml_admin USING (app.can_access_segment(segment_id));


--
-- Name: passengers lr3_delete; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_delete ON app.passengers FOR DELETE TO app_owner, dml_admin USING (app.can_access_segment(segment_id));


--
-- Name: aircraft lr3_insert; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_insert ON app.aircraft FOR INSERT TO app_writer, app_owner, dml_admin WITH CHECK (app.can_access_segment(segment_id));


--
-- Name: aircraft_maintenance lr3_insert; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_insert ON app.aircraft_maintenance FOR INSERT TO app_writer, app_owner, dml_admin WITH CHECK (app.can_access_segment(segment_id));


--
-- Name: bookings lr3_insert; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_insert ON app.bookings FOR INSERT TO app_writer, app_owner, dml_admin WITH CHECK (app.can_access_segment(segment_id));


--
-- Name: crew_members lr3_insert; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_insert ON app.crew_members FOR INSERT TO app_writer, app_owner, dml_admin WITH CHECK (app.can_access_segment(segment_id));


--
-- Name: flight_crew lr3_insert; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_insert ON app.flight_crew FOR INSERT TO app_writer, app_owner, dml_admin WITH CHECK (app.can_access_segment(segment_id));


--
-- Name: flights lr3_insert; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_insert ON app.flights FOR INSERT TO app_writer, app_owner, dml_admin WITH CHECK (app.can_access_segment(segment_id));


--
-- Name: passengers lr3_insert; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_insert ON app.passengers FOR INSERT TO app_writer, app_owner, dml_admin WITH CHECK (app.can_access_segment(segment_id));


--
-- Name: aircraft lr3_select; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_select ON app.aircraft FOR SELECT TO app_reader, app_writer, app_owner, dml_admin USING (app.can_access_segment(segment_id));


--
-- Name: aircraft_maintenance lr3_select; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_select ON app.aircraft_maintenance FOR SELECT TO app_reader, app_writer, app_owner, dml_admin USING (app.can_access_segment(segment_id));


--
-- Name: bookings lr3_select; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_select ON app.bookings FOR SELECT TO app_reader, app_writer, app_owner, dml_admin USING (app.can_access_segment(segment_id));


--
-- Name: crew_members lr3_select; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_select ON app.crew_members FOR SELECT TO app_reader, app_writer, app_owner, dml_admin USING (app.can_access_segment(segment_id));


--
-- Name: flight_crew lr3_select; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_select ON app.flight_crew FOR SELECT TO app_reader, app_writer, app_owner, dml_admin USING (app.can_access_segment(segment_id));


--
-- Name: flights lr3_select; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_select ON app.flights FOR SELECT TO app_reader, app_writer, app_owner, dml_admin USING (app.can_access_segment(segment_id));


--
-- Name: passengers lr3_select; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_select ON app.passengers FOR SELECT TO app_reader, app_writer, app_owner, dml_admin USING (app.can_access_segment(segment_id));


--
-- Name: aircraft lr3_update; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_update ON app.aircraft FOR UPDATE TO app_writer, app_owner, dml_admin USING (app.can_access_segment(segment_id)) WITH CHECK (app.can_access_segment(segment_id));


--
-- Name: aircraft_maintenance lr3_update; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_update ON app.aircraft_maintenance FOR UPDATE TO app_writer, app_owner, dml_admin USING (app.can_access_segment(segment_id)) WITH CHECK (app.can_access_segment(segment_id));


--
-- Name: bookings lr3_update; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_update ON app.bookings FOR UPDATE TO app_writer, app_owner, dml_admin USING (app.can_access_segment(segment_id)) WITH CHECK (app.can_access_segment(segment_id));


--
-- Name: crew_members lr3_update; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_update ON app.crew_members FOR UPDATE TO app_writer, app_owner, dml_admin USING (app.can_access_segment(segment_id)) WITH CHECK (app.can_access_segment(segment_id));


--
-- Name: flight_crew lr3_update; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_update ON app.flight_crew FOR UPDATE TO app_writer, app_owner, dml_admin USING (app.can_access_segment(segment_id)) WITH CHECK (app.can_access_segment(segment_id));


--
-- Name: flights lr3_update; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_update ON app.flights FOR UPDATE TO app_writer, app_owner, dml_admin USING (app.can_access_segment(segment_id)) WITH CHECK (app.can_access_segment(segment_id));


--
-- Name: passengers lr3_update; Type: POLICY; Schema: app; Owner: postgres
--

CREATE POLICY lr3_update ON app.passengers FOR UPDATE TO app_writer, app_owner, dml_admin USING (app.can_access_segment(segment_id)) WITH CHECK (app.can_access_segment(segment_id));


--
-- Name: passengers; Type: ROW SECURITY; Schema: app; Owner: postgres
--

ALTER TABLE app.passengers ENABLE ROW LEVEL SECURITY;

--
-- Name: perf_records perf_auditor_select; Type: POLICY; Schema: app; Owner: app_owner
--

CREATE POLICY perf_auditor_select ON app.perf_records FOR SELECT TO auditor USING ((CURRENT_USER = 'auditor'::name));


--
-- Name: perf_records; Type: ROW SECURITY; Schema: app; Owner: app_owner
--

ALTER TABLE app.perf_records ENABLE ROW LEVEL SECURITY;

--
-- Name: perf_records perf_select; Type: POLICY; Schema: app; Owner: app_owner
--

CREATE POLICY perf_select ON app.perf_records FOR SELECT TO app_reader, app_writer, app_owner, dml_admin USING (app.can_access_segment(segment_id));


--
-- Name: SCHEMA app; Type: ACL; Schema: -; Owner: postgres
--

GRANT USAGE ON SCHEMA app TO app_reader;
GRANT USAGE ON SCHEMA app TO app_writer;
GRANT USAGE ON SCHEMA app TO app_owner;
GRANT ALL ON SCHEMA app TO ddl_admin;
GRANT USAGE ON SCHEMA app TO dml_admin;
GRANT USAGE ON SCHEMA app TO auditor;
GRANT USAGE ON SCHEMA app TO app_analyst;
GRANT USAGE ON SCHEMA app TO security_admin;
GRANT USAGE ON SCHEMA app TO definer_owner;


--
-- Name: SCHEMA audit; Type: ACL; Schema: -; Owner: postgres
--

GRANT USAGE ON SCHEMA audit TO auditor;
GRANT USAGE ON SCHEMA audit TO app_owner;
GRANT USAGE ON SCHEMA audit TO security_admin;
GRANT USAGE ON SCHEMA audit TO definer_owner;


--
-- Name: SCHEMA pgtemp; Type: ACL; Schema: -; Owner: postgres
--

GRANT USAGE ON SCHEMA pgtemp TO app_analyst;


--
-- Name: SCHEMA public; Type: ACL; Schema: -; Owner: pg_database_owner
--

REVOKE USAGE ON SCHEMA public FROM PUBLIC;
GRANT USAGE ON SCHEMA public TO definer_owner;


--
-- Name: SCHEMA ref; Type: ACL; Schema: -; Owner: postgres
--

GRANT ALL ON SCHEMA ref TO ddl_admin;
GRANT USAGE ON SCHEMA ref TO auditor;
GRANT USAGE ON SCHEMA ref TO security_admin;
GRANT USAGE ON SCHEMA ref TO definer_owner;


--
-- Name: SCHEMA stg; Type: ACL; Schema: -; Owner: postgres
--

GRANT ALL ON SCHEMA stg TO ddl_admin;
GRANT USAGE ON SCHEMA stg TO dml_admin;


--
-- Name: FUNCTION can_access_segment(p_segment_id integer); Type: ACL; Schema: app; Owner: definer_owner
--

REVOKE ALL ON FUNCTION app.can_access_segment(p_segment_id integer) FROM PUBLIC;
GRANT ALL ON FUNCTION app.can_access_segment(p_segment_id integer) TO app_reader;
GRANT ALL ON FUNCTION app.can_access_segment(p_segment_id integer) TO app_writer;
GRANT ALL ON FUNCTION app.can_access_segment(p_segment_id integer) TO app_owner;
GRANT ALL ON FUNCTION app.can_access_segment(p_segment_id integer) TO dml_admin;
GRANT ALL ON FUNCTION app.can_access_segment(p_segment_id integer) TO app_analyst;


--
-- Name: FUNCTION create_booking(p_flight_id integer, p_passenger_id integer, p_seat text, p_price numeric); Type: ACL; Schema: app; Owner: app_owner
--

REVOKE ALL ON FUNCTION app.create_booking(p_flight_id integer, p_passenger_id integer, p_seat text, p_price numeric) FROM PUBLIC;
GRANT ALL ON FUNCTION app.create_booking(p_flight_id integer, p_passenger_id integer, p_seat text, p_price numeric) TO app_writer;


--
-- Name: FUNCTION delete_booking(p_booking_id integer); Type: ACL; Schema: app; Owner: app_owner
--

REVOKE ALL ON FUNCTION app.delete_booking(p_booking_id integer) FROM PUBLIC;
GRANT ALL ON FUNCTION app.delete_booking(p_booking_id integer) TO dml_admin;


--
-- Name: FUNCTION delete_booking_jit(p_booking_id integer); Type: ACL; Schema: app; Owner: app_owner
--

REVOKE ALL ON FUNCTION app.delete_booking_jit(p_booking_id integer) FROM PUBLIC;
GRANT ALL ON FUNCTION app.delete_booking_jit(p_booking_id integer) TO app_writer;


--
-- Name: FUNCTION fn_set_segment_from_parent(); Type: ACL; Schema: app; Owner: app_owner
--

REVOKE ALL ON FUNCTION app.fn_set_segment_from_parent() FROM PUBLIC;


--
-- Name: FUNCTION has_active_temp_privilege(p_operation text); Type: ACL; Schema: app; Owner: definer_owner
--

REVOKE ALL ON FUNCTION app.has_active_temp_privilege(p_operation text) FROM PUBLIC;
GRANT ALL ON FUNCTION app.has_active_temp_privilege(p_operation text) TO app_owner;


--
-- Name: FUNCTION register_maintenance(p_aircraft_id integer, p_type text, p_date date, p_next_due date, p_performer text, p_description text); Type: ACL; Schema: app; Owner: app_owner
--

REVOKE ALL ON FUNCTION app.register_maintenance(p_aircraft_id integer, p_type text, p_date date, p_next_due date, p_performer text, p_description text) FROM PUBLIC;
GRANT ALL ON FUNCTION app.register_maintenance(p_aircraft_id integer, p_type text, p_date date, p_next_due date, p_performer text, p_description text) TO app_writer;


--
-- Name: FUNCTION request_temp_privilege(operation_name text, duration_min integer); Type: ACL; Schema: app; Owner: definer_owner
--

REVOKE ALL ON FUNCTION app.request_temp_privilege(operation_name text, duration_min integer) FROM PUBLIC;
GRANT ALL ON FUNCTION app.request_temp_privilege(operation_name text, duration_min integer) TO app_writer;


--
-- Name: FUNCTION set_flight_status(p_flight_id integer, p_new_status text); Type: ACL; Schema: app; Owner: app_owner
--

REVOKE ALL ON FUNCTION app.set_flight_status(p_flight_id integer, p_new_status text) FROM PUBLIC;
GRANT ALL ON FUNCTION app.set_flight_status(p_flight_id integer, p_new_status text) TO app_writer;


--
-- Name: FUNCTION set_session_ctx(p_segment_id integer, p_actor_id text); Type: ACL; Schema: app; Owner: definer_owner
--

REVOKE ALL ON FUNCTION app.set_session_ctx(p_segment_id integer, p_actor_id text) FROM PUBLIC;
GRANT ALL ON FUNCTION app.set_session_ctx(p_segment_id integer, p_actor_id text) TO app_reader;
GRANT ALL ON FUNCTION app.set_session_ctx(p_segment_id integer, p_actor_id text) TO app_writer;
GRANT ALL ON FUNCTION app.set_session_ctx(p_segment_id integer, p_actor_id text) TO app_owner;
GRANT ALL ON FUNCTION app.set_session_ctx(p_segment_id integer, p_actor_id text) TO dml_admin;
GRANT ALL ON FUNCTION app.set_session_ctx(p_segment_id integer, p_actor_id text) TO app_analyst;


--
-- Name: FUNCTION backup_audit_logs(days_interval integer); Type: ACL; Schema: audit; Owner: definer_owner
--

REVOKE ALL ON FUNCTION audit.backup_audit_logs(days_interval integer) FROM PUBLIC;
GRANT ALL ON FUNCTION audit.backup_audit_logs(days_interval integer) TO security_admin;


--
-- Name: FUNCTION fn_log_changes(); Type: ACL; Schema: audit; Owner: definer_owner
--

REVOKE ALL ON FUNCTION audit.fn_log_changes() FROM PUBLIC;


--
-- Name: FUNCTION fn_on_login(); Type: ACL; Schema: audit; Owner: definer_owner
--

REVOKE ALL ON FUNCTION audit.fn_on_login() FROM PUBLIC;


--
-- Name: FUNCTION log_function_call(p_function_name text, p_input_params jsonb, p_success boolean, p_error text); Type: ACL; Schema: audit; Owner: definer_owner
--

REVOKE ALL ON FUNCTION audit.log_function_call(p_function_name text, p_input_params jsonb, p_success boolean, p_error text) FROM PUBLIC;
GRANT ALL ON FUNCTION audit.log_function_call(p_function_name text, p_input_params jsonb, p_success boolean, p_error text) TO app_owner;


--
-- Name: FUNCTION log_row_change_masked(); Type: ACL; Schema: audit; Owner: definer_owner
--

REVOKE ALL ON FUNCTION audit.log_row_change_masked() FROM PUBLIC;


--
-- Name: FUNCTION mask_jsonb(p_data jsonb, p_cols text[]); Type: ACL; Schema: audit; Owner: definer_owner
--

REVOKE ALL ON FUNCTION audit.mask_jsonb(p_data jsonb, p_cols text[]) FROM PUBLIC;


--
-- Name: FUNCTION leak(t text); Type: ACL; Schema: pgtemp; Owner: postgres
--

GRANT ALL ON FUNCTION pgtemp.leak(t text) TO app_analyst;


--
-- Name: TABLE aircraft; Type: ACL; Schema: app; Owner: postgres
--

GRANT SELECT ON TABLE app.aircraft TO app_reader;
GRANT SELECT,INSERT,UPDATE ON TABLE app.aircraft TO app_writer;
GRANT ALL ON TABLE app.aircraft TO app_owner;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE app.aircraft TO dml_admin;
GRANT SELECT ON TABLE app.aircraft TO auditor;


--
-- Name: SEQUENCE aircraft_aircraft_id_seq; Type: ACL; Schema: app; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE app.aircraft_aircraft_id_seq TO app_writer;
GRANT ALL ON SEQUENCE app.aircraft_aircraft_id_seq TO app_owner;
GRANT SELECT,USAGE ON SEQUENCE app.aircraft_aircraft_id_seq TO dml_admin;


--
-- Name: TABLE aircraft_maintenance; Type: ACL; Schema: app; Owner: postgres
--

GRANT SELECT ON TABLE app.aircraft_maintenance TO app_reader;
GRANT SELECT,INSERT,UPDATE ON TABLE app.aircraft_maintenance TO app_writer;
GRANT ALL ON TABLE app.aircraft_maintenance TO app_owner;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE app.aircraft_maintenance TO dml_admin;
GRANT SELECT ON TABLE app.aircraft_maintenance TO auditor;


--
-- Name: SEQUENCE aircraft_maintenance_maintenance_id_seq; Type: ACL; Schema: app; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE app.aircraft_maintenance_maintenance_id_seq TO app_writer;
GRANT ALL ON SEQUENCE app.aircraft_maintenance_maintenance_id_seq TO app_owner;
GRANT SELECT,USAGE ON SEQUENCE app.aircraft_maintenance_maintenance_id_seq TO dml_admin;


--
-- Name: TABLE bookings; Type: ACL; Schema: app; Owner: postgres
--

GRANT SELECT ON TABLE app.bookings TO app_reader;
GRANT SELECT,INSERT,UPDATE ON TABLE app.bookings TO app_writer;
GRANT ALL ON TABLE app.bookings TO app_owner;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE app.bookings TO dml_admin;
GRANT SELECT ON TABLE app.bookings TO auditor;


--
-- Name: SEQUENCE bookings_booking_id_seq; Type: ACL; Schema: app; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE app.bookings_booking_id_seq TO app_writer;
GRANT ALL ON SEQUENCE app.bookings_booking_id_seq TO app_owner;
GRANT SELECT,USAGE ON SEQUENCE app.bookings_booking_id_seq TO dml_admin;


--
-- Name: TABLE crew_members; Type: ACL; Schema: app; Owner: postgres
--

GRANT SELECT ON TABLE app.crew_members TO app_reader;
GRANT SELECT,INSERT,UPDATE ON TABLE app.crew_members TO app_writer;
GRANT ALL ON TABLE app.crew_members TO app_owner;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE app.crew_members TO dml_admin;
GRANT SELECT ON TABLE app.crew_members TO auditor;


--
-- Name: SEQUENCE crew_members_crew_id_seq; Type: ACL; Schema: app; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE app.crew_members_crew_id_seq TO app_writer;
GRANT ALL ON SEQUENCE app.crew_members_crew_id_seq TO app_owner;
GRANT SELECT,USAGE ON SEQUENCE app.crew_members_crew_id_seq TO dml_admin;


--
-- Name: TABLE flight_crew; Type: ACL; Schema: app; Owner: postgres
--

GRANT SELECT ON TABLE app.flight_crew TO app_reader;
GRANT SELECT,INSERT,UPDATE ON TABLE app.flight_crew TO app_writer;
GRANT ALL ON TABLE app.flight_crew TO app_owner;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE app.flight_crew TO dml_admin;
GRANT SELECT ON TABLE app.flight_crew TO auditor;


--
-- Name: TABLE flights; Type: ACL; Schema: app; Owner: postgres
--

GRANT SELECT ON TABLE app.flights TO app_reader;
GRANT SELECT,INSERT,UPDATE ON TABLE app.flights TO app_writer;
GRANT ALL ON TABLE app.flights TO app_owner;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE app.flights TO dml_admin;
GRANT SELECT ON TABLE app.flights TO auditor;


--
-- Name: SEQUENCE flights_flight_id_seq; Type: ACL; Schema: app; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE app.flights_flight_id_seq TO app_writer;
GRANT ALL ON SEQUENCE app.flights_flight_id_seq TO app_owner;
GRANT SELECT,USAGE ON SEQUENCE app.flights_flight_id_seq TO dml_admin;


--
-- Name: TABLE passengers; Type: ACL; Schema: app; Owner: postgres
--

GRANT SELECT ON TABLE app.passengers TO app_reader;
GRANT SELECT,INSERT,UPDATE ON TABLE app.passengers TO app_writer;
GRANT ALL ON TABLE app.passengers TO app_owner;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE app.passengers TO dml_admin;
GRANT SELECT ON TABLE app.passengers TO auditor;


--
-- Name: SEQUENCE passengers_passenger_id_seq; Type: ACL; Schema: app; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE app.passengers_passenger_id_seq TO app_writer;
GRANT ALL ON SEQUENCE app.passengers_passenger_id_seq TO app_owner;
GRANT SELECT,USAGE ON SEQUENCE app.passengers_passenger_id_seq TO dml_admin;


--
-- Name: TABLE perf_records; Type: ACL; Schema: app; Owner: app_owner
--

GRANT SELECT ON TABLE app.perf_records TO app_reader;
GRANT SELECT,INSERT,UPDATE ON TABLE app.perf_records TO app_writer;
GRANT SELECT ON TABLE app.perf_records TO auditor;


--
-- Name: TABLE v_bookings_stats; Type: ACL; Schema: app; Owner: app_owner
--

GRANT SELECT ON TABLE app.v_bookings_stats TO app_reader;
GRANT SELECT,INSERT,UPDATE ON TABLE app.v_bookings_stats TO app_writer;
GRANT SELECT ON TABLE app.v_bookings_stats TO auditor;
GRANT SELECT ON TABLE app.v_bookings_stats TO app_analyst;


--
-- Name: TABLE v_bookings_work; Type: ACL; Schema: app; Owner: app_owner
--

GRANT SELECT ON TABLE app.v_bookings_work TO app_reader;
GRANT SELECT,INSERT,UPDATE ON TABLE app.v_bookings_work TO app_writer;
GRANT SELECT ON TABLE app.v_bookings_work TO auditor;


--
-- Name: TABLE data_changes; Type: ACL; Schema: audit; Owner: postgres
--

GRANT SELECT ON TABLE audit.data_changes TO auditor;
GRANT SELECT,INSERT ON TABLE audit.data_changes TO definer_owner;


--
-- Name: SEQUENCE data_changes_change_id_seq; Type: ACL; Schema: audit; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE audit.data_changes_change_id_seq TO definer_owner;


--
-- Name: TABLE function_calls; Type: ACL; Schema: audit; Owner: postgres
--

GRANT SELECT ON TABLE audit.function_calls TO auditor;
GRANT SELECT,INSERT ON TABLE audit.function_calls TO definer_owner;


--
-- Name: SEQUENCE function_calls_call_id_seq; Type: ACL; Schema: audit; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE audit.function_calls_call_id_seq TO definer_owner;


--
-- Name: TABLE login_log; Type: ACL; Schema: audit; Owner: postgres
--

GRANT SELECT ON TABLE audit.login_log TO auditor;
GRANT SELECT,INSERT ON TABLE audit.login_log TO definer_owner;


--
-- Name: SEQUENCE login_log_log_id_seq; Type: ACL; Schema: audit; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE audit.login_log_log_id_seq TO definer_owner;


--
-- Name: TABLE row_change_log; Type: ACL; Schema: audit; Owner: postgres
--

GRANT SELECT ON TABLE audit.row_change_log TO auditor;
GRANT SELECT,INSERT,DELETE ON TABLE audit.row_change_log TO definer_owner;


--
-- Name: TABLE row_change_log_archive; Type: ACL; Schema: audit; Owner: postgres
--

GRANT SELECT ON TABLE audit.row_change_log_archive TO auditor;
GRANT SELECT,INSERT ON TABLE audit.row_change_log_archive TO definer_owner;


--
-- Name: SEQUENCE row_change_log_audit_id_seq; Type: ACL; Schema: audit; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE audit.row_change_log_audit_id_seq TO definer_owner;


--
-- Name: TABLE temp_access_log; Type: ACL; Schema: audit; Owner: postgres
--

GRANT SELECT ON TABLE audit.temp_access_log TO auditor;
GRANT SELECT,INSERT ON TABLE audit.temp_access_log TO definer_owner;


--
-- Name: SEQUENCE temp_access_log_request_id_seq; Type: ACL; Schema: audit; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE audit.temp_access_log_request_id_seq TO definer_owner;


--
-- Name: TABLE aircraft_models; Type: ACL; Schema: ref; Owner: postgres
--

GRANT SELECT ON TABLE ref.aircraft_models TO auditor;


--
-- Name: TABLE airports; Type: ACL; Schema: ref; Owner: postgres
--

GRANT SELECT ON TABLE ref.airports TO auditor;


--
-- Name: TABLE segment; Type: ACL; Schema: ref; Owner: postgres
--

GRANT SELECT ON TABLE ref.segment TO auditor;


--
-- Name: TABLE segment_access; Type: ACL; Schema: ref; Owner: postgres
--

GRANT SELECT ON TABLE ref.segment_access TO definer_owner;


--
-- Name: TABLE temp_operation_policy; Type: ACL; Schema: ref; Owner: postgres
--

GRANT SELECT ON TABLE ref.temp_operation_policy TO definer_owner;


--
-- Name: TABLE bench_flights; Type: ACL; Schema: stg; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE stg.bench_flights TO dml_admin;


--
-- Name: SEQUENCE bench_flights_bench_id_seq; Type: ACL; Schema: stg; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE stg.bench_flights_bench_id_seq TO dml_admin;


--
-- Name: TABLE bench_flights_trg; Type: ACL; Schema: stg; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE stg.bench_flights_trg TO dml_admin;


--
-- Name: SEQUENCE bench_flights_trg_bench_id_seq; Type: ACL; Schema: stg; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE stg.bench_flights_trg_bench_id_seq TO dml_admin;


--
-- Name: TABLE bench_results; Type: ACL; Schema: stg; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE stg.bench_results TO dml_admin;


--
-- Name: SEQUENCE bench_results_run_id_seq; Type: ACL; Schema: stg; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE stg.bench_results_run_id_seq TO dml_admin;


--
-- Name: TABLE flights_import; Type: ACL; Schema: stg; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE stg.flights_import TO dml_admin;


--
-- Name: SEQUENCE flights_import_import_id_seq; Type: ACL; Schema: stg; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE stg.flights_import_import_id_seq TO dml_admin;


--
-- Name: DEFAULT PRIVILEGES FOR TABLES; Type: DEFAULT ACL; Schema: app; Owner: postgres
--

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA app GRANT SELECT ON TABLES TO app_reader;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA app GRANT SELECT,INSERT,UPDATE ON TABLES TO app_writer;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA app GRANT ALL ON TABLES TO app_owner;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA app GRANT SELECT ON TABLES TO auditor;


--
-- Name: DEFAULT PRIVILEGES FOR TABLES; Type: DEFAULT ACL; Schema: audit; Owner: postgres
--

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA audit GRANT SELECT ON TABLES TO auditor;


--
-- Name: DEFAULT PRIVILEGES FOR SEQUENCES; Type: DEFAULT ACL; Schema: stg; Owner: postgres
--

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA stg GRANT SELECT,USAGE ON SEQUENCES TO dml_admin;


--
-- Name: DEFAULT PRIVILEGES FOR TABLES; Type: DEFAULT ACL; Schema: stg; Owner: postgres
--

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA stg GRANT SELECT,INSERT,DELETE,UPDATE ON TABLES TO dml_admin;


--
-- Name: trg_login_log; Type: EVENT TRIGGER; Schema: -; Owner: postgres
--

CREATE EVENT TRIGGER trg_login_log ON login
   EXECUTE FUNCTION audit.fn_on_login();


ALTER EVENT TRIGGER trg_login_log OWNER TO postgres;

--
-- PostgreSQL database dump complete
--

-- ============================================================
-- 4. Тестовые данные (справочники, app, журнал доступа к сегментам, JIT-политика)
-- ============================================================

SET search_path TO public;
SET row_security = off;

--
-- PostgreSQL database dump
--



SET row_security = off;

--
-- Data for Name: aircraft_models; Type: TABLE DATA; Schema: ref; Owner: postgres
--

INSERT INTO ref.aircraft_models (model_id, manufacturer, model_name, capacity) VALUES (1, 'Airbus', 'A320', 180);
INSERT INTO ref.aircraft_models (model_id, manufacturer, model_name, capacity) VALUES (2, 'Airbus', 'A321', 220);
INSERT INTO ref.aircraft_models (model_id, manufacturer, model_name, capacity) VALUES (3, 'Boeing', '737-800', 189);
INSERT INTO ref.aircraft_models (model_id, manufacturer, model_name, capacity) VALUES (4, 'Boeing', '777-300', 396);
INSERT INTO ref.aircraft_models (model_id, manufacturer, model_name, capacity) VALUES (5, 'Sukhoi', 'Superjet 100', 108);
INSERT INTO ref.aircraft_models (model_id, manufacturer, model_name, capacity) VALUES (6, 'Embraer', 'E190', 114);


--
-- Data for Name: segment; Type: TABLE DATA; Schema: ref; Owner: postgres
--

INSERT INTO ref.segment (segment_id, code, name) VALUES (1, 'SU', 'Авиакомпания SU');
INSERT INTO ref.segment (segment_id, code, name) VALUES (2, 'S7', 'Авиакомпания S7');


--
-- Data for Name: aircraft; Type: TABLE DATA; Schema: app; Owner: postgres
--

INSERT INTO app.aircraft (aircraft_id, tail_number, model_id, manufacture_year, status, segment_id) VALUES (1, 'RA-73001', 1, 2015, 'active', 1);
INSERT INTO app.aircraft (aircraft_id, tail_number, model_id, manufacture_year, status, segment_id) VALUES (2, 'RA-73002', 1, 2017, 'active', 2);
INSERT INTO app.aircraft (aircraft_id, tail_number, model_id, manufacture_year, status, segment_id) VALUES (3, 'RA-73015', 2, 2019, 'active', 1);
INSERT INTO app.aircraft (aircraft_id, tail_number, model_id, manufacture_year, status, segment_id) VALUES (4, 'RA-89001', 5, 2018, 'active', 2);
INSERT INTO app.aircraft (aircraft_id, tail_number, model_id, manufacture_year, status, segment_id) VALUES (5, 'RA-89002', 5, 2020, 'maintenance', 1);
INSERT INTO app.aircraft (aircraft_id, tail_number, model_id, manufacture_year, status, segment_id) VALUES (6, 'RA-96500', 4, 2012, 'active', 1);
INSERT INTO app.aircraft (aircraft_id, tail_number, model_id, manufacture_year, status, segment_id) VALUES (7, 'RA-73501', 3, 2016, 'active', 2);
INSERT INTO app.aircraft (aircraft_id, tail_number, model_id, manufacture_year, status, segment_id) VALUES (8, 'RA-89777', 6, 2021, 'active', 1);
INSERT INTO app.aircraft (aircraft_id, tail_number, model_id, manufacture_year, status, segment_id) VALUES (9, 'RA-96501', 4, 2010, 'decommissioned', 1);
INSERT INTO app.aircraft (aircraft_id, tail_number, model_id, manufacture_year, status, segment_id) VALUES (10, 'RA-73777', 1, 2022, 'active', 2);


--
-- Data for Name: aircraft_maintenance; Type: TABLE DATA; Schema: app; Owner: postgres
--

INSERT INTO app.aircraft_maintenance (maintenance_id, aircraft_id, maintenance_date, maintenance_type, description, next_due_date, performed_by, segment_id) VALUES (10, 1, '2026-09-15', 'repair', 'Устранение течи гидравлики', '2026-10-15', 'Кузнецов А.А.', 1);
INSERT INTO app.aircraft_maintenance (maintenance_id, aircraft_id, maintenance_date, maintenance_type, description, next_due_date, performed_by, segment_id) VALUES (1, 1, '2026-06-01', 'scheduled', 'Плановое ТО-1', '2026-12-01', 'Иванов И.И.', 1);
INSERT INTO app.aircraft_maintenance (maintenance_id, aircraft_id, maintenance_date, maintenance_type, description, next_due_date, performed_by, segment_id) VALUES (3, 3, '2026-08-01', 'scheduled', 'Плановое ТО-2', '2027-02-01', 'Сидоров С.С.', 1);
INSERT INTO app.aircraft_maintenance (maintenance_id, aircraft_id, maintenance_date, maintenance_type, description, next_due_date, performed_by, segment_id) VALUES (4, 4, '2026-05-20', 'unscheduled', 'Замена шасси', NULL, 'Кузнецов А.А.', 2);
INSERT INTO app.aircraft_maintenance (maintenance_id, aircraft_id, maintenance_date, maintenance_type, description, next_due_date, performed_by, segment_id) VALUES (5, 5, '2026-09-01', 'repair', 'Ремонт после инцидента', '2026-10-01', 'Смирнов В.В.', 1);
INSERT INTO app.aircraft_maintenance (maintenance_id, aircraft_id, maintenance_date, maintenance_type, description, next_due_date, performed_by, segment_id) VALUES (6, 6, '2026-04-10', 'scheduled', 'Плановое ТО-1', '2026-10-10', 'Иванов И.И.', 1);
INSERT INTO app.aircraft_maintenance (maintenance_id, aircraft_id, maintenance_date, maintenance_type, description, next_due_date, performed_by, segment_id) VALUES (7, 7, '2026-08-20', 'inspection', 'Годовой осмотр', '2027-08-20', 'Петров П.П.', 2);
INSERT INTO app.aircraft_maintenance (maintenance_id, aircraft_id, maintenance_date, maintenance_type, description, next_due_date, performed_by, segment_id) VALUES (8, 9, '2025-12-01', 'unscheduled', 'Списание, финальный осмотр', NULL, 'Комиссия', 1);
INSERT INTO app.aircraft_maintenance (maintenance_id, aircraft_id, maintenance_date, maintenance_type, description, next_due_date, performed_by, segment_id) VALUES (9, 10, '2026-09-10', 'scheduled', 'Первое плановое ТО', '2027-03-10', 'Сидоров С.С.', 2);


--
-- Data for Name: airports; Type: TABLE DATA; Schema: ref; Owner: postgres
--

INSERT INTO ref.airports (airport_id, iata_code, name, city, country) VALUES (1, 'OVB', 'Толмачёво', 'Новосибирск', 'Россия');
INSERT INTO ref.airports (airport_id, iata_code, name, city, country) VALUES (2, 'SVO', 'Шереметьево', 'Москва', 'Россия');
INSERT INTO ref.airports (airport_id, iata_code, name, city, country) VALUES (3, 'LED', 'Пулково', 'Санкт-Петербург', 'Россия');
INSERT INTO ref.airports (airport_id, iata_code, name, city, country) VALUES (4, 'AER', 'Сочи', 'Сочи', 'Россия');
INSERT INTO ref.airports (airport_id, iata_code, name, city, country) VALUES (5, 'KJA', 'Емельяново', 'Красноярск', 'Россия');
INSERT INTO ref.airports (airport_id, iata_code, name, city, country) VALUES (6, 'VVO', 'Кневичи', 'Владивосток', 'Россия');
INSERT INTO ref.airports (airport_id, iata_code, name, city, country) VALUES (7, 'IST', 'Istanbul Airport', 'Стамбул', 'Турция');
INSERT INTO ref.airports (airport_id, iata_code, name, city, country) VALUES (8, 'DXB', 'Dubai International', 'Дубай', 'ОАЭ');
INSERT INTO ref.airports (airport_id, iata_code, name, city, country) VALUES (9, 'BKK', 'Suvarnabhumi', 'Бангкок', 'Таиланд');
INSERT INTO ref.airports (airport_id, iata_code, name, city, country) VALUES (10, 'PEK', 'Beijing Capital', 'Пекин', 'Китай');


--
-- Data for Name: flights; Type: TABLE DATA; Schema: app; Owner: postgres
--

INSERT INTO app.flights (flight_id, flight_number, departure_airport_id, arrival_airport_id, aircraft_id, departure_time, arrival_time, status, segment_id) VALUES (3, 'S71010', 1, 3, 2, '2026-10-02 09:30:00', '2026-10-02 13:00:00', 'scheduled', 2);
INSERT INTO app.flights (flight_id, flight_number, departure_airport_id, arrival_airport_id, aircraft_id, departure_time, arrival_time, status, segment_id) VALUES (5, 'SU2005', 1, 4, 3, '2026-10-03 06:00:00', '2026-10-03 10:30:00', 'scheduled', 1);
INSERT INTO app.flights (flight_id, flight_number, departure_airport_id, arrival_airport_id, aircraft_id, departure_time, arrival_time, status, segment_id) VALUES (7, 'SU3020', 2, 7, 6, '2026-10-04 22:00:00', '2026-10-05 02:30:00', 'scheduled', 1);
INSERT INTO app.flights (flight_id, flight_number, departure_airport_id, arrival_airport_id, aircraft_id, departure_time, arrival_time, status, segment_id) VALUES (8, 'SU3021', 7, 2, 6, '2026-10-05 04:00:00', '2026-10-05 08:30:00', 'scheduled', 1);
INSERT INTO app.flights (flight_id, flight_number, departure_airport_id, arrival_airport_id, aircraft_id, departure_time, arrival_time, status, segment_id) VALUES (9, 'S75001', 1, 5, 4, '2026-10-06 07:00:00', '2026-10-06 09:30:00', 'boarding', 2);
INSERT INTO app.flights (flight_id, flight_number, departure_airport_id, arrival_airport_id, aircraft_id, departure_time, arrival_time, status, segment_id) VALUES (10, 'SU4010', 2, 8, 8, '2026-10-07 23:00:00', '2026-10-08 06:00:00', 'scheduled', 1);
INSERT INTO app.flights (flight_id, flight_number, departure_airport_id, arrival_airport_id, aircraft_id, departure_time, arrival_time, status, segment_id) VALUES (1, 'SU1001', 1, 2, 1, '2026-10-01 08:00:00', '2026-10-01 12:00:00', 'scheduled', 1);
INSERT INTO app.flights (flight_id, flight_number, departure_airport_id, arrival_airport_id, aircraft_id, departure_time, arrival_time, status, segment_id) VALUES (2, 'SU1002', 2, 1, 1, '2026-10-01 14:00:00', '2026-10-01 18:00:00', 'scheduled', 1);
INSERT INTO app.flights (flight_id, flight_number, departure_airport_id, arrival_airport_id, aircraft_id, departure_time, arrival_time, status, segment_id) VALUES (4, 'S71011', 3, 1, 2, '2026-10-02 15:30:00', '2026-10-02 19:00:00', 'scheduled', 2);
INSERT INTO app.flights (flight_id, flight_number, departure_airport_id, arrival_airport_id, aircraft_id, departure_time, arrival_time, status, segment_id) VALUES (6, 'SU2006', 4, 1, 3, '2026-10-03 12:00:00', '2026-10-03 16:30:00', 'scheduled', 1);


--
-- Data for Name: passengers; Type: TABLE DATA; Schema: app; Owner: postgres
--

INSERT INTO app.passengers (passenger_id, passport_encrypted, date_of_birth, phone, email, last_name, first_name, middle_name, segment_id) VALUES (1, '\xc30d040703023d80e361858de67e71d23c0197bee463be6cbb78c17da4b254784534361d3f4dee3f1123608453307fd54c7faa51cd950f0631ad5c24b584367964d3b1998dac8f4200a6e70db8', '1990-03-12', '+79231234501', 'belov.m@mail.ru', 'Белов', 'Максим', 'Андреевич', 1);
INSERT INTO app.passengers (passenger_id, passport_encrypted, date_of_birth, phone, email, last_name, first_name, middle_name, segment_id) VALUES (2, '\xc30d04070302bb2845f93f2b049f72d23c0187cae58aa0df962d4308be77df9a59a3e4276075b19bb6d788bb32553beec957aa260b3cd6165b1cde37f7f40ce53c2cd9289bd902d762cf792425', '1985-07-25', '+79231234502', 'grishina.t@mail.ru', 'Гришина', 'Татьяна', 'Олеговна', 1);
INSERT INTO app.passengers (passenger_id, passport_encrypted, date_of_birth, phone, email, last_name, first_name, middle_name, segment_id) VALUES (3, '\xc30d0407030268073ddc53a6bd4175d23c0106c090e2a64a58ebb901a3f8db0643ed1b371100400ac9412d39f099e6e789be135ba9956c7e3c6d22cfa9e22121bd08f89d2ec3d6c371fe1bbe1d', '1998-11-02', '+79231234503', 'orlov.n@mail.ru', 'Орлов', 'Никита', 'Владимирович', 1);
INSERT INTO app.passengers (passenger_id, passport_encrypted, date_of_birth, phone, email, last_name, first_name, middle_name, segment_id) VALUES (4, '\xc30d04070302e2d8b7d8e3ddae6a78d23c019c86faa9b182b120ae508d0cade0bef31a24ddbf43d4711e2d152c45441f5aa9ce8ea608ce0b4394d61cbc72ccbb8aa62678550ab2bc25c2eb706f', '1992-01-18', '+79231234504', 'fedorova.i@mail.ru', 'Фёдорова', 'Ирина', 'Сергеевна', 1);
INSERT INTO app.passengers (passenger_id, passport_encrypted, date_of_birth, phone, email, last_name, first_name, middle_name, segment_id) VALUES (5, '\xc30d04070302e2b6f27c5d0352ad73d23c011e3ee3727cc64868562c240391354b3bfd98bcc6ef9bfdb5944187d43e367bf70bc1d2093a616f3864622afa599979c54a476f5a3ad5a7544f5449', '1988-09-30', '+79231234505', 'timofeev.r@mail.ru', 'Тимофеев', 'Роман', 'Игоревич', 1);
INSERT INTO app.passengers (passenger_id, passport_encrypted, date_of_birth, phone, email, last_name, first_name, middle_name, segment_id) VALUES (6, '\xc30d040703024517929dd99a504376d23c012142bd5109e097654665b171a603d83e2f41320aa1fc8d06e5ba69ac39560fb4b67b66964c8be30d3103a6a7780ee40d73cfbde675538ea872a552', '1995-05-14', '+79231234506', 'sokolova.d@mail.ru', 'Соколова', 'Дарья', 'Александровна', 2);
INSERT INTO app.passengers (passenger_id, passport_encrypted, date_of_birth, phone, email, last_name, first_name, middle_name, segment_id) VALUES (7, '\xc30d04070302489fb04f354cc7e362d23c0131fe1265f6d888b7fde0c9187e1ed4748f48176795a7818f95bc32bec84e52529cdbba37d96db980bce5f3283340fe30c67b45e504e0169a16637f', '2000-12-08', '+79231234507', 'medvedev.e@mail.ru', 'Медведев', 'Егор', 'Русланович', 2);
INSERT INTO app.passengers (passenger_id, passport_encrypted, date_of_birth, phone, email, last_name, first_name, middle_name, segment_id) VALUES (8, '\xc30d040703020ee050f84e28e43f61d23c01492e28385da4e5869669cd0076139e794b4ac02ba1caa62fc2caa8ab8c06ead5513a2fc01f9849a7126f4f6fd93389de517519db27a9ac32fe6b8b', '1993-04-22', '+79231234508', 'lebedeva.p@mail.ru', 'Лебедева', 'Полина', 'Викторовна', 2);
INSERT INTO app.passengers (passenger_id, passport_encrypted, date_of_birth, phone, email, last_name, first_name, middle_name, segment_id) VALUES (9, '\xc30d040703027bc9b075c822e4fb62d23c01bc8c8dba3b9add0d0061f311bef8379a30ae2b3cffad23455a286ea842ce4bb6727656ec586e9cbedd2c68c65d246327805fa84c441e72ffdc72dd', '1987-06-09', '+79231234509', 'zaharov.d@mail.ru', 'Захаров', 'Даниил', 'Олегович', 1);
INSERT INTO app.passengers (passenger_id, passport_encrypted, date_of_birth, phone, email, last_name, first_name, middle_name, segment_id) VALUES (10, '\xc30d0407030268f68483b9f4f1277ed23c0188bbe502c263b20e8a1c8bb1bb072b5d5893f1fcfd301dfd5e8a1b7d12afedf6c9b5b555961c6e2757f1a42dec173bddb05058ff1a93138abb5290', '1996-08-17', '+79231234510', 'komarova.y@mail.ru', 'Комарова', 'Юлия', 'Дмитриевна', 1);


--
-- Data for Name: bookings; Type: TABLE DATA; Schema: app; Owner: postgres
--

INSERT INTO app.bookings (booking_id, flight_id, passenger_id, seat_number, booking_status, price, booking_date, segment_id) VALUES (3, 1, 3, '14C', 'checked_in', 9200.00, '2026-09-22 17:44:58.24302', 1);
INSERT INTO app.bookings (booking_id, flight_id, passenger_id, seat_number, booking_status, price, booking_date, segment_id) VALUES (4, 2, 4, '5A', 'confirmed', 8700.00, '2026-09-22 17:44:58.24302', 1);
INSERT INTO app.bookings (booking_id, flight_id, passenger_id, seat_number, booking_status, price, booking_date, segment_id) VALUES (5, 2, 5, '5B', 'cancelled', 8700.00, '2026-09-22 17:44:58.24302', 1);
INSERT INTO app.bookings (booking_id, flight_id, passenger_id, seat_number, booking_status, price, booking_date, segment_id) VALUES (6, 3, 6, '20D', 'confirmed', 11300.00, '2026-09-22 17:44:58.24302', 2);
INSERT INTO app.bookings (booking_id, flight_id, passenger_id, seat_number, booking_status, price, booking_date, segment_id) VALUES (7, 3, 7, '20E', 'confirmed', 11300.00, '2026-09-22 17:44:58.24302', 2);
INSERT INTO app.bookings (booking_id, flight_id, passenger_id, seat_number, booking_status, price, booking_date, segment_id) VALUES (8, 4, 8, '3A', 'checked_in', 10900.00, '2026-09-22 17:44:58.24302', 2);
INSERT INTO app.bookings (booking_id, flight_id, passenger_id, seat_number, booking_status, price, booking_date, segment_id) VALUES (9, 5, 9, '7F', 'confirmed', 15200.00, '2026-09-22 17:44:58.24302', 1);
INSERT INTO app.bookings (booking_id, flight_id, passenger_id, seat_number, booking_status, price, booking_date, segment_id) VALUES (10, 5, 10, '7G', 'confirmed', 15200.00, '2026-09-22 17:44:58.24302', 1);
INSERT INTO app.bookings (booking_id, flight_id, passenger_id, seat_number, booking_status, price, booking_date, segment_id) VALUES (11, 6, 1, '15A', 'confirmed', 15400.00, '2026-09-22 17:44:58.24302', 1);
INSERT INTO app.bookings (booking_id, flight_id, passenger_id, seat_number, booking_status, price, booking_date, segment_id) VALUES (12, 7, 2, '22B', 'confirmed', 23100.00, '2026-09-22 17:44:58.24302', 1);
INSERT INTO app.bookings (booking_id, flight_id, passenger_id, seat_number, booking_status, price, booking_date, segment_id) VALUES (1, 1, 1, '12A', 'checked_in', 8500.00, '2026-09-22 17:44:58.24302', 1);
INSERT INTO app.bookings (booking_id, flight_id, passenger_id, seat_number, booking_status, price, booking_date, segment_id) VALUES (2, 1, 2, '12B', 'confirmed', 8600.00, '2026-09-22 17:44:58.24302', 1);


--
-- Data for Name: crew_members; Type: TABLE DATA; Schema: app; Owner: postgres
--

INSERT INTO app.crew_members (crew_id, "position", passport_encrypted, medical_cert_expiry, hire_date, last_name, first_name, middle_name, segment_id) VALUES (1, 'pilot', '\xc30d0407030270b42fafc785d07563d23c01c5e3a636da3f6b32f166eb1e5b92a7585bad91de8a32d319aa508c8fc3f5e529e4d4a2b4514b30a916e57b1d934440a6cc9b2be006138c04ff517c', '2027-03-15', '2015-06-01', 'Иванов', 'Сергей', 'Петрович', 1);
INSERT INTO app.crew_members (crew_id, "position", passport_encrypted, medical_cert_expiry, hire_date, last_name, first_name, middle_name, segment_id) VALUES (2, 'co-pilot', '\xc30d040703028dc0aaa909ffaa9c78d23c014249fddbe8ac1c390631a296e99e5046c112d44a7f62c0aaca0df721ff351a96dfaef6c5da71d304ad616d30e92506287a96a16ecfad077c7175b4', '2027-01-20', '2017-09-10', 'Петрова', 'Анна', 'Викторовна', 1);
INSERT INTO app.crew_members (crew_id, "position", passport_encrypted, medical_cert_expiry, hire_date, last_name, first_name, middle_name, segment_id) VALUES (3, 'navigator', '\xc30d0407030214a0ffb5c98c570373d23c018d266153d43004e6543ead69995e90d5d790963cbb9ce88f224f4722599a5dccdd144328da67e47180a15fce66277f70be9863df61f49832fbb2dd', '2026-12-05', '2018-02-14', 'Сидоров', 'Дмитрий', 'Николаевич', 1);
INSERT INTO app.crew_members (crew_id, "position", passport_encrypted, medical_cert_expiry, hire_date, last_name, first_name, middle_name, segment_id) VALUES (4, 'flight_attendant', '\xc30d040703021a667641e95e15be7ad23c01b447f9ddefdb71edfc05666eae3bdb989358f752af428f342d69094b5e89ad99d35535559b7a916bab15f9e24a73567c4b4e79df52841b68be68eb', '2027-06-30', '2019-04-22', 'Кузнецова', 'Ольга', 'Игоревна', 2);
INSERT INTO app.crew_members (crew_id, "position", passport_encrypted, medical_cert_expiry, hire_date, last_name, first_name, middle_name, segment_id) VALUES (5, 'pilot', '\xc30d040703027680b05d3c650c7d7cd23c010652ba36df7fd3982212d4774447de5d7368f733559060498628b4901905cffbdba0dd53edad964f4fb27e6d1e207c6970ef38c9508ef0c1a4dc13', '2026-11-10', '2016-08-05', 'Смирнов', 'Александр', 'Юрьевич', 2);
INSERT INTO app.crew_members (crew_id, "position", passport_encrypted, medical_cert_expiry, hire_date, last_name, first_name, middle_name, segment_id) VALUES (6, 'flight_attendant', '\xc30d040703023c671f12f9e57c8c6fd23c01c16833f2f2b297d5bb7dd7d54aa3dcf05fde171d132952a333f69a25bb4d505ae33160349528dc4969f3abd0195f9c414784f10b93de812581237e', '2027-02-28', '2020-01-15', 'Козлова', 'Мария', 'Сергеевна', 1);
INSERT INTO app.crew_members (crew_id, "position", passport_encrypted, medical_cert_expiry, hire_date, last_name, first_name, middle_name, segment_id) VALUES (7, 'co-pilot', '\xc30d0407030215dba6d3e32542a87cd23c01d238d8a7afe2676ed0ebd22971f964576c1c8585ba78b6893be16c6b26796ae859f8cc5dc7cf8e76bf053caa0a4535411a10c019c7eda64133835d', '2027-04-18', '2019-11-01', 'Новиков', 'Артём', 'Владимирович', 2);
INSERT INTO app.crew_members (crew_id, "position", passport_encrypted, medical_cert_expiry, hire_date, last_name, first_name, middle_name, segment_id) VALUES (8, 'navigator', '\xc30d040703022e9362916a7e6b4367d23c018cba036cc1328c453cca0b1fa3d10a5f79c44fc164944b62a1cd37810b9b522397118544dd9c995b3016c1e28ee98d1ea4b2125d2c793b62a69378', '2026-10-25', '2021-03-10', 'Морозова', 'Елена', 'Дмитриевна', 1);
INSERT INTO app.crew_members (crew_id, "position", passport_encrypted, medical_cert_expiry, hire_date, last_name, first_name, middle_name, segment_id) VALUES (9, 'pilot', '\xc30d040703020ab0fe41681e8ad37dd23c01ca3a067fba456bf28e96a79d39b0bbba55947fd8b1c9cc7051997ef4891571512c138dd6f814506a49e246daf94203ce626f89b97cffd30c61b5d0', '2027-05-12', '2014-07-19', 'Волков', 'Игорь', 'Олегович', 1);
INSERT INTO app.crew_members (crew_id, "position", passport_encrypted, medical_cert_expiry, hire_date, last_name, first_name, middle_name, segment_id) VALUES (10, 'flight_attendant', '\xc30d0407030244299e11598c76406dd23c012db0c2ade1e7a85179fe121ee3dfe3179132a80aee3cb3da14d6942aac4c55412fd5641116408a16c4605c9268dd83284a2ef8cac3e40699ab7598', '2027-07-01', '2022-05-30', 'Зайцева', 'Виктория', 'Андреевна', 1);


--
-- Data for Name: flight_crew; Type: TABLE DATA; Schema: app; Owner: postgres
--

INSERT INTO app.flight_crew (flight_id, crew_id, role_on_board, segment_id) VALUES (1, 1, 'captain', 1);
INSERT INTO app.flight_crew (flight_id, crew_id, role_on_board, segment_id) VALUES (1, 2, 'co-pilot', 1);
INSERT INTO app.flight_crew (flight_id, crew_id, role_on_board, segment_id) VALUES (2, 1, 'captain', 1);
INSERT INTO app.flight_crew (flight_id, crew_id, role_on_board, segment_id) VALUES (2, 2, 'co-pilot', 1);
INSERT INTO app.flight_crew (flight_id, crew_id, role_on_board, segment_id) VALUES (2, 6, 'flight_attendant', 1);
INSERT INTO app.flight_crew (flight_id, crew_id, role_on_board, segment_id) VALUES (3, 5, 'captain', 2);
INSERT INTO app.flight_crew (flight_id, crew_id, role_on_board, segment_id) VALUES (3, 7, 'co-pilot', 2);
INSERT INTO app.flight_crew (flight_id, crew_id, role_on_board, segment_id) VALUES (3, 4, 'flight_attendant', 2);
INSERT INTO app.flight_crew (flight_id, crew_id, role_on_board, segment_id) VALUES (4, 5, 'captain', 2);
INSERT INTO app.flight_crew (flight_id, crew_id, role_on_board, segment_id) VALUES (4, 7, 'co-pilot', 2);
INSERT INTO app.flight_crew (flight_id, crew_id, role_on_board, segment_id) VALUES (5, 9, 'captain', 1);
INSERT INTO app.flight_crew (flight_id, crew_id, role_on_board, segment_id) VALUES (5, 3, 'navigator', 1);
INSERT INTO app.flight_crew (flight_id, crew_id, role_on_board, segment_id) VALUES (5, 10, 'flight_attendant', 1);
INSERT INTO app.flight_crew (flight_id, crew_id, role_on_board, segment_id) VALUES (6, 9, 'captain', 1);
INSERT INTO app.flight_crew (flight_id, crew_id, role_on_board, segment_id) VALUES (6, 3, 'navigator', 1);
INSERT INTO app.flight_crew (flight_id, crew_id, role_on_board, segment_id) VALUES (7, 1, 'captain', 1);
INSERT INTO app.flight_crew (flight_id, crew_id, role_on_board, segment_id) VALUES (7, 8, 'navigator', 1);
INSERT INTO app.flight_crew (flight_id, crew_id, role_on_board, segment_id) VALUES (7, 6, 'flight_attendant', 1);
INSERT INTO app.flight_crew (flight_id, crew_id, role_on_board, segment_id) VALUES (8, 1, 'captain', 1);
INSERT INTO app.flight_crew (flight_id, crew_id, role_on_board, segment_id) VALUES (8, 8, 'navigator', 1);
INSERT INTO app.flight_crew (flight_id, crew_id, role_on_board, segment_id) VALUES (9, 5, 'captain', 2);
INSERT INTO app.flight_crew (flight_id, crew_id, role_on_board, segment_id) VALUES (9, 4, 'flight_attendant', 2);
INSERT INTO app.flight_crew (flight_id, crew_id, role_on_board, segment_id) VALUES (10, 9, 'captain', 1);
INSERT INTO app.flight_crew (flight_id, crew_id, role_on_board, segment_id) VALUES (10, 10, 'flight_attendant', 1);
INSERT INTO app.flight_crew (flight_id, crew_id, role_on_board, segment_id) VALUES (1, 10, 'flight_attendant', 1);
INSERT INTO app.flight_crew (flight_id, crew_id, role_on_board, segment_id) VALUES (10, 2, 'co-pilot', 1);


--
-- Data for Name: segment_access; Type: TABLE DATA; Schema: ref; Owner: postgres
--

INSERT INTO ref.segment_access (access_id, login_role, segment_id, actor_id) VALUES (1, 'test_reader', 1, 'test_reader');
INSERT INTO ref.segment_access (access_id, login_role, segment_id, actor_id) VALUES (2, 'test_writer', 1, 'test_writer');
INSERT INTO ref.segment_access (access_id, login_role, segment_id, actor_id) VALUES (3, 'test_reader_s7', 2, 'test_reader_s7');
INSERT INTO ref.segment_access (access_id, login_role, segment_id, actor_id) VALUES (4, 'test_writer_s7', 2, 'test_writer_s7');
INSERT INTO ref.segment_access (access_id, login_role, segment_id, actor_id) VALUES (5, 'test_owner', 1, 'test_owner');
INSERT INTO ref.segment_access (access_id, login_role, segment_id, actor_id) VALUES (6, 'test_analyst', 1, 'test_analyst');


--
-- Data for Name: temp_operation_policy; Type: TABLE DATA; Schema: ref; Owner: postgres
--

INSERT INTO ref.temp_operation_policy (role_name, operation_name, max_minutes) VALUES ('app_writer', 'delete_booking', 30);


--
-- Data for Name: flights_import; Type: TABLE DATA; Schema: stg; Owner: postgres
--

INSERT INTO stg.flights_import (import_id, flight_number, departure_iata, arrival_iata, departure_time, arrival_time, loaded_at, is_processed) VALUES (1, 'SU5001', 'OVB', 'SVO', '2026-11-10 08:00', '2026-11-10 12:00', '2026-10-08 22:26:08.2718+07', false);
INSERT INTO stg.flights_import (import_id, flight_number, departure_iata, arrival_iata, departure_time, arrival_time, loaded_at, is_processed) VALUES (2, 'SU5001', 'OVB', 'SVO', '2026-11-10 08:00', '2026-11-10 12:00', '2026-10-09 00:42:52.133235+07', false);


--
-- Name: aircraft_aircraft_id_seq; Type: SEQUENCE SET; Schema: app; Owner: postgres
--

SELECT pg_catalog.setval('app.aircraft_aircraft_id_seq', 10, true);


--
-- Name: aircraft_maintenance_maintenance_id_seq; Type: SEQUENCE SET; Schema: app; Owner: postgres
--

SELECT pg_catalog.setval('app.aircraft_maintenance_maintenance_id_seq', 13, true);


--
-- Name: bookings_booking_id_seq; Type: SEQUENCE SET; Schema: app; Owner: postgres
--

SELECT pg_catalog.setval('app.bookings_booking_id_seq', 20, true);


--
-- Name: crew_members_crew_id_seq; Type: SEQUENCE SET; Schema: app; Owner: postgres
--

SELECT pg_catalog.setval('app.crew_members_crew_id_seq', 10, true);


--
-- Name: flights_flight_id_seq; Type: SEQUENCE SET; Schema: app; Owner: postgres
--

SELECT pg_catalog.setval('app.flights_flight_id_seq', 17, true);


--
-- Name: passengers_passenger_id_seq; Type: SEQUENCE SET; Schema: app; Owner: postgres
--

SELECT pg_catalog.setval('app.passengers_passenger_id_seq', 11, true);


--
-- Name: perf_records_rec_id_seq; Type: SEQUENCE SET; Schema: app; Owner: app_owner
--



--
-- Name: aircraft_models_model_id_seq; Type: SEQUENCE SET; Schema: ref; Owner: postgres
--

SELECT pg_catalog.setval('ref.aircraft_models_model_id_seq', 6, true);


--
-- Name: airports_airport_id_seq; Type: SEQUENCE SET; Schema: ref; Owner: postgres
--

SELECT pg_catalog.setval('ref.airports_airport_id_seq', 10, true);


--
-- Name: segment_access_access_id_seq; Type: SEQUENCE SET; Schema: ref; Owner: postgres
--

SELECT pg_catalog.setval('ref.segment_access_access_id_seq', 6, true);


--
-- Name: segment_segment_id_seq; Type: SEQUENCE SET; Schema: ref; Owner: postgres
--

SELECT pg_catalog.setval('ref.segment_segment_id_seq', 2, true);


--
-- Name: flights_import_import_id_seq; Type: SEQUENCE SET; Schema: stg; Owner: postgres
--

SELECT pg_catalog.setval('stg.flights_import_import_id_seq', 2, true);


--
-- PostgreSQL database dump complete
--

-- ============================================================
-- 5. Нагрузочная таблица app.perf_records (300 000 строк, по 150 000 на сегмент)
-- ============================================================

INSERT INTO app.perf_records (
  segment_id,
  status,
  booking_id,
  examined_at,
  note
)
SELECT
  1 + g % 2,
  1 + g % 5,
  g % 1000,
  now() - (g % 1500) * interval '1 day',
  'rec ' || g
FROM generate_series(1, 300000) AS g;

ANALYZE app.perf_records;

RESET search_path;
