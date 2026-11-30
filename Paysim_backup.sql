--
-- PostgreSQL database dump
--

\restrict w6jIdI2lHJdaTWKal1lnTsC4wzF8clM6nvOiK4UCiqqchJKnj8sLWRrALlyIfGR

-- Dumped from database version 18.3
-- Dumped by pg_dump version 18.3

-- Started on 2026-11-30 11:19:08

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

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- TOC entry 220 (class 1259 OID 24708)
-- Name: accounts; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.accounts (
    id integer NOT NULL,
    card_number character varying(16) NOT NULL,
    card_holder character varying(100) NOT NULL,
    balance integer DEFAULT 100000 NOT NULL,
    pin character varying(4) NOT NULL,
    expiry character varying(5) NOT NULL,
    cvv character varying(3) NOT NULL,
    card_type character varying(10) DEFAULT 'VISA'::character varying NOT NULL,
    status character varying(10) DEFAULT 'Active'::character varying NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT accounts_balance_check CHECK ((balance >= 0)),
    CONSTRAINT accounts_card_type_check CHECK (((card_type)::text = ANY ((ARRAY['VISA'::character varying, 'MASTER'::character varying])::text[]))),
    CONSTRAINT accounts_cvv_check CHECK (((cvv)::text ~ '^[0-9]{3}$'::text)),
    CONSTRAINT accounts_expiry_check CHECK (((expiry)::text ~ '^(0[1-9]|1[0-2])/[0-9]{2}$'::text)),
    CONSTRAINT accounts_pin_check CHECK (((pin)::text ~ '^[0-9]{4}$'::text)),
    CONSTRAINT accounts_status_check CHECK (((status)::text = ANY ((ARRAY['Active'::character varying, 'Blocked'::character varying, 'Expired'::character varying])::text[])))
);


ALTER TABLE public.accounts OWNER TO postgres;

--
-- TOC entry 219 (class 1259 OID 24707)
-- Name: accounts_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.accounts_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.accounts_id_seq OWNER TO postgres;

--
-- TOC entry 5075 (class 0 OID 0)
-- Dependencies: 219
-- Name: accounts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.accounts_id_seq OWNED BY public.accounts.id;


--
-- TOC entry 223 (class 1259 OID 24756)
-- Name: response_codes; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.response_codes (
    code character varying(2) NOT NULL,
    message character varying(100) NOT NULL,
    description character varying(200) NOT NULL
);


ALTER TABLE public.response_codes OWNER TO postgres;

--
-- TOC entry 222 (class 1259 OID 24737)
-- Name: terminals; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.terminals (
    id integer NOT NULL,
    terminal_id character varying(8) NOT NULL,
    location character varying(100) NOT NULL,
    type character varying(5) DEFAULT 'ATM'::character varying NOT NULL,
    status character varying(10) DEFAULT 'Active'::character varying NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT terminals_status_check CHECK (((status)::text = ANY ((ARRAY['Active'::character varying, 'Inactive'::character varying])::text[]))),
    CONSTRAINT terminals_type_check CHECK (((type)::text = ANY ((ARRAY['ATM'::character varying, 'POS'::character varying])::text[])))
);


ALTER TABLE public.terminals OWNER TO postgres;

--
-- TOC entry 221 (class 1259 OID 24736)
-- Name: terminals_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.terminals_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.terminals_id_seq OWNER TO postgres;

--
-- TOC entry 5076 (class 0 OID 0)
-- Dependencies: 221
-- Name: terminals_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.terminals_id_seq OWNED BY public.terminals.id;


--
-- TOC entry 225 (class 1259 OID 24765)
-- Name: transactions; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.transactions (
    id integer NOT NULL,
    trace_no character varying(6) NOT NULL,
    card_number character varying(16) NOT NULL,
    mti character varying(4) NOT NULL,
    proc_code character varying(6) NOT NULL,
    amount integer DEFAULT 0 NOT NULL,
    terminal_id character varying(8) NOT NULL,
    response_code character varying(2) NOT NULL,
    response_msg character varying(100) NOT NULL,
    currency_code character varying(3) DEFAULT '356'::character varying NOT NULL,
    original_trace_no character varying(6),
    balance_after integer,
    txn_date timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT transactions_amount_check CHECK ((amount >= 0))
);


ALTER TABLE public.transactions OWNER TO postgres;

--
-- TOC entry 226 (class 1259 OID 24805)
-- Name: transaction_history; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.transaction_history AS
 SELECT t.id,
    t.trace_no,
    t.card_number,
    a.card_holder,
    a.card_type,
    t.mti,
    t.proc_code,
        CASE
            WHEN ((t.proc_code)::text = '000000'::text) THEN 'Purchase'::text
            WHEN ((t.proc_code)::text = '010000'::text) THEN 'Withdrawal'::text
            WHEN ((t.proc_code)::text = '310000'::text) THEN 'Balance Inquiry'::text
            WHEN ((t.proc_code)::text = '400000'::text) THEN 'Reversal'::text
            ELSE 'Unknown'::text
        END AS transaction_type,
    t.amount,
    t.terminal_id,
    tm.location AS terminal_location,
    t.response_code,
    t.response_msg,
    t.currency_code,
    t.original_trace_no,
    t.balance_after,
    t.txn_date
   FROM ((public.transactions t
     JOIN public.accounts a ON (((t.card_number)::text = (a.card_number)::text)))
     JOIN public.terminals tm ON (((t.terminal_id)::text = (tm.terminal_id)::text)));


ALTER VIEW public.transaction_history OWNER TO postgres;

--
-- TOC entry 224 (class 1259 OID 24764)
-- Name: transactions_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.transactions_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.transactions_id_seq OWNER TO postgres;

--
-- TOC entry 5077 (class 0 OID 0)
-- Dependencies: 224
-- Name: transactions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.transactions_id_seq OWNED BY public.transactions.id;


--
-- TOC entry 4874 (class 2604 OID 24711)
-- Name: accounts id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.accounts ALTER COLUMN id SET DEFAULT nextval('public.accounts_id_seq'::regclass);


--
-- TOC entry 4879 (class 2604 OID 24740)
-- Name: terminals id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.terminals ALTER COLUMN id SET DEFAULT nextval('public.terminals_id_seq'::regclass);


--
-- TOC entry 4883 (class 2604 OID 24768)
-- Name: transactions id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.transactions ALTER COLUMN id SET DEFAULT nextval('public.transactions_id_seq'::regclass);


--
-- TOC entry 5064 (class 0 OID 24708)
-- Dependencies: 220
-- Data for Name: accounts; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.accounts (id, card_number, card_holder, balance, pin, expiry, cvv, card_type, status, created_at) FROM stdin;
4	4222222222222	Amit Singh	100000	4321	03/27	321	VISA	Active	2026-08-26 13:01:57.0182
5	5105105105105100	Sneha Joshi	300000	1111	11/27	654	MASTER	Active	2026-08-26 13:01:57.0182
3	4012888888881881	Priya Patel	748000	9999	09/27	789	VISA	Active	2026-08-26 13:01:57.0182
2	5500005555555559	Rahul Sharma	246400	5678	06/27	456	MASTER	Active	2026-08-26 13:01:57.0182
1	4111111111111111	Vallabh Kelkar	495000	1234	12/27	123	VISA	Active	2026-08-26 13:01:57.0182
\.


--
-- TOC entry 5067 (class 0 OID 24756)
-- Dependencies: 223
-- Data for Name: response_codes; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.response_codes (code, message, description) FROM stdin;
00	Approved	Transaction approved successfully
05	Do Not Honor	Card issuer declined the transaction
14	Invalid Card	Card number is invalid
51	Insufficient Funds	Account balance is insufficient
54	Expired Card	Card has expired
55	Wrong PIN	PIN entered is incorrect
57	Not Permitted	Transaction type is not permitted
91	Issuer Unavailable	Card issuer system is unavailable
96	System Error	System malfunction occurred
\.


--
-- TOC entry 5066 (class 0 OID 24737)
-- Dependencies: 222
-- Data for Name: terminals; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.terminals (id, terminal_id, location, type, status, created_at) FROM stdin;
1	ATM00001	SBI Branch, Pune	ATM	Active	2026-08-26 13:02:37.610623
2	ATM00002	HDFC Branch, Mumbai	ATM	Active	2026-08-26 13:02:37.610623
3	ATM00003	ICICI Branch, Delhi	ATM	Active	2026-08-26 13:02:37.610623
4	ATM00004	Axis Bank, Pune	ATM	Active	2026-08-26 13:02:37.610623
5	POS00001	Big Bazaar, Pune	POS	Active	2026-08-26 13:02:37.610623
6	POS00002	D-Mart, Nashik	POS	Active	2026-08-26 13:02:37.610623
\.


--
-- TOC entry 5069 (class 0 OID 24765)
-- Dependencies: 225
-- Data for Name: transactions; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.transactions (id, trace_no, card_number, mti, proc_code, amount, terminal_id, response_code, response_msg, currency_code, original_trace_no, balance_after, txn_date) FROM stdin;
1	779500	4111111111111111	0200	000000	1000	ATM00001	00	Approved	356	\N	\N	2026-09-29 14:11:27.490651
2	829372	5500005555555559	0200	310000	0	ATM00001	00	Approved	356	\N	\N	2026-09-29 14:11:57.504773
3	359125	4012888888881881	0200	000000	2000	ATM00001	00	Approved	356	\N	\N	2026-09-29 14:12:51.332399
4	630170	5500005555555559	0200	000000	3500	ATM00001	00	Approved	356	\N	\N	2026-09-30 23:27:07.375679
5	285490	5500005555555559	0200	000000	100	ATM00001	00	Approved	356	\N	\N	2026-09-30 23:29:30.372066
6	100028	4111111111111111	0200	000000	1000	ATM00001	55	Wrong PIN	356	\N	\N	2026-09-30 23:31:56.363496
7	608185	4111111111111111	0200	000000	1000	ATM00001	55	Wrong PIN	356	\N	\N	2026-09-30 23:32:11.181799
8	647956	4111111111111111	0200	010000	2000	ATM00001	00	Approved	356	\N	\N	2026-10-03 13:44:29.190033
9	261735	4111111111111111	0200	010000	1000	ATM00001	00	Approved	356	\N	\N	2026-10-08 11:47:47.336036
10	695145	4111111111111111	0200	010000	1000	ATM00001	00	Approved	356	\N	\N	2026-10-08 11:48:11.319617
\.


--
-- TOC entry 5078 (class 0 OID 0)
-- Dependencies: 219
-- Name: accounts_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.accounts_id_seq', 5, true);


--
-- TOC entry 5079 (class 0 OID 0)
-- Dependencies: 221
-- Name: terminals_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.terminals_id_seq', 6, true);


--
-- TOC entry 5080 (class 0 OID 0)
-- Dependencies: 224
-- Name: transactions_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.transactions_id_seq', 10, true);


--
-- TOC entry 4897 (class 2606 OID 24735)
-- Name: accounts accounts_card_number_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.accounts
    ADD CONSTRAINT accounts_card_number_key UNIQUE (card_number);


--
-- TOC entry 4899 (class 2606 OID 24733)
-- Name: accounts accounts_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.accounts
    ADD CONSTRAINT accounts_pkey PRIMARY KEY (id);


--
-- TOC entry 4905 (class 2606 OID 24763)
-- Name: response_codes response_codes_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.response_codes
    ADD CONSTRAINT response_codes_pkey PRIMARY KEY (code);


--
-- TOC entry 4901 (class 2606 OID 24753)
-- Name: terminals terminals_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.terminals
    ADD CONSTRAINT terminals_pkey PRIMARY KEY (id);


--
-- TOC entry 4903 (class 2606 OID 24755)
-- Name: terminals terminals_terminal_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.terminals
    ADD CONSTRAINT terminals_terminal_id_key UNIQUE (terminal_id);


--
-- TOC entry 4911 (class 2606 OID 24785)
-- Name: transactions transactions_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.transactions
    ADD CONSTRAINT transactions_pkey PRIMARY KEY (id);


--
-- TOC entry 4906 (class 1259 OID 24802)
-- Name: idx_transactions_card; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_transactions_card ON public.transactions USING btree (card_number);


--
-- TOC entry 4907 (class 1259 OID 24804)
-- Name: idx_transactions_date; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_transactions_date ON public.transactions USING btree (txn_date);


--
-- TOC entry 4908 (class 1259 OID 24803)
-- Name: idx_transactions_terminal; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_transactions_terminal ON public.transactions USING btree (terminal_id);


--
-- TOC entry 4909 (class 1259 OID 24801)
-- Name: idx_transactions_trace; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_transactions_trace ON public.transactions USING btree (trace_no);


--
-- TOC entry 4912 (class 2606 OID 24786)
-- Name: transactions fk_transaction_account; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.transactions
    ADD CONSTRAINT fk_transaction_account FOREIGN KEY (card_number) REFERENCES public.accounts(card_number);


--
-- TOC entry 4913 (class 2606 OID 24796)
-- Name: transactions fk_transaction_response; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.transactions
    ADD CONSTRAINT fk_transaction_response FOREIGN KEY (response_code) REFERENCES public.response_codes(code);


--
-- TOC entry 4914 (class 2606 OID 24791)
-- Name: transactions fk_transaction_terminal; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.transactions
    ADD CONSTRAINT fk_transaction_terminal FOREIGN KEY (terminal_id) REFERENCES public.terminals(terminal_id);


-- Completed on 2026-11-30 11:19:09

--
-- PostgreSQL database dump complete
--

\unrestrict w6jIdI2lHJdaTWKal1lnTsC4wzF8clM6nvOiK4UCiqqchJKnj8sLWRrALlyIfGR

