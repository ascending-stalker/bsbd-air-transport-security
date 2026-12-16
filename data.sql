--
-- PostgreSQL database dump
--

\restrict dr33urTO7U4ql7iQ4s7zFfF2pIY0KLdfRtQjayP7giNdAcyyA7q8AUh81tjQBK2

-- Dumped from database version 18.6
-- Dumped by pg_dump version 18.6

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

SELECT pg_catalog.setval('app.perf_records_rec_id_seq', 300000, true);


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

\unrestrict dr33urTO7U4ql7iQ4s7zFfF2pIY0KLdfRtQjayP7giNdAcyyA7q8AUh81tjQBK2

