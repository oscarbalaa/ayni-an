--
-- PostgreSQL database dump
--

\restrict lhzDZ69Jqwgy5gk6sYReN7uNmn7pUpCSATGnZtRDhvLk6vJnk7Y59NJgTONbycb

-- Dumped from database version 18.7 (Debian 18.7-1.pgdg13+5)
-- Dumped by pg_dump version 18.7 (Debian 18.7-1.pgdg13+5)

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
-- Name: es_ci; Type: COLLATION; Schema: public; Owner: -
--

CREATE COLLATION public.es_ci (provider = icu, deterministic = false, locale = 'es-u-ks-level1');


--
-- Name: fn_marcar_updated_at(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_marcar_updated_at() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.updated_at IS NOT DISTINCT FROM OLD.updated_at THEN
        NEW.updated_at := CURRENT_TIMESTAMP;
    END IF;
    RETURN NEW;
END;
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: alerta_administrativa; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.alerta_administrativa (
    id bigint NOT NULL,
    tipo character varying(40) NOT NULL,
    severidad character varying(10) NOT NULL,
    titulo character varying(150) NOT NULL,
    detalle character varying(300),
    entidad character varying(60),
    entidad_id bigint,
    clave character varying(120) NOT NULL,
    estado character varying(10) DEFAULT 'ABIERTA'::character varying NOT NULL,
    resuelta_en timestamp(0) without time zone,
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT ck_alerta_admin_estado CHECK (((estado)::text = ANY ((ARRAY['ABIERTA'::character varying, 'RESUELTA'::character varying])::text[]))),
    CONSTRAINT ck_alerta_admin_severidad CHECK (((severidad)::text = ANY ((ARRAY['CRITICO'::character varying, 'ATENCION'::character varying, 'PENDIENTE'::character varying])::text[]))),
    CONSTRAINT ck_alerta_admin_tipo CHECK (((tipo)::text = ANY ((ARRAY['USUARIO_BLOQUEADO'::character varying, 'ESTUDIANTE_SIN_MATRICULA'::character varying, 'DOCENTE_SIN_ASISTENCIA'::character varying, 'CURSO_SIN_DOCENTE'::character varying, 'AULA_SIN_TUTOR'::character varying, 'NOTAS_PENDIENTES_CIERRE'::character varying])::text[])))
);


--
-- Name: TABLE alerta_administrativa; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.alerta_administrativa IS 'Avisos operativos para el administrador';


--
-- Name: COLUMN alerta_administrativa.tipo; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.alerta_administrativa.tipo IS 'USUARIO_BLOQUEADO, ESTUDIANTE_SIN_MATRICULA, DOCENTE_SIN_ASISTENCIA, CURSO_SIN_DOCENTE, AULA_SIN_TUTOR, NOTAS_PENDIENTES_CIERRE';


--
-- Name: COLUMN alerta_administrativa.severidad; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.alerta_administrativa.severidad IS 'CRITICO, ATENCION o PENDIENTE';


--
-- Name: COLUMN alerta_administrativa.clave; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.alerta_administrativa.clave IS 'Evita duplicar la misma alerta abierta';


--
-- Name: COLUMN alerta_administrativa.estado; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.alerta_administrativa.estado IS 'ABIERTA o RESUELTA';


--
-- Name: COLUMN alerta_administrativa.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.alerta_administrativa.created_at IS 'Fecha de registro';


--
-- Name: COLUMN alerta_administrativa.updated_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.alerta_administrativa.updated_at IS 'Última modificación';


--
-- Name: alerta_administrativa_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.alerta_administrativa_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: alerta_administrativa_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.alerta_administrativa_id_seq OWNED BY public.alerta_administrativa.id;


--
-- Name: alerta_estudiantil; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.alerta_estudiantil (
    id bigint NOT NULL,
    prediccion_id bigint NOT NULL,
    matricula_id bigint NOT NULL,
    subperiodo_id bigint NOT NULL,
    responsable_docente_id bigint NOT NULL,
    estado character varying(15) DEFAULT 'NUEVA'::character varying NOT NULL,
    justificacion_cambio character varying(400),
    fecha_creacion timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    fecha_cierre timestamp(0) without time zone,
    CONSTRAINT ck_alerta_cierre CHECK (((fecha_cierre IS NULL) OR (fecha_cierre >= fecha_creacion))),
    CONSTRAINT ck_alerta_estado CHECK (((estado)::text = ANY ((ARRAY['NUEVA'::character varying, 'EN_SEGUIMIENTO'::character varying, 'CERRADA'::character varying, 'DESCARTADA'::character varying])::text[])))
);


--
-- Name: TABLE alerta_estudiantil; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.alerta_estudiantil IS 'Alerta de riesgo académico con seguimiento';


--
-- Name: COLUMN alerta_estudiantil.estado; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.alerta_estudiantil.estado IS 'NUEVA, EN_SEGUIMIENTO, CERRADA o DESCARTADA';


--
-- Name: alerta_estudiantil_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.alerta_estudiantil_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: alerta_estudiantil_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.alerta_estudiantil_id_seq OWNED BY public.alerta_estudiantil.id;


--
-- Name: apoderado; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.apoderado (
    id bigint NOT NULL,
    estudiante_id bigint NOT NULL,
    nombres character varying(150) NOT NULL COLLATE public.es_ci,
    celular character varying(20),
    correo character varying(120),
    parentesco character varying(40),
    es_principal boolean DEFAULT false NOT NULL
);


--
-- Name: TABLE apoderado; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.apoderado IS 'Apoderados del estudiante (sin acceso al sistema en la Unidad 1)';


--
-- Name: COLUMN apoderado.nombres; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.apoderado.nombres IS 'Nombre completo';


--
-- Name: COLUMN apoderado.parentesco; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.apoderado.parentesco IS 'Padre, Madre, Tutor legal, Abuelo(a), Tío(a), Hermano(a), Otro';


--
-- Name: apoderado_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.apoderado_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: apoderado_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.apoderado_id_seq OWNED BY public.apoderado.id;


--
-- Name: archivo; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.archivo (
    id bigint NOT NULL,
    disco character varying(20) DEFAULT 'local'::character varying NOT NULL,
    ruta character varying(255) NOT NULL,
    nombre_original character varying(255) NOT NULL,
    tipo_mime character varying(100) NOT NULL,
    tamano_bytes integer NOT NULL,
    hash_sha256 character(64) NOT NULL,
    subido_por bigint,
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: TABLE archivo; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.archivo IS 'Archivos subidos (entregas y material de apoyo); se guardan fuera de la carpeta pública';


--
-- Name: archivo_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.archivo_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: archivo_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.archivo_id_seq OWNED BY public.archivo.id;


--
-- Name: asignatura; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.asignatura (
    id bigint NOT NULL,
    codigo character varying(20) COLLATE public.es_ci,
    nombre character varying(100) NOT NULL COLLATE public.es_ci,
    horas_semanales smallint,
    estado character varying(10) DEFAULT 'ACTIVO'::character varying NOT NULL,
    CONSTRAINT ck_asignatura_estado CHECK (((estado)::text = ANY ((ARRAY['ACTIVO'::character varying, 'INACTIVO'::character varying])::text[]))),
    CONSTRAINT ck_asignatura_horas CHECK (((horas_semanales IS NULL) OR ((horas_semanales >= 1) AND (horas_semanales <= 20))))
);


--
-- Name: TABLE asignatura; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.asignatura IS 'Asignaturas o cursos';


--
-- Name: asignatura_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.asignatura_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: asignatura_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.asignatura_id_seq OWNED BY public.asignatura.id;


--
-- Name: asistencia; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.asistencia (
    id bigint NOT NULL,
    sesion_clase_id bigint NOT NULL,
    matricula_id bigint NOT NULL,
    estado character(1) NOT NULL,
    observacion character varying(300),
    registrado_por bigint,
    modificado_por bigint,
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT ck_asistencia_estado CHECK ((estado = ANY (ARRAY['P'::bpchar, 'F'::bpchar, 'T'::bpchar, 'J'::bpchar])))
);


--
-- Name: TABLE asistencia; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.asistencia IS 'Asistencia de cada estudiante en cada clase';


--
-- Name: COLUMN asistencia.estado; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.asistencia.estado IS 'P presente, F falta, T tardanza, J justificada';


--
-- Name: COLUMN asistencia.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.asistencia.created_at IS 'Fecha de registro';


--
-- Name: COLUMN asistencia.updated_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.asistencia.updated_at IS 'Última modificación';


--
-- Name: asistencia_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.asistencia_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: asistencia_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.asistencia_id_seq OWNED BY public.asistencia.id;


--
-- Name: auditoria; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.auditoria (
    id bigint NOT NULL,
    usuario_id bigint,
    accion character varying(40) NOT NULL,
    entidad character varying(60) NOT NULL,
    entidad_id bigint,
    detalle json,
    ip character varying(45),
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: TABLE auditoria; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.auditoria IS 'Registro de quién cambió qué y cuándo';


--
-- Name: COLUMN auditoria.accion; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.auditoria.accion IS 'CREAR, ACTUALIZAR, ELIMINAR, DESBLOQUEAR, CERRAR_BIMESTRE…';


--
-- Name: COLUMN auditoria.entidad; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.auditoria.entidad IS 'Tabla afectada';


--
-- Name: COLUMN auditoria.detalle; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.auditoria.detalle IS 'Valores antes/después';


--
-- Name: auditoria_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.auditoria_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: auditoria_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.auditoria_id_seq OWNED BY public.auditoria.id;


--
-- Name: aula; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.aula (
    id bigint NOT NULL,
    periodo_id bigint NOT NULL,
    grado_id bigint NOT NULL,
    seccion_id bigint NOT NULL,
    tutor_docente_id bigint,
    capacidad smallint DEFAULT '30'::smallint NOT NULL,
    ambiente character varying(40),
    CONSTRAINT ck_aula_capacidad CHECK (((capacidad >= 1) AND (capacidad <= 60)))
);


--
-- Name: TABLE aula; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.aula IS 'Grado + sección en un periodo';


--
-- Name: COLUMN aula.ambiente; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.aula.ambiente IS 'Ej. Aula 12';


--
-- Name: aula_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.aula_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: aula_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.aula_id_seq OWNED BY public.aula.id;


--
-- Name: calificacion_periodo; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.calificacion_periodo (
    id bigint NOT NULL,
    matricula_id bigint NOT NULL,
    curso_aula_id bigint NOT NULL,
    subperiodo_id bigint NOT NULL,
    promedio numeric(4,2),
    estado character varying(15) DEFAULT 'BORRADOR'::character varying NOT NULL,
    publicado_en timestamp(0) without time zone,
    publicado_por bigint,
    cerrado_en timestamp(0) without time zone,
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT ck_calificacion_estado CHECK (((estado)::text = ANY ((ARRAY['BORRADOR'::character varying, 'PUBLICADA'::character varying, 'CERRADA'::character varying])::text[]))),
    CONSTRAINT ck_calificacion_promedio CHECK (((promedio IS NULL) OR ((promedio >= (0)::numeric) AND (promedio <= (20)::numeric))))
);


--
-- Name: TABLE calificacion_periodo; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.calificacion_periodo IS 'Promedio del estudiante por curso y bimestre';


--
-- Name: COLUMN calificacion_periodo.estado; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.calificacion_periodo.estado IS 'BORRADOR, PUBLICADA o CERRADA';


--
-- Name: COLUMN calificacion_periodo.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.calificacion_periodo.created_at IS 'Fecha de registro';


--
-- Name: COLUMN calificacion_periodo.updated_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.calificacion_periodo.updated_at IS 'Última modificación';


--
-- Name: calificacion_periodo_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.calificacion_periodo_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: calificacion_periodo_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.calificacion_periodo_id_seq OWNED BY public.calificacion_periodo.id;


--
-- Name: captcha_desafio; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.captcha_desafio (
    id uuid NOT NULL,
    respuesta_hash character varying(255) NOT NULL,
    expira_en timestamp(0) without time zone NOT NULL,
    usado_en timestamp(0) without time zone,
    ip character varying(45),
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: TABLE captcha_desafio; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.captcha_desafio IS 'Captchas propios del login (un solo uso, 5 minutos)';


--
-- Name: COLUMN captcha_desafio.respuesta_hash; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.captcha_desafio.respuesta_hash IS 'Respuesta cifrada; nunca se guarda en claro';


--
-- Name: coordinacion; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.coordinacion (
    id bigint NOT NULL,
    docente_id bigint NOT NULL,
    periodo_id bigint NOT NULL,
    ambito character varying(15) NOT NULL,
    aula_id bigint,
    grado_id bigint,
    nivel character varying(15),
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT ck_coordinacion_ambito CHECK (((((ambito)::text = 'AULA'::text) AND (aula_id IS NOT NULL) AND (grado_id IS NULL) AND (nivel IS NULL)) OR (((ambito)::text = 'GRADO'::text) AND (grado_id IS NOT NULL) AND (aula_id IS NULL) AND (nivel IS NULL)) OR (((ambito)::text = 'NIVEL'::text) AND ((nivel)::text = ANY ((ARRAY['PRIMARIA'::character varying, 'SECUNDARIA'::character varying])::text[])) AND (aula_id IS NULL) AND (grado_id IS NULL)) OR (((ambito)::text = 'INSTITUCION'::text) AND (aula_id IS NULL) AND (grado_id IS NULL) AND (nivel IS NULL))))
);


--
-- Name: TABLE coordinacion; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.coordinacion IS 'Docentes que coordinan un aula, un grado, un nivel o todo el colegio';


--
-- Name: COLUMN coordinacion.ambito; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.coordinacion.ambito IS 'AULA, GRADO, NIVEL o INSTITUCION';


--
-- Name: COLUMN coordinacion.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.coordinacion.created_at IS 'Fecha de registro';


--
-- Name: COLUMN coordinacion.updated_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.coordinacion.updated_at IS 'Última modificación';


--
-- Name: coordinacion_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.coordinacion_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: coordinacion_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.coordinacion_id_seq OWNED BY public.coordinacion.id;


--
-- Name: curso_aula; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.curso_aula (
    id bigint NOT NULL,
    aula_id bigint NOT NULL,
    asignatura_id bigint NOT NULL,
    docente_id bigint NOT NULL
);


--
-- Name: TABLE curso_aula; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.curso_aula IS 'Carga académica: asignatura dictada en un aula por un docente';


--
-- Name: curso_aula_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.curso_aula_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: curso_aula_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.curso_aula_id_seq OWNED BY public.curso_aula.id;


--
-- Name: docente; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.docente (
    id bigint NOT NULL,
    persona_id bigint NOT NULL,
    usuario_id bigint NOT NULL,
    titulo character varying(120),
    especialidad character varying(100),
    fecha_inicio_contrato date,
    fecha_fin_contrato date,
    estado character varying(10) DEFAULT 'ACTIVO'::character varying NOT NULL,
    CONSTRAINT ck_docente_contrato CHECK (((fecha_fin_contrato IS NULL) OR (fecha_fin_contrato >= fecha_inicio_contrato))),
    CONSTRAINT ck_docente_estado CHECK (((estado)::text = ANY ((ARRAY['ACTIVO'::character varying, 'INACTIVO'::character varying, 'LICENCIA'::character varying])::text[])))
);


--
-- Name: TABLE docente; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.docente IS 'Docentes (rol DOCENTE; algunos también coordinan)';


--
-- Name: COLUMN docente.estado; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.docente.estado IS 'ACTIVO, INACTIVO o LICENCIA';


--
-- Name: docente_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.docente_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: docente_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.docente_id_seq OWNED BY public.docente.id;


--
-- Name: entrega; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.entrega (
    id bigint NOT NULL,
    evaluacion_id bigint NOT NULL,
    matricula_id bigint NOT NULL,
    archivo_id bigint,
    estado character varying(10) DEFAULT 'BORRADOR'::character varying NOT NULL,
    entregada_en timestamp(0) without time zone,
    es_tardia boolean DEFAULT false NOT NULL,
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT ck_entrega_estado CHECK ((((estado)::text = ANY ((ARRAY['BORRADOR'::character varying, 'ENTREGADA'::character varying])::text[])) AND (((estado)::text = 'BORRADOR'::text) OR (entregada_en IS NOT NULL))))
);


--
-- Name: TABLE entrega; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.entrega IS 'Entrega de un estudiante para una evaluación';


--
-- Name: COLUMN entrega.estado; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.entrega.estado IS 'BORRADOR o ENTREGADA';


--
-- Name: COLUMN entrega.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.entrega.created_at IS 'Fecha de registro';


--
-- Name: COLUMN entrega.updated_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.entrega.updated_at IS 'Última modificación';


--
-- Name: entrega_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.entrega_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: entrega_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.entrega_id_seq OWNED BY public.entrega.id;


--
-- Name: escala_literal; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.escala_literal (
    id bigint NOT NULL,
    codigo character varying(3) NOT NULL,
    descripcion character varying(80) NOT NULL,
    nota_minima numeric(4,2) NOT NULL,
    nota_maxima numeric(4,2) NOT NULL,
    orden smallint NOT NULL,
    CONSTRAINT ck_escala_rango CHECK (((nota_minima >= (0)::numeric) AND (nota_maxima <= (20)::numeric) AND (nota_minima <= nota_maxima)))
);


--
-- Name: TABLE escala_literal; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.escala_literal IS 'Equivalencia de la nota vigesimal a AD/A/B/C (solo para mostrar)';


--
-- Name: COLUMN escala_literal.codigo; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.escala_literal.codigo IS 'AD, A, B o C';


--
-- Name: escala_literal_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.escala_literal_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: escala_literal_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.escala_literal_id_seq OWNED BY public.escala_literal.id;


--
-- Name: estudiante; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.estudiante (
    id bigint NOT NULL,
    persona_id bigint NOT NULL,
    usuario_id bigint NOT NULL,
    codigo character varying(30) NOT NULL COLLATE public.es_ci,
    fecha_ingreso date,
    estado character varying(15) DEFAULT 'ACTIVO'::character varying NOT NULL,
    origen character varying(10) DEFAULT 'MANUAL'::character varying NOT NULL,
    CONSTRAINT ck_estudiante_estado CHECK (((estado)::text = ANY ((ARRAY['ACTIVO'::character varying, 'RETIRADO'::character varying, 'TRASLADADO'::character varying, 'EGRESADO'::character varying])::text[]))),
    CONSTRAINT ck_estudiante_origen CHECK (((origen)::text = ANY ((ARRAY['MANUAL'::character varying, 'EXCEL'::character varying])::text[])))
);


--
-- Name: TABLE estudiante; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.estudiante IS 'Estudiantes (rol ESTUDIANTE)';


--
-- Name: COLUMN estudiante.codigo; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.estudiante.codigo IS 'E-AAAA-NNN; también es su usuario';


--
-- Name: COLUMN estudiante.estado; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.estudiante.estado IS 'ACTIVO, RETIRADO, TRASLADADO o EGRESADO';


--
-- Name: COLUMN estudiante.origen; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.estudiante.origen IS 'MANUAL o EXCEL';


--
-- Name: estudiante_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.estudiante_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: estudiante_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.estudiante_id_seq OWNED BY public.estudiante.id;


--
-- Name: evaluacion; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.evaluacion (
    id bigint NOT NULL,
    curso_aula_id bigint NOT NULL,
    subperiodo_id bigint NOT NULL,
    tipo_evaluacion_id bigint NOT NULL,
    titulo character varying(150) NOT NULL,
    indicaciones text,
    fecha_asignacion date NOT NULL,
    fecha_limite date NOT NULL,
    peso smallint DEFAULT '1'::smallint NOT NULL,
    creado_por bigint,
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    requiere_entrega boolean DEFAULT true NOT NULL,
    estado character varying(10) DEFAULT 'PUBLICADA'::character varying NOT NULL,
    puntaje_maximo numeric(5,2) DEFAULT '20'::numeric NOT NULL,
    CONSTRAINT ck_evaluacion_estado CHECK (((estado)::text = ANY ((ARRAY['BORRADOR'::character varying, 'PUBLICADA'::character varying])::text[]))),
    CONSTRAINT ck_evaluacion_fechas CHECK ((fecha_limite >= fecha_asignacion)),
    CONSTRAINT ck_evaluacion_peso CHECK (((peso >= 1) AND (peso <= 10))),
    CONSTRAINT ck_evaluacion_puntaje CHECK (((puntaje_maximo >= (1)::numeric) AND (puntaje_maximo <= (100)::numeric)))
);


--
-- Name: TABLE evaluacion; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.evaluacion IS 'Evaluaciones o actividades de un curso en un bimestre';


--
-- Name: COLUMN evaluacion.fecha_limite; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.evaluacion.fecha_limite IS 'Se puede entregar hasta las 11:59 p. m. de este día';


--
-- Name: COLUMN evaluacion.peso; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.evaluacion.peso IS 'Peso relativo (1 a 10) en el promedio';


--
-- Name: COLUMN evaluacion.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.evaluacion.created_at IS 'Fecha de registro';


--
-- Name: COLUMN evaluacion.updated_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.evaluacion.updated_at IS 'Última modificación';


--
-- Name: COLUMN evaluacion.requiere_entrega; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.evaluacion.requiere_entrega IS 'El estudiante sube un archivo';


--
-- Name: COLUMN evaluacion.estado; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.evaluacion.estado IS 'BORRADOR (solo la ve el docente) o PUBLICADA';


--
-- Name: COLUMN evaluacion.puntaje_maximo; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.evaluacion.puntaje_maximo IS 'La nota se pone de 0 a este puntaje';


--
-- Name: evaluacion_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.evaluacion_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: evaluacion_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.evaluacion_id_seq OWNED BY public.evaluacion.id;


--
-- Name: evaluacion_material; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.evaluacion_material (
    evaluacion_id bigint NOT NULL,
    archivo_id bigint NOT NULL
);


--
-- Name: TABLE evaluacion_material; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.evaluacion_material IS 'Material de apoyo de una evaluación';


--
-- Name: factor_riesgo; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.factor_riesgo (
    id bigint NOT NULL,
    prediccion_id bigint NOT NULL,
    variable character varying(80) NOT NULL,
    valor character varying(80),
    contribucion numeric(8,4) NOT NULL,
    descripcion character varying(300)
);


--
-- Name: TABLE factor_riesgo; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.factor_riesgo IS 'Factores que explican la predicción (reglas activadas o valores SHAP)';


--
-- Name: COLUMN factor_riesgo.contribucion; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.factor_riesgo.contribucion IS 'Positiva sube el riesgo; negativa lo baja';


--
-- Name: factor_riesgo_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.factor_riesgo_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: factor_riesgo_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.factor_riesgo_id_seq OWNED BY public.factor_riesgo.id;


--
-- Name: grado; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.grado (
    id bigint NOT NULL,
    nivel character varying(15) NOT NULL,
    numero smallint NOT NULL,
    nombre character varying(40) NOT NULL COLLATE public.es_ci,
    orden smallint NOT NULL,
    CONSTRAINT ck_grado_nivel CHECK (((nivel)::text = ANY ((ARRAY['PRIMARIA'::character varying, 'SECUNDARIA'::character varying])::text[]))),
    CONSTRAINT ck_grado_numero CHECK (((numero >= 1) AND ((((nivel)::text = 'PRIMARIA'::text) AND (numero <= 6)) OR (((nivel)::text = 'SECUNDARIA'::text) AND (numero <= 5)))))
);


--
-- Name: TABLE grado; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.grado IS 'Grados de primaria (1.º-6.º) y secundaria (1.º-5.º)';


--
-- Name: COLUMN grado.nivel; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.grado.nivel IS 'PRIMARIA o SECUNDARIA';


--
-- Name: COLUMN grado.nombre; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.grado.nombre IS 'Ej. Tercero';


--
-- Name: grado_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.grado_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: grado_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.grado_id_seq OWNED BY public.grado.id;


--
-- Name: historial_alerta; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.historial_alerta (
    id bigint NOT NULL,
    alerta_id bigint NOT NULL,
    accion character varying(30) NOT NULL,
    detalle character varying(400),
    usuario_id bigint,
    fecha timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT ck_historial_accion CHECK (((accion)::text = ANY ((ARRAY['GENERADA'::character varying, 'ASIGNADA_DOCENTE_AULA'::character varying, 'REASIGNADA'::character varying, 'NIVEL_ACTUALIZADO'::character varying, 'INTERVENCION'::character varying, 'ESTADO_CAMBIADO'::character varying, 'CERRADA'::character varying])::text[])))
);


--
-- Name: TABLE historial_alerta; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.historial_alerta IS 'Historial de cambios de una alerta';


--
-- Name: historial_alerta_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.historial_alerta_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: historial_alerta_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.historial_alerta_id_seq OWNED BY public.historial_alerta.id;


--
-- Name: horario; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.horario (
    id bigint NOT NULL,
    curso_aula_id bigint NOT NULL,
    dia_semana smallint NOT NULL,
    hora_inicio time(0) without time zone NOT NULL,
    hora_fin time(0) without time zone NOT NULL,
    ambiente character varying(40),
    CONSTRAINT ck_horario_dia CHECK (((dia_semana >= 1) AND (dia_semana <= 7))),
    CONSTRAINT ck_horario_horas CHECK ((hora_fin > hora_inicio))
);


--
-- Name: TABLE horario; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.horario IS 'Bloques semanales de cada curso';


--
-- Name: COLUMN horario.dia_semana; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.horario.dia_semana IS '1 = lunes … 7 = domingo';


--
-- Name: horario_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.horario_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: horario_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.horario_id_seq OWNED BY public.horario.id;


--
-- Name: incidencia; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.incidencia (
    id bigint NOT NULL,
    matricula_id bigint NOT NULL,
    tipo_incidencia_id bigint NOT NULL,
    registrado_por bigint NOT NULL,
    fecha date NOT NULL,
    gravedad character varying(10) NOT NULL,
    descripcion character varying(500) NOT NULL,
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT ck_incidencia_gravedad CHECK (((gravedad)::text = ANY ((ARRAY['LEVE'::character varying, 'MODERADA'::character varying, 'GRAVE'::character varying])::text[])))
);


--
-- Name: TABLE incidencia; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.incidencia IS 'Incidencias registradas a un estudiante';


--
-- Name: COLUMN incidencia.gravedad; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.incidencia.gravedad IS 'LEVE, MODERADA o GRAVE';


--
-- Name: COLUMN incidencia.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.incidencia.created_at IS 'Fecha de registro';


--
-- Name: COLUMN incidencia.updated_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.incidencia.updated_at IS 'Última modificación';


--
-- Name: incidencia_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.incidencia_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: incidencia_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.incidencia_id_seq OWNED BY public.incidencia.id;


--
-- Name: institucion; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.institucion (
    id bigint NOT NULL,
    nombre character varying(150) NOT NULL,
    codigo_modular character varying(20),
    ugel character varying(80),
    direccion character varying(200),
    telefono character varying(20),
    correo character varying(120),
    nota_aprobatoria numeric(4,2) DEFAULT '11'::numeric NOT NULL,
    umbral_asistencia_alto smallint DEFAULT '85'::smallint NOT NULL,
    umbral_asistencia_medio smallint DEFAULT '90'::smallint NOT NULL,
    umbral_promedio_alto numeric(4,2) DEFAULT '11'::numeric NOT NULL,
    umbral_promedio_medio numeric(4,2) DEFAULT '12'::numeric NOT NULL,
    umbral_pendientes_alto smallint DEFAULT '3'::smallint NOT NULL,
    dias_cierre_bimestre smallint DEFAULT '7'::smallint NOT NULL,
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    logo_id bigint,
    mision character varying(600),
    idioma character varying(2) DEFAULT 'es'::character varying NOT NULL,
    CONSTRAINT ck_institucion_asistencia CHECK (((umbral_asistencia_alto < umbral_asistencia_medio) AND (umbral_asistencia_medio <= 100))),
    CONSTRAINT ck_institucion_idioma CHECK (((idioma)::text = ANY ((ARRAY['es'::character varying, 'en'::character varying, 'qu'::character varying])::text[]))),
    CONSTRAINT ck_institucion_nota CHECK (((nota_aprobatoria >= (0)::numeric) AND (nota_aprobatoria <= (20)::numeric))),
    CONSTRAINT ck_institucion_promedio CHECK (((umbral_promedio_alto <= umbral_promedio_medio) AND (umbral_promedio_medio <= (20)::numeric)))
);


--
-- Name: TABLE institucion; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.institucion IS 'Datos y parámetros del colegio (una sola fila)';


--
-- Name: COLUMN institucion.nota_aprobatoria; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.institucion.nota_aprobatoria IS 'Promedio mínimo para aprobar';


--
-- Name: COLUMN institucion.umbral_asistencia_alto; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.institucion.umbral_asistencia_alto IS '% de asistencia por debajo del cual el riesgo es ALTO';


--
-- Name: COLUMN institucion.umbral_asistencia_medio; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.institucion.umbral_asistencia_medio IS '% de asistencia por debajo del cual el riesgo es MEDIO';


--
-- Name: COLUMN institucion.umbral_promedio_alto; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.institucion.umbral_promedio_alto IS 'Promedio por debajo del cual (con pendientes) el riesgo es ALTO';


--
-- Name: COLUMN institucion.umbral_promedio_medio; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.institucion.umbral_promedio_medio IS 'Promedio por debajo del cual el riesgo es MEDIO';


--
-- Name: COLUMN institucion.umbral_pendientes_alto; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.institucion.umbral_pendientes_alto IS 'Entregas pendientes que, con promedio bajo, dan riesgo ALTO';


--
-- Name: COLUMN institucion.dias_cierre_bimestre; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.institucion.dias_cierre_bimestre IS 'Días después del fin del bimestre para la fecha de cierre por defecto';


--
-- Name: COLUMN institucion.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.institucion.created_at IS 'Fecha de registro';


--
-- Name: COLUMN institucion.updated_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.institucion.updated_at IS 'Última modificación';


--
-- Name: COLUMN institucion.idioma; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.institucion.idioma IS 'es, en o qu';


--
-- Name: institucion_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.institucion_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: institucion_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.institucion_id_seq OWNED BY public.institucion.id;


--
-- Name: intervencion; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.intervencion (
    id bigint NOT NULL,
    alerta_id bigint NOT NULL,
    responsable_id bigint NOT NULL,
    tipo character varying(60) NOT NULL,
    descripcion character varying(500),
    fecha date NOT NULL,
    resultado character varying(300),
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: TABLE intervencion; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.intervencion IS 'Acciones realizadas para atender una alerta';


--
-- Name: intervencion_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.intervencion_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: intervencion_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.intervencion_id_seq OWNED BY public.intervencion.id;


--
-- Name: llamada_direccion; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.llamada_direccion (
    id bigint NOT NULL,
    matricula_id bigint NOT NULL,
    incidencia_id bigint,
    registrado_por bigint NOT NULL,
    fecha date NOT NULL,
    motivo character varying(300) NOT NULL,
    cita_apoderado boolean DEFAULT false NOT NULL,
    acuerdo character varying(400),
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: TABLE llamada_direccion; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.llamada_direccion IS 'Veces que un estudiante fue llamado a Dirección';


--
-- Name: COLUMN llamada_direccion.cita_apoderado; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.llamada_direccion.cita_apoderado IS 'Se citó al apoderado';


--
-- Name: COLUMN llamada_direccion.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.llamada_direccion.created_at IS 'Fecha de registro';


--
-- Name: COLUMN llamada_direccion.updated_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.llamada_direccion.updated_at IS 'Última modificación';


--
-- Name: llamada_direccion_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.llamada_direccion_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: llamada_direccion_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.llamada_direccion_id_seq OWNED BY public.llamada_direccion.id;


--
-- Name: matricula; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.matricula (
    id bigint NOT NULL,
    estudiante_id bigint NOT NULL,
    aula_id bigint NOT NULL,
    periodo_id bigint NOT NULL,
    fecha date NOT NULL,
    estado character varying(10) DEFAULT 'ACTIVA'::character varying NOT NULL,
    motivo character varying(300),
    registrado_por bigint,
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT ck_matricula_estado CHECK (((estado)::text = ANY ((ARRAY['ACTIVA'::character varying, 'RETIRADA'::character varying, 'ANULADA'::character varying])::text[])))
);


--
-- Name: TABLE matricula; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.matricula IS 'Matrícula del estudiante en un aula del periodo (una por año)';


--
-- Name: COLUMN matricula.estado; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.matricula.estado IS 'ACTIVA, RETIRADA o ANULADA';


--
-- Name: COLUMN matricula.motivo; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.matricula.motivo IS 'Motivo del retiro o la anulación';


--
-- Name: COLUMN matricula.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.matricula.created_at IS 'Fecha de registro';


--
-- Name: COLUMN matricula.updated_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.matricula.updated_at IS 'Última modificación';


--
-- Name: matricula_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.matricula_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: matricula_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.matricula_id_seq OWNED BY public.matricula.id;


--
-- Name: migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.migrations (
    id integer NOT NULL,
    migration character varying(255) NOT NULL,
    batch integer NOT NULL
);


--
-- Name: migrations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.migrations_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: migrations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.migrations_id_seq OWNED BY public.migrations.id;


--
-- Name: modelo_ml; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.modelo_ml (
    id bigint NOT NULL,
    nombre character varying(80) NOT NULL,
    version character varying(30) NOT NULL,
    algoritmo character varying(60),
    metricas json,
    fecha_entrenamiento timestamp(0) without time zone,
    activo boolean DEFAULT false NOT NULL
);


--
-- Name: TABLE modelo_ml; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.modelo_ml IS 'Modelo que calcula el riesgo: reglas-v0 (Unidad 1) o ML (Unidad 2)';


--
-- Name: modelo_ml_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.modelo_ml_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: modelo_ml_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.modelo_ml_id_seq OWNED BY public.modelo_ml.id;


--
-- Name: nota_evaluacion; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.nota_evaluacion (
    id bigint NOT NULL,
    evaluacion_id bigint NOT NULL,
    matricula_id bigint NOT NULL,
    nota numeric(5,2),
    estado_entrega character varying(15) DEFAULT 'PENDIENTE'::character varying NOT NULL,
    observacion character varying(300),
    registrado_por bigint,
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT ck_nota_estado_entrega CHECK (((estado_entrega)::text = ANY ((ARRAY['PENDIENTE'::character varying, 'ENTREGADO'::character varying, 'TARDIO'::character varying, 'NO_ENTREGADO'::character varying])::text[]))),
    CONSTRAINT ck_nota_rango CHECK (((nota IS NULL) OR ((nota >= (0)::numeric) AND (nota <= (100)::numeric))))
);


--
-- Name: TABLE nota_evaluacion; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.nota_evaluacion IS 'Nota de cada estudiante en cada evaluación';


--
-- Name: COLUMN nota_evaluacion.nota; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.nota_evaluacion.nota IS 'De 0 al puntaje máximo de la evaluación; NULL = aún sin calificar';


--
-- Name: COLUMN nota_evaluacion.estado_entrega; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.nota_evaluacion.estado_entrega IS 'PENDIENTE, ENTREGADO, TARDIO o NO_ENTREGADO';


--
-- Name: COLUMN nota_evaluacion.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.nota_evaluacion.created_at IS 'Fecha de registro';


--
-- Name: COLUMN nota_evaluacion.updated_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.nota_evaluacion.updated_at IS 'Última modificación';


--
-- Name: nota_evaluacion_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.nota_evaluacion_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: nota_evaluacion_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.nota_evaluacion_id_seq OWNED BY public.nota_evaluacion.id;


--
-- Name: notificacion; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notificacion (
    id bigint NOT NULL,
    usuario_id bigint NOT NULL,
    tipo character varying(40) NOT NULL,
    titulo character varying(150) NOT NULL,
    mensaje character varying(400) NOT NULL,
    enlace character varying(255),
    leida_en timestamp(0) without time zone,
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: TABLE notificacion; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.notificacion IS 'Notificaciones de la campana';


--
-- Name: COLUMN notificacion.tipo; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.notificacion.tipo IS 'NOTA_PUBLICADA, FALTA_REGISTRADA, ACTIVIDAD_POR_VENCER, ALERTA_ASIGNADA, CIERRE_PROXIMO…';


--
-- Name: COLUMN notificacion.enlace; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.notificacion.enlace IS 'Pantalla a la que lleva';


--
-- Name: notificacion_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.notificacion_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: notificacion_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.notificacion_id_seq OWNED BY public.notificacion.id;


--
-- Name: periodo_academico; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.periodo_academico (
    id bigint NOT NULL,
    nombre character varying(60) NOT NULL COLLATE public.es_ci,
    fecha_inicio date NOT NULL,
    fecha_fin date NOT NULL,
    estado character varying(15) DEFAULT 'PLANIFICADO'::character varying NOT NULL,
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT ck_periodo_estado CHECK (((estado)::text = ANY ((ARRAY['PLANIFICADO'::character varying, 'EN_CURSO'::character varying, 'CERRADO'::character varying])::text[]))),
    CONSTRAINT ck_periodo_fechas CHECK ((fecha_fin > fecha_inicio))
);


--
-- Name: TABLE periodo_academico; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.periodo_academico IS 'Año escolar';


--
-- Name: COLUMN periodo_academico.nombre; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.periodo_academico.nombre IS 'Ej. 2026';


--
-- Name: COLUMN periodo_academico.estado; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.periodo_academico.estado IS 'PLANIFICADO, EN_CURSO o CERRADO';


--
-- Name: COLUMN periodo_academico.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.periodo_academico.created_at IS 'Fecha de registro';


--
-- Name: COLUMN periodo_academico.updated_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.periodo_academico.updated_at IS 'Última modificación';


--
-- Name: periodo_academico_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.periodo_academico_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: periodo_academico_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.periodo_academico_id_seq OWNED BY public.periodo_academico.id;


--
-- Name: persona; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.persona (
    id bigint NOT NULL,
    tipo_documento character varying(15) DEFAULT 'DNI'::character varying NOT NULL,
    numero_documento character varying(20) NOT NULL COLLATE public.es_ci,
    nombres character varying(100) NOT NULL COLLATE public.es_ci,
    apellidos character varying(100) NOT NULL COLLATE public.es_ci,
    fecha_nacimiento date,
    sexo character(1),
    celular character varying(20),
    correo character varying(120),
    direccion character varying(200),
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT ck_persona_sexo CHECK (((sexo IS NULL) OR (sexo = ANY (ARRAY['M'::bpchar, 'F'::bpchar])))),
    CONSTRAINT ck_persona_tipo_documento CHECK (((tipo_documento)::text = ANY ((ARRAY['DNI'::character varying, 'CE'::character varying, 'PASAPORTE'::character varying])::text[])))
);


--
-- Name: TABLE persona; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.persona IS 'Datos personales comunes de administrativos, docentes y estudiantes';


--
-- Name: COLUMN persona.tipo_documento; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.persona.tipo_documento IS 'DNI, CE o PASAPORTE';


--
-- Name: COLUMN persona.sexo; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.persona.sexo IS 'M o F';


--
-- Name: COLUMN persona.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.persona.created_at IS 'Fecha de registro';


--
-- Name: COLUMN persona.updated_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.persona.updated_at IS 'Última modificación';


--
-- Name: persona_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.persona_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: persona_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.persona_id_seq OWNED BY public.persona.id;


--
-- Name: personal_access_tokens; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.personal_access_tokens (
    id bigint NOT NULL,
    tokenable_type character varying(255) NOT NULL,
    tokenable_id bigint NOT NULL,
    name character varying(255) NOT NULL,
    token character varying(64) NOT NULL,
    abilities text,
    last_used_at timestamp(0) without time zone,
    expires_at timestamp(0) without time zone,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


--
-- Name: personal_access_tokens_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.personal_access_tokens_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: personal_access_tokens_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.personal_access_tokens_id_seq OWNED BY public.personal_access_tokens.id;


--
-- Name: personal_administrativo; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.personal_administrativo (
    id bigint NOT NULL,
    persona_id bigint NOT NULL,
    usuario_id bigint NOT NULL,
    cargo character varying(80),
    estado character varying(10) DEFAULT 'ACTIVO'::character varying NOT NULL,
    CONSTRAINT ck_administrativo_estado CHECK (((estado)::text = ANY ((ARRAY['ACTIVO'::character varying, 'INACTIVO'::character varying])::text[])))
);


--
-- Name: TABLE personal_administrativo; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.personal_administrativo IS 'Personal administrativo (rol ADMIN)';


--
-- Name: personal_administrativo_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.personal_administrativo_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: personal_administrativo_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.personal_administrativo_id_seq OWNED BY public.personal_administrativo.id;


--
-- Name: prediccion_riesgo; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.prediccion_riesgo (
    id bigint NOT NULL,
    matricula_id bigint NOT NULL,
    subperiodo_id bigint NOT NULL,
    modelo_id bigint NOT NULL,
    fecha timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    probabilidad numeric(5,4) NOT NULL,
    nivel_riesgo character varying(10) NOT NULL,
    features json NOT NULL,
    resumen_texto text,
    CONSTRAINT ck_prediccion_nivel CHECK (((nivel_riesgo)::text = ANY ((ARRAY['BAJO'::character varying, 'MEDIO'::character varying, 'ALTO'::character varying])::text[]))),
    CONSTRAINT ck_prediccion_probabilidad CHECK (((probabilidad >= (0)::numeric) AND (probabilidad <= (1)::numeric)))
);


--
-- Name: TABLE prediccion_riesgo; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.prediccion_riesgo IS 'Nivel de riesgo calculado para un estudiante en un bimestre';


--
-- Name: COLUMN prediccion_riesgo.probabilidad; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.prediccion_riesgo.probabilidad IS '0 a 1';


--
-- Name: COLUMN prediccion_riesgo.nivel_riesgo; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.prediccion_riesgo.nivel_riesgo IS 'BAJO, MEDIO o ALTO';


--
-- Name: COLUMN prediccion_riesgo.features; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.prediccion_riesgo.features IS 'Valores que vio el modelo';


--
-- Name: prediccion_riesgo_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.prediccion_riesgo_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: prediccion_riesgo_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.prediccion_riesgo_id_seq OWNED BY public.prediccion_riesgo.id;


--
-- Name: recomendacion; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.recomendacion (
    id bigint NOT NULL,
    prediccion_id bigint NOT NULL,
    descripcion character varying(400) NOT NULL,
    prioridad smallint DEFAULT '2'::smallint NOT NULL,
    CONSTRAINT ck_recomendacion_prioridad CHECK (((prioridad >= 1) AND (prioridad <= 3)))
);


--
-- Name: TABLE recomendacion; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.recomendacion IS 'Recomendaciones de intervención de una predicción';


--
-- Name: COLUMN recomendacion.prioridad; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.recomendacion.prioridad IS '1 alta, 2 media, 3 baja';


--
-- Name: recomendacion_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.recomendacion_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: recomendacion_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.recomendacion_id_seq OWNED BY public.recomendacion.id;


--
-- Name: recuperacion_password; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.recuperacion_password (
    id bigint NOT NULL,
    usuario_id bigint NOT NULL,
    token_hash character(64) NOT NULL,
    expira_en timestamp(0) without time zone NOT NULL,
    usado_en timestamp(0) without time zone,
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: TABLE recuperacion_password; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.recuperacion_password IS 'Enlaces de recuperación de contraseña (un solo uso, 30 minutos)';


--
-- Name: COLUMN recuperacion_password.token_hash; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.recuperacion_password.token_hash IS 'SHA-256 del token enviado por correo';


--
-- Name: recuperacion_password_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.recuperacion_password_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: recuperacion_password_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.recuperacion_password_id_seq OWNED BY public.recuperacion_password.id;


--
-- Name: rol; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.rol (
    id bigint NOT NULL,
    codigo character varying(20) NOT NULL,
    nombre character varying(60) NOT NULL,
    CONSTRAINT ck_rol_codigo CHECK (((codigo)::text = ANY ((ARRAY['ADMIN'::character varying, 'DOCENTE'::character varying, 'ESTUDIANTE'::character varying])::text[])))
);


--
-- Name: TABLE rol; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.rol IS 'Roles de acceso. El coordinador es un docente con ámbito de coordinación.';


--
-- Name: COLUMN rol.codigo; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.rol.codigo IS 'ADMIN, DOCENTE o ESTUDIANTE';


--
-- Name: rol_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.rol_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: rol_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.rol_id_seq OWNED BY public.rol.id;


--
-- Name: seccion; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.seccion (
    id bigint NOT NULL,
    nombre character varying(10) NOT NULL COLLATE public.es_ci
);


--
-- Name: TABLE seccion; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.seccion IS 'Secciones: "Única" o letras A, B, C…';


--
-- Name: seccion_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.seccion_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: seccion_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.seccion_id_seq OWNED BY public.seccion.id;


--
-- Name: sesion_clase; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sesion_clase (
    id bigint NOT NULL,
    curso_aula_id bigint NOT NULL,
    subperiodo_id bigint NOT NULL,
    fecha date NOT NULL,
    tema character varying(200),
    estado character varying(10) DEFAULT 'BORRADOR'::character varying NOT NULL,
    registrado_por bigint,
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT ck_sesion_estado CHECK (((estado)::text = ANY ((ARRAY['BORRADOR'::character varying, 'DEFINITIVO'::character varying])::text[])))
);


--
-- Name: TABLE sesion_clase; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.sesion_clase IS 'Clase dictada en una fecha (una por curso y día)';


--
-- Name: COLUMN sesion_clase.estado; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sesion_clase.estado IS 'BORRADOR o DEFINITIVO';


--
-- Name: COLUMN sesion_clase.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sesion_clase.created_at IS 'Fecha de registro';


--
-- Name: COLUMN sesion_clase.updated_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sesion_clase.updated_at IS 'Última modificación';


--
-- Name: sesion_clase_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.sesion_clase_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: sesion_clase_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.sesion_clase_id_seq OWNED BY public.sesion_clase.id;


--
-- Name: subperiodo; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.subperiodo (
    id bigint NOT NULL,
    periodo_id bigint NOT NULL,
    numero smallint NOT NULL,
    nombre character varying(40) NOT NULL COLLATE public.es_ci,
    fecha_inicio date NOT NULL,
    fecha_fin date NOT NULL,
    fecha_cierre_notas date NOT NULL,
    estado character varying(10) DEFAULT 'ABIERTO'::character varying NOT NULL,
    cerrado_en timestamp(0) without time zone,
    cerrado_por bigint,
    CONSTRAINT ck_subperiodo_estado CHECK (((estado)::text = ANY ((ARRAY['ABIERTO'::character varying, 'CERRADO'::character varying])::text[]))),
    CONSTRAINT ck_subperiodo_fechas CHECK (((fecha_fin > fecha_inicio) AND (fecha_cierre_notas >= fecha_inicio))),
    CONSTRAINT ck_subperiodo_numero CHECK (((numero >= 1) AND (numero <= 4)))
);


--
-- Name: TABLE subperiodo; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.subperiodo IS 'Bimestres del periodo';


--
-- Name: COLUMN subperiodo.numero; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.subperiodo.numero IS '1 a 4';


--
-- Name: COLUMN subperiodo.nombre; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.subperiodo.nombre IS 'Ej. III Bimestre';


--
-- Name: COLUMN subperiodo.fecha_cierre_notas; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.subperiodo.fecha_cierre_notas IS 'Al llegar esta fecha el bimestre se cierra solo';


--
-- Name: COLUMN subperiodo.estado; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.subperiodo.estado IS 'ABIERTO o CERRADO';


--
-- Name: subperiodo_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.subperiodo_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: subperiodo_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.subperiodo_id_seq OWNED BY public.subperiodo.id;


--
-- Name: tipo_evaluacion; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tipo_evaluacion (
    id bigint NOT NULL,
    nombre character varying(40) NOT NULL COLLATE public.es_ci,
    estado character varying(10) DEFAULT 'ACTIVO'::character varying NOT NULL,
    CONSTRAINT ck_tipo_evaluacion_estado CHECK (((estado)::text = ANY ((ARRAY['ACTIVO'::character varying, 'INACTIVO'::character varying])::text[])))
);


--
-- Name: TABLE tipo_evaluacion; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.tipo_evaluacion IS 'Tipos de evaluación configurables';


--
-- Name: COLUMN tipo_evaluacion.nombre; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.tipo_evaluacion.nombre IS 'Práctica, Proyecto, Examen, Semanal, Parcial…';


--
-- Name: tipo_evaluacion_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.tipo_evaluacion_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: tipo_evaluacion_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.tipo_evaluacion_id_seq OWNED BY public.tipo_evaluacion.id;


--
-- Name: tipo_incidencia; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tipo_incidencia (
    id bigint NOT NULL,
    nombre character varying(60) NOT NULL COLLATE public.es_ci,
    descripcion character varying(250)
);


--
-- Name: TABLE tipo_incidencia; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.tipo_incidencia IS 'Tipos de incidencia';


--
-- Name: tipo_incidencia_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.tipo_incidencia_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: tipo_incidencia_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.tipo_incidencia_id_seq OWNED BY public.tipo_incidencia.id;


--
-- Name: uso_prediccion; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.uso_prediccion (
    matricula_id bigint NOT NULL,
    corte date NOT NULL,
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: TABLE uso_prediccion; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.uso_prediccion IS 'Una fila por estudiante y corte semanal evaluado con la IA: es lo que descuenta del plan';


--
-- Name: COLUMN uso_prediccion.corte; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.uso_prediccion.corte IS 'Lunes de la semana evaluada';


--
-- Name: usuario; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.usuario (
    id bigint NOT NULL,
    rol_id bigint NOT NULL,
    username character varying(60) NOT NULL COLLATE public.es_ci,
    email character varying(120) COLLATE public.es_ci,
    password_hash character varying(255) NOT NULL,
    estado character varying(15) DEFAULT 'ACTIVO'::character varying NOT NULL,
    intentos_fallidos smallint DEFAULT '0'::smallint NOT NULL,
    bloqueado_hasta timestamp(0) without time zone,
    debe_cambiar_password boolean DEFAULT false NOT NULL,
    ultimo_acceso timestamp(0) without time zone,
    creado_por bigint,
    actualizado_por bigint,
    created_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT ck_usuario_estado CHECK (((estado)::text = ANY ((ARRAY['ACTIVO'::character varying, 'INACTIVO'::character varying, 'BLOQUEADO'::character varying])::text[])))
);


--
-- Name: TABLE usuario; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.usuario IS 'Cuentas de acceso al sistema';


--
-- Name: COLUMN usuario.username; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.usuario.username IS 'Admin: nombre de usuario; docente: DNI; estudiante: código';


--
-- Name: COLUMN usuario.email; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.usuario.email IS 'Correo para recuperar la contraseña';


--
-- Name: COLUMN usuario.password_hash; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.usuario.password_hash IS 'Contraseña cifrada con bcrypt';


--
-- Name: COLUMN usuario.estado; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.usuario.estado IS 'ACTIVO, INACTIVO o BLOQUEADO';


--
-- Name: COLUMN usuario.intentos_fallidos; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.usuario.intentos_fallidos IS 'Intentos de ingreso fallidos seguidos';


--
-- Name: COLUMN usuario.bloqueado_hasta; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.usuario.bloqueado_hasta IS 'Fin del bloqueo temporal; NULL con estado BLOQUEADO = hasta que el admin desbloquee';


--
-- Name: COLUMN usuario.debe_cambiar_password; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.usuario.debe_cambiar_password IS 'Contraseña temporal: debe cambiarla al ingresar';


--
-- Name: COLUMN usuario.created_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.usuario.created_at IS 'Fecha de registro';


--
-- Name: COLUMN usuario.updated_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.usuario.updated_at IS 'Última modificación';


--
-- Name: usuario_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.usuario_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: usuario_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.usuario_id_seq OWNED BY public.usuario.id;


--
-- Name: alerta_administrativa id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alerta_administrativa ALTER COLUMN id SET DEFAULT nextval('public.alerta_administrativa_id_seq'::regclass);


--
-- Name: alerta_estudiantil id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alerta_estudiantil ALTER COLUMN id SET DEFAULT nextval('public.alerta_estudiantil_id_seq'::regclass);


--
-- Name: apoderado id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.apoderado ALTER COLUMN id SET DEFAULT nextval('public.apoderado_id_seq'::regclass);


--
-- Name: archivo id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.archivo ALTER COLUMN id SET DEFAULT nextval('public.archivo_id_seq'::regclass);


--
-- Name: asignatura id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.asignatura ALTER COLUMN id SET DEFAULT nextval('public.asignatura_id_seq'::regclass);


--
-- Name: asistencia id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.asistencia ALTER COLUMN id SET DEFAULT nextval('public.asistencia_id_seq'::regclass);


--
-- Name: auditoria id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.auditoria ALTER COLUMN id SET DEFAULT nextval('public.auditoria_id_seq'::regclass);


--
-- Name: aula id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.aula ALTER COLUMN id SET DEFAULT nextval('public.aula_id_seq'::regclass);


--
-- Name: calificacion_periodo id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.calificacion_periodo ALTER COLUMN id SET DEFAULT nextval('public.calificacion_periodo_id_seq'::regclass);


--
-- Name: coordinacion id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.coordinacion ALTER COLUMN id SET DEFAULT nextval('public.coordinacion_id_seq'::regclass);


--
-- Name: curso_aula id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.curso_aula ALTER COLUMN id SET DEFAULT nextval('public.curso_aula_id_seq'::regclass);


--
-- Name: docente id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.docente ALTER COLUMN id SET DEFAULT nextval('public.docente_id_seq'::regclass);


--
-- Name: entrega id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.entrega ALTER COLUMN id SET DEFAULT nextval('public.entrega_id_seq'::regclass);


--
-- Name: escala_literal id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.escala_literal ALTER COLUMN id SET DEFAULT nextval('public.escala_literal_id_seq'::regclass);


--
-- Name: estudiante id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.estudiante ALTER COLUMN id SET DEFAULT nextval('public.estudiante_id_seq'::regclass);


--
-- Name: evaluacion id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evaluacion ALTER COLUMN id SET DEFAULT nextval('public.evaluacion_id_seq'::regclass);


--
-- Name: factor_riesgo id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.factor_riesgo ALTER COLUMN id SET DEFAULT nextval('public.factor_riesgo_id_seq'::regclass);


--
-- Name: grado id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.grado ALTER COLUMN id SET DEFAULT nextval('public.grado_id_seq'::regclass);


--
-- Name: historial_alerta id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.historial_alerta ALTER COLUMN id SET DEFAULT nextval('public.historial_alerta_id_seq'::regclass);


--
-- Name: horario id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.horario ALTER COLUMN id SET DEFAULT nextval('public.horario_id_seq'::regclass);


--
-- Name: incidencia id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.incidencia ALTER COLUMN id SET DEFAULT nextval('public.incidencia_id_seq'::regclass);


--
-- Name: institucion id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.institucion ALTER COLUMN id SET DEFAULT nextval('public.institucion_id_seq'::regclass);


--
-- Name: intervencion id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.intervencion ALTER COLUMN id SET DEFAULT nextval('public.intervencion_id_seq'::regclass);


--
-- Name: llamada_direccion id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.llamada_direccion ALTER COLUMN id SET DEFAULT nextval('public.llamada_direccion_id_seq'::regclass);


--
-- Name: matricula id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.matricula ALTER COLUMN id SET DEFAULT nextval('public.matricula_id_seq'::regclass);


--
-- Name: migrations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.migrations ALTER COLUMN id SET DEFAULT nextval('public.migrations_id_seq'::regclass);


--
-- Name: modelo_ml id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.modelo_ml ALTER COLUMN id SET DEFAULT nextval('public.modelo_ml_id_seq'::regclass);


--
-- Name: nota_evaluacion id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.nota_evaluacion ALTER COLUMN id SET DEFAULT nextval('public.nota_evaluacion_id_seq'::regclass);


--
-- Name: notificacion id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notificacion ALTER COLUMN id SET DEFAULT nextval('public.notificacion_id_seq'::regclass);


--
-- Name: periodo_academico id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.periodo_academico ALTER COLUMN id SET DEFAULT nextval('public.periodo_academico_id_seq'::regclass);


--
-- Name: persona id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.persona ALTER COLUMN id SET DEFAULT nextval('public.persona_id_seq'::regclass);


--
-- Name: personal_access_tokens id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.personal_access_tokens ALTER COLUMN id SET DEFAULT nextval('public.personal_access_tokens_id_seq'::regclass);


--
-- Name: personal_administrativo id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.personal_administrativo ALTER COLUMN id SET DEFAULT nextval('public.personal_administrativo_id_seq'::regclass);


--
-- Name: prediccion_riesgo id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.prediccion_riesgo ALTER COLUMN id SET DEFAULT nextval('public.prediccion_riesgo_id_seq'::regclass);


--
-- Name: recomendacion id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recomendacion ALTER COLUMN id SET DEFAULT nextval('public.recomendacion_id_seq'::regclass);


--
-- Name: recuperacion_password id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recuperacion_password ALTER COLUMN id SET DEFAULT nextval('public.recuperacion_password_id_seq'::regclass);


--
-- Name: rol id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rol ALTER COLUMN id SET DEFAULT nextval('public.rol_id_seq'::regclass);


--
-- Name: seccion id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.seccion ALTER COLUMN id SET DEFAULT nextval('public.seccion_id_seq'::regclass);


--
-- Name: sesion_clase id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sesion_clase ALTER COLUMN id SET DEFAULT nextval('public.sesion_clase_id_seq'::regclass);


--
-- Name: subperiodo id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.subperiodo ALTER COLUMN id SET DEFAULT nextval('public.subperiodo_id_seq'::regclass);


--
-- Name: tipo_evaluacion id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tipo_evaluacion ALTER COLUMN id SET DEFAULT nextval('public.tipo_evaluacion_id_seq'::regclass);


--
-- Name: tipo_incidencia id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tipo_incidencia ALTER COLUMN id SET DEFAULT nextval('public.tipo_incidencia_id_seq'::regclass);


--
-- Name: usuario id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usuario ALTER COLUMN id SET DEFAULT nextval('public.usuario_id_seq'::regclass);


--
-- Name: alerta_administrativa alerta_administrativa_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alerta_administrativa
    ADD CONSTRAINT alerta_administrativa_pkey PRIMARY KEY (id);


--
-- Name: alerta_estudiantil alerta_estudiantil_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alerta_estudiantil
    ADD CONSTRAINT alerta_estudiantil_pkey PRIMARY KEY (id);


--
-- Name: alerta_estudiantil alerta_estudiantil_prediccion_id_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alerta_estudiantil
    ADD CONSTRAINT alerta_estudiantil_prediccion_id_unique UNIQUE (prediccion_id);


--
-- Name: apoderado apoderado_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.apoderado
    ADD CONSTRAINT apoderado_pkey PRIMARY KEY (id);


--
-- Name: archivo archivo_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.archivo
    ADD CONSTRAINT archivo_pkey PRIMARY KEY (id);


--
-- Name: asignatura asignatura_codigo_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.asignatura
    ADD CONSTRAINT asignatura_codigo_unique UNIQUE (codigo);


--
-- Name: asignatura asignatura_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.asignatura
    ADD CONSTRAINT asignatura_pkey PRIMARY KEY (id);


--
-- Name: asistencia asistencia_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.asistencia
    ADD CONSTRAINT asistencia_pkey PRIMARY KEY (id);


--
-- Name: auditoria auditoria_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.auditoria
    ADD CONSTRAINT auditoria_pkey PRIMARY KEY (id);


--
-- Name: aula aula_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.aula
    ADD CONSTRAINT aula_pkey PRIMARY KEY (id);


--
-- Name: calificacion_periodo calificacion_periodo_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.calificacion_periodo
    ADD CONSTRAINT calificacion_periodo_pkey PRIMARY KEY (id);


--
-- Name: captcha_desafio captcha_desafio_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.captcha_desafio
    ADD CONSTRAINT captcha_desafio_pkey PRIMARY KEY (id);


--
-- Name: coordinacion coordinacion_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.coordinacion
    ADD CONSTRAINT coordinacion_pkey PRIMARY KEY (id);


--
-- Name: curso_aula curso_aula_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.curso_aula
    ADD CONSTRAINT curso_aula_pkey PRIMARY KEY (id);


--
-- Name: docente docente_persona_id_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.docente
    ADD CONSTRAINT docente_persona_id_unique UNIQUE (persona_id);


--
-- Name: docente docente_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.docente
    ADD CONSTRAINT docente_pkey PRIMARY KEY (id);


--
-- Name: docente docente_usuario_id_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.docente
    ADD CONSTRAINT docente_usuario_id_unique UNIQUE (usuario_id);


--
-- Name: entrega entrega_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.entrega
    ADD CONSTRAINT entrega_pkey PRIMARY KEY (id);


--
-- Name: escala_literal escala_literal_codigo_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.escala_literal
    ADD CONSTRAINT escala_literal_codigo_unique UNIQUE (codigo);


--
-- Name: escala_literal escala_literal_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.escala_literal
    ADD CONSTRAINT escala_literal_pkey PRIMARY KEY (id);


--
-- Name: estudiante estudiante_codigo_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.estudiante
    ADD CONSTRAINT estudiante_codigo_unique UNIQUE (codigo);


--
-- Name: estudiante estudiante_persona_id_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.estudiante
    ADD CONSTRAINT estudiante_persona_id_unique UNIQUE (persona_id);


--
-- Name: estudiante estudiante_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.estudiante
    ADD CONSTRAINT estudiante_pkey PRIMARY KEY (id);


--
-- Name: estudiante estudiante_usuario_id_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.estudiante
    ADD CONSTRAINT estudiante_usuario_id_unique UNIQUE (usuario_id);


--
-- Name: evaluacion_material evaluacion_material_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evaluacion_material
    ADD CONSTRAINT evaluacion_material_pkey PRIMARY KEY (evaluacion_id, archivo_id);


--
-- Name: evaluacion evaluacion_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evaluacion
    ADD CONSTRAINT evaluacion_pkey PRIMARY KEY (id);


--
-- Name: factor_riesgo factor_riesgo_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.factor_riesgo
    ADD CONSTRAINT factor_riesgo_pkey PRIMARY KEY (id);


--
-- Name: grado grado_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.grado
    ADD CONSTRAINT grado_pkey PRIMARY KEY (id);


--
-- Name: historial_alerta historial_alerta_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.historial_alerta
    ADD CONSTRAINT historial_alerta_pkey PRIMARY KEY (id);


--
-- Name: horario horario_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.horario
    ADD CONSTRAINT horario_pkey PRIMARY KEY (id);


--
-- Name: incidencia incidencia_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.incidencia
    ADD CONSTRAINT incidencia_pkey PRIMARY KEY (id);


--
-- Name: institucion institucion_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.institucion
    ADD CONSTRAINT institucion_pkey PRIMARY KEY (id);


--
-- Name: intervencion intervencion_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.intervencion
    ADD CONSTRAINT intervencion_pkey PRIMARY KEY (id);


--
-- Name: llamada_direccion llamada_direccion_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.llamada_direccion
    ADD CONSTRAINT llamada_direccion_pkey PRIMARY KEY (id);


--
-- Name: matricula matricula_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.matricula
    ADD CONSTRAINT matricula_pkey PRIMARY KEY (id);


--
-- Name: migrations migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.migrations
    ADD CONSTRAINT migrations_pkey PRIMARY KEY (id);


--
-- Name: modelo_ml modelo_ml_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.modelo_ml
    ADD CONSTRAINT modelo_ml_pkey PRIMARY KEY (id);


--
-- Name: nota_evaluacion nota_evaluacion_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.nota_evaluacion
    ADD CONSTRAINT nota_evaluacion_pkey PRIMARY KEY (id);


--
-- Name: notificacion notificacion_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notificacion
    ADD CONSTRAINT notificacion_pkey PRIMARY KEY (id);


--
-- Name: periodo_academico periodo_academico_nombre_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.periodo_academico
    ADD CONSTRAINT periodo_academico_nombre_unique UNIQUE (nombre);


--
-- Name: periodo_academico periodo_academico_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.periodo_academico
    ADD CONSTRAINT periodo_academico_pkey PRIMARY KEY (id);


--
-- Name: persona persona_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.persona
    ADD CONSTRAINT persona_pkey PRIMARY KEY (id);


--
-- Name: personal_access_tokens personal_access_tokens_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.personal_access_tokens
    ADD CONSTRAINT personal_access_tokens_pkey PRIMARY KEY (id);


--
-- Name: personal_access_tokens personal_access_tokens_token_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.personal_access_tokens
    ADD CONSTRAINT personal_access_tokens_token_unique UNIQUE (token);


--
-- Name: personal_administrativo personal_administrativo_persona_id_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.personal_administrativo
    ADD CONSTRAINT personal_administrativo_persona_id_unique UNIQUE (persona_id);


--
-- Name: personal_administrativo personal_administrativo_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.personal_administrativo
    ADD CONSTRAINT personal_administrativo_pkey PRIMARY KEY (id);


--
-- Name: personal_administrativo personal_administrativo_usuario_id_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.personal_administrativo
    ADD CONSTRAINT personal_administrativo_usuario_id_unique UNIQUE (usuario_id);


--
-- Name: prediccion_riesgo prediccion_riesgo_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.prediccion_riesgo
    ADD CONSTRAINT prediccion_riesgo_pkey PRIMARY KEY (id);


--
-- Name: recomendacion recomendacion_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recomendacion
    ADD CONSTRAINT recomendacion_pkey PRIMARY KEY (id);


--
-- Name: recuperacion_password recuperacion_password_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recuperacion_password
    ADD CONSTRAINT recuperacion_password_pkey PRIMARY KEY (id);


--
-- Name: recuperacion_password recuperacion_password_token_hash_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recuperacion_password
    ADD CONSTRAINT recuperacion_password_token_hash_unique UNIQUE (token_hash);


--
-- Name: rol rol_codigo_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rol
    ADD CONSTRAINT rol_codigo_unique UNIQUE (codigo);


--
-- Name: rol rol_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rol
    ADD CONSTRAINT rol_pkey PRIMARY KEY (id);


--
-- Name: seccion seccion_nombre_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.seccion
    ADD CONSTRAINT seccion_nombre_unique UNIQUE (nombre);


--
-- Name: seccion seccion_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.seccion
    ADD CONSTRAINT seccion_pkey PRIMARY KEY (id);


--
-- Name: sesion_clase sesion_clase_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sesion_clase
    ADD CONSTRAINT sesion_clase_pkey PRIMARY KEY (id);


--
-- Name: subperiodo subperiodo_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.subperiodo
    ADD CONSTRAINT subperiodo_pkey PRIMARY KEY (id);


--
-- Name: tipo_evaluacion tipo_evaluacion_nombre_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tipo_evaluacion
    ADD CONSTRAINT tipo_evaluacion_nombre_unique UNIQUE (nombre);


--
-- Name: tipo_evaluacion tipo_evaluacion_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tipo_evaluacion
    ADD CONSTRAINT tipo_evaluacion_pkey PRIMARY KEY (id);


--
-- Name: tipo_incidencia tipo_incidencia_nombre_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tipo_incidencia
    ADD CONSTRAINT tipo_incidencia_nombre_unique UNIQUE (nombre);


--
-- Name: tipo_incidencia tipo_incidencia_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tipo_incidencia
    ADD CONSTRAINT tipo_incidencia_pkey PRIMARY KEY (id);


--
-- Name: uso_prediccion uso_prediccion_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.uso_prediccion
    ADD CONSTRAINT uso_prediccion_pkey PRIMARY KEY (matricula_id, corte);


--
-- Name: usuario usuario_email_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usuario
    ADD CONSTRAINT usuario_email_unique UNIQUE (email);


--
-- Name: usuario usuario_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usuario
    ADD CONSTRAINT usuario_pkey PRIMARY KEY (id);


--
-- Name: usuario usuario_username_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usuario
    ADD CONSTRAINT usuario_username_unique UNIQUE (username);


--
-- Name: asistencia ux_asistencia; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.asistencia
    ADD CONSTRAINT ux_asistencia UNIQUE (sesion_clase_id, matricula_id);


--
-- Name: aula ux_aula_grado_seccion; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.aula
    ADD CONSTRAINT ux_aula_grado_seccion UNIQUE (periodo_id, grado_id, seccion_id);


--
-- Name: aula ux_aula_periodo; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.aula
    ADD CONSTRAINT ux_aula_periodo UNIQUE (id, periodo_id);


--
-- Name: calificacion_periodo ux_calificacion; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.calificacion_periodo
    ADD CONSTRAINT ux_calificacion UNIQUE (matricula_id, curso_aula_id, subperiodo_id);


--
-- Name: curso_aula ux_curso_aula; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.curso_aula
    ADD CONSTRAINT ux_curso_aula UNIQUE (aula_id, asignatura_id);


--
-- Name: entrega ux_entrega; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.entrega
    ADD CONSTRAINT ux_entrega UNIQUE (evaluacion_id, matricula_id);


--
-- Name: grado ux_grado_nivel_numero; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.grado
    ADD CONSTRAINT ux_grado_nivel_numero UNIQUE (nivel, numero);


--
-- Name: matricula ux_matricula_estudiante_periodo; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.matricula
    ADD CONSTRAINT ux_matricula_estudiante_periodo UNIQUE (estudiante_id, periodo_id);


--
-- Name: modelo_ml ux_modelo_version; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.modelo_ml
    ADD CONSTRAINT ux_modelo_version UNIQUE (nombre, version);


--
-- Name: nota_evaluacion ux_nota_evaluacion; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.nota_evaluacion
    ADD CONSTRAINT ux_nota_evaluacion UNIQUE (evaluacion_id, matricula_id);


--
-- Name: persona ux_persona_documento; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.persona
    ADD CONSTRAINT ux_persona_documento UNIQUE (tipo_documento, numero_documento);


--
-- Name: sesion_clase ux_sesion_clase; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sesion_clase
    ADD CONSTRAINT ux_sesion_clase UNIQUE (curso_aula_id, fecha);


--
-- Name: subperiodo ux_subperiodo_numero; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.subperiodo
    ADD CONSTRAINT ux_subperiodo_numero UNIQUE (periodo_id, numero);


--
-- Name: ix_alerta_responsable; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_alerta_responsable ON public.alerta_estudiantil USING btree (responsable_docente_id, estado);


--
-- Name: ix_asistencia_matricula; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_asistencia_matricula ON public.asistencia USING btree (matricula_id);


--
-- Name: ix_auditoria_entidad; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_auditoria_entidad ON public.auditoria USING btree (entidad, entidad_id);


--
-- Name: ix_captcha_expira; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_captcha_expira ON public.captcha_desafio USING btree (expira_en);


--
-- Name: ix_coordinacion_docente; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_coordinacion_docente ON public.coordinacion USING btree (docente_id, periodo_id);


--
-- Name: ix_curso_aula_docente; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_curso_aula_docente ON public.curso_aula USING btree (docente_id);


--
-- Name: ix_evaluacion_curso; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_evaluacion_curso ON public.evaluacion USING btree (curso_aula_id, subperiodo_id);


--
-- Name: ix_evaluacion_subperiodo; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_evaluacion_subperiodo ON public.evaluacion USING btree (subperiodo_id);


--
-- Name: ix_factor_prediccion; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_factor_prediccion ON public.factor_riesgo USING btree (prediccion_id);


--
-- Name: ix_historial_alerta; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_historial_alerta ON public.historial_alerta USING btree (alerta_id, fecha);


--
-- Name: ix_incidencia_matricula; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_incidencia_matricula ON public.incidencia USING btree (matricula_id);


--
-- Name: ix_llamada_matricula; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_llamada_matricula ON public.llamada_direccion USING btree (matricula_id, fecha);


--
-- Name: ix_matricula_aula; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_matricula_aula ON public.matricula USING btree (aula_id);


--
-- Name: ix_nota_matricula; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_nota_matricula ON public.nota_evaluacion USING btree (matricula_id);


--
-- Name: ix_notificacion_usuario; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_notificacion_usuario ON public.notificacion USING btree (usuario_id, leida_en);


--
-- Name: ix_persona_nombre; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_persona_nombre ON public.persona USING btree (apellidos, nombres);


--
-- Name: ix_prediccion_matricula; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_prediccion_matricula ON public.prediccion_riesgo USING btree (matricula_id, fecha);


--
-- Name: ix_prediccion_nivel; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_prediccion_nivel ON public.prediccion_riesgo USING btree (subperiodo_id, nivel_riesgo);


--
-- Name: ix_uso_corte; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_uso_corte ON public.uso_prediccion USING btree (corte);


--
-- Name: ix_usuario_rol; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_usuario_rol ON public.usuario USING btree (rol_id);


--
-- Name: personal_access_tokens_tokenable_type_tokenable_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX personal_access_tokens_tokenable_type_tokenable_id_index ON public.personal_access_tokens USING btree (tokenable_type, tokenable_id);


--
-- Name: ux_alerta_activa; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ux_alerta_activa ON public.alerta_estudiantil USING btree (matricula_id, subperiodo_id) WHERE ((estado)::text = ANY ((ARRAY['NUEVA'::character varying, 'EN_SEGUIMIENTO'::character varying])::text[]));


--
-- Name: ux_alerta_admin_abierta; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ux_alerta_admin_abierta ON public.alerta_administrativa USING btree (clave) WHERE ((estado)::text = 'ABIERTA'::text);


--
-- Name: ux_apoderado_principal; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ux_apoderado_principal ON public.apoderado USING btree (estudiante_id) WHERE es_principal;


--
-- Name: ux_modelo_activo; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ux_modelo_activo ON public.modelo_ml USING btree ((true)) WHERE activo;


--
-- Name: ux_periodo_en_curso; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ux_periodo_en_curso ON public.periodo_academico USING btree ((true)) WHERE ((estado)::text = 'EN_CURSO'::text);


--
-- Name: alerta_administrativa tg_alerta_administrativa_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER tg_alerta_administrativa_updated_at BEFORE UPDATE ON public.alerta_administrativa FOR EACH ROW EXECUTE FUNCTION public.fn_marcar_updated_at();


--
-- Name: asistencia tg_asistencia_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER tg_asistencia_updated_at BEFORE UPDATE ON public.asistencia FOR EACH ROW EXECUTE FUNCTION public.fn_marcar_updated_at();


--
-- Name: calificacion_periodo tg_calificacion_periodo_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER tg_calificacion_periodo_updated_at BEFORE UPDATE ON public.calificacion_periodo FOR EACH ROW EXECUTE FUNCTION public.fn_marcar_updated_at();


--
-- Name: coordinacion tg_coordinacion_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER tg_coordinacion_updated_at BEFORE UPDATE ON public.coordinacion FOR EACH ROW EXECUTE FUNCTION public.fn_marcar_updated_at();


--
-- Name: entrega tg_entrega_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER tg_entrega_updated_at BEFORE UPDATE ON public.entrega FOR EACH ROW EXECUTE FUNCTION public.fn_marcar_updated_at();


--
-- Name: evaluacion tg_evaluacion_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER tg_evaluacion_updated_at BEFORE UPDATE ON public.evaluacion FOR EACH ROW EXECUTE FUNCTION public.fn_marcar_updated_at();


--
-- Name: incidencia tg_incidencia_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER tg_incidencia_updated_at BEFORE UPDATE ON public.incidencia FOR EACH ROW EXECUTE FUNCTION public.fn_marcar_updated_at();


--
-- Name: institucion tg_institucion_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER tg_institucion_updated_at BEFORE UPDATE ON public.institucion FOR EACH ROW EXECUTE FUNCTION public.fn_marcar_updated_at();


--
-- Name: llamada_direccion tg_llamada_direccion_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER tg_llamada_direccion_updated_at BEFORE UPDATE ON public.llamada_direccion FOR EACH ROW EXECUTE FUNCTION public.fn_marcar_updated_at();


--
-- Name: matricula tg_matricula_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER tg_matricula_updated_at BEFORE UPDATE ON public.matricula FOR EACH ROW EXECUTE FUNCTION public.fn_marcar_updated_at();


--
-- Name: nota_evaluacion tg_nota_evaluacion_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER tg_nota_evaluacion_updated_at BEFORE UPDATE ON public.nota_evaluacion FOR EACH ROW EXECUTE FUNCTION public.fn_marcar_updated_at();


--
-- Name: periodo_academico tg_periodo_academico_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER tg_periodo_academico_updated_at BEFORE UPDATE ON public.periodo_academico FOR EACH ROW EXECUTE FUNCTION public.fn_marcar_updated_at();


--
-- Name: persona tg_persona_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER tg_persona_updated_at BEFORE UPDATE ON public.persona FOR EACH ROW EXECUTE FUNCTION public.fn_marcar_updated_at();


--
-- Name: sesion_clase tg_sesion_clase_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER tg_sesion_clase_updated_at BEFORE UPDATE ON public.sesion_clase FOR EACH ROW EXECUTE FUNCTION public.fn_marcar_updated_at();


--
-- Name: usuario tg_usuario_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER tg_usuario_updated_at BEFORE UPDATE ON public.usuario FOR EACH ROW EXECUTE FUNCTION public.fn_marcar_updated_at();


--
-- Name: alerta_estudiantil alerta_estudiantil_matricula_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alerta_estudiantil
    ADD CONSTRAINT alerta_estudiantil_matricula_id_foreign FOREIGN KEY (matricula_id) REFERENCES public.matricula(id);


--
-- Name: alerta_estudiantil alerta_estudiantil_prediccion_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alerta_estudiantil
    ADD CONSTRAINT alerta_estudiantil_prediccion_id_foreign FOREIGN KEY (prediccion_id) REFERENCES public.prediccion_riesgo(id);


--
-- Name: alerta_estudiantil alerta_estudiantil_responsable_docente_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alerta_estudiantil
    ADD CONSTRAINT alerta_estudiantil_responsable_docente_id_foreign FOREIGN KEY (responsable_docente_id) REFERENCES public.docente(id);


--
-- Name: alerta_estudiantil alerta_estudiantil_subperiodo_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alerta_estudiantil
    ADD CONSTRAINT alerta_estudiantil_subperiodo_id_foreign FOREIGN KEY (subperiodo_id) REFERENCES public.subperiodo(id);


--
-- Name: apoderado apoderado_estudiante_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.apoderado
    ADD CONSTRAINT apoderado_estudiante_id_foreign FOREIGN KEY (estudiante_id) REFERENCES public.estudiante(id) ON DELETE CASCADE;


--
-- Name: archivo archivo_subido_por_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.archivo
    ADD CONSTRAINT archivo_subido_por_foreign FOREIGN KEY (subido_por) REFERENCES public.usuario(id);


--
-- Name: asistencia asistencia_matricula_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.asistencia
    ADD CONSTRAINT asistencia_matricula_id_foreign FOREIGN KEY (matricula_id) REFERENCES public.matricula(id);


--
-- Name: asistencia asistencia_modificado_por_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.asistencia
    ADD CONSTRAINT asistencia_modificado_por_foreign FOREIGN KEY (modificado_por) REFERENCES public.usuario(id);


--
-- Name: asistencia asistencia_registrado_por_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.asistencia
    ADD CONSTRAINT asistencia_registrado_por_foreign FOREIGN KEY (registrado_por) REFERENCES public.usuario(id);


--
-- Name: asistencia asistencia_sesion_clase_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.asistencia
    ADD CONSTRAINT asistencia_sesion_clase_id_foreign FOREIGN KEY (sesion_clase_id) REFERENCES public.sesion_clase(id) ON DELETE CASCADE;


--
-- Name: auditoria auditoria_usuario_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.auditoria
    ADD CONSTRAINT auditoria_usuario_id_foreign FOREIGN KEY (usuario_id) REFERENCES public.usuario(id);


--
-- Name: aula aula_grado_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.aula
    ADD CONSTRAINT aula_grado_id_foreign FOREIGN KEY (grado_id) REFERENCES public.grado(id);


--
-- Name: aula aula_periodo_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.aula
    ADD CONSTRAINT aula_periodo_id_foreign FOREIGN KEY (periodo_id) REFERENCES public.periodo_academico(id);


--
-- Name: aula aula_seccion_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.aula
    ADD CONSTRAINT aula_seccion_id_foreign FOREIGN KEY (seccion_id) REFERENCES public.seccion(id);


--
-- Name: aula aula_tutor_docente_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.aula
    ADD CONSTRAINT aula_tutor_docente_id_foreign FOREIGN KEY (tutor_docente_id) REFERENCES public.docente(id);


--
-- Name: calificacion_periodo calificacion_periodo_curso_aula_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.calificacion_periodo
    ADD CONSTRAINT calificacion_periodo_curso_aula_id_foreign FOREIGN KEY (curso_aula_id) REFERENCES public.curso_aula(id);


--
-- Name: calificacion_periodo calificacion_periodo_matricula_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.calificacion_periodo
    ADD CONSTRAINT calificacion_periodo_matricula_id_foreign FOREIGN KEY (matricula_id) REFERENCES public.matricula(id);


--
-- Name: calificacion_periodo calificacion_periodo_publicado_por_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.calificacion_periodo
    ADD CONSTRAINT calificacion_periodo_publicado_por_foreign FOREIGN KEY (publicado_por) REFERENCES public.usuario(id);


--
-- Name: calificacion_periodo calificacion_periodo_subperiodo_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.calificacion_periodo
    ADD CONSTRAINT calificacion_periodo_subperiodo_id_foreign FOREIGN KEY (subperiodo_id) REFERENCES public.subperiodo(id);


--
-- Name: coordinacion coordinacion_aula_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.coordinacion
    ADD CONSTRAINT coordinacion_aula_id_foreign FOREIGN KEY (aula_id) REFERENCES public.aula(id);


--
-- Name: coordinacion coordinacion_docente_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.coordinacion
    ADD CONSTRAINT coordinacion_docente_id_foreign FOREIGN KEY (docente_id) REFERENCES public.docente(id);


--
-- Name: coordinacion coordinacion_grado_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.coordinacion
    ADD CONSTRAINT coordinacion_grado_id_foreign FOREIGN KEY (grado_id) REFERENCES public.grado(id);


--
-- Name: coordinacion coordinacion_periodo_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.coordinacion
    ADD CONSTRAINT coordinacion_periodo_id_foreign FOREIGN KEY (periodo_id) REFERENCES public.periodo_academico(id);


--
-- Name: curso_aula curso_aula_asignatura_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.curso_aula
    ADD CONSTRAINT curso_aula_asignatura_id_foreign FOREIGN KEY (asignatura_id) REFERENCES public.asignatura(id);


--
-- Name: curso_aula curso_aula_aula_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.curso_aula
    ADD CONSTRAINT curso_aula_aula_id_foreign FOREIGN KEY (aula_id) REFERENCES public.aula(id);


--
-- Name: curso_aula curso_aula_docente_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.curso_aula
    ADD CONSTRAINT curso_aula_docente_id_foreign FOREIGN KEY (docente_id) REFERENCES public.docente(id);


--
-- Name: docente docente_persona_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.docente
    ADD CONSTRAINT docente_persona_id_foreign FOREIGN KEY (persona_id) REFERENCES public.persona(id);


--
-- Name: docente docente_usuario_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.docente
    ADD CONSTRAINT docente_usuario_id_foreign FOREIGN KEY (usuario_id) REFERENCES public.usuario(id);


--
-- Name: entrega entrega_archivo_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.entrega
    ADD CONSTRAINT entrega_archivo_id_foreign FOREIGN KEY (archivo_id) REFERENCES public.archivo(id);


--
-- Name: entrega entrega_evaluacion_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.entrega
    ADD CONSTRAINT entrega_evaluacion_id_foreign FOREIGN KEY (evaluacion_id) REFERENCES public.evaluacion(id) ON DELETE CASCADE;


--
-- Name: entrega entrega_matricula_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.entrega
    ADD CONSTRAINT entrega_matricula_id_foreign FOREIGN KEY (matricula_id) REFERENCES public.matricula(id);


--
-- Name: estudiante estudiante_persona_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.estudiante
    ADD CONSTRAINT estudiante_persona_id_foreign FOREIGN KEY (persona_id) REFERENCES public.persona(id);


--
-- Name: estudiante estudiante_usuario_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.estudiante
    ADD CONSTRAINT estudiante_usuario_id_foreign FOREIGN KEY (usuario_id) REFERENCES public.usuario(id);


--
-- Name: evaluacion evaluacion_creado_por_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evaluacion
    ADD CONSTRAINT evaluacion_creado_por_foreign FOREIGN KEY (creado_por) REFERENCES public.usuario(id);


--
-- Name: evaluacion evaluacion_curso_aula_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evaluacion
    ADD CONSTRAINT evaluacion_curso_aula_id_foreign FOREIGN KEY (curso_aula_id) REFERENCES public.curso_aula(id);


--
-- Name: evaluacion_material evaluacion_material_archivo_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evaluacion_material
    ADD CONSTRAINT evaluacion_material_archivo_id_foreign FOREIGN KEY (archivo_id) REFERENCES public.archivo(id) ON DELETE CASCADE;


--
-- Name: evaluacion_material evaluacion_material_evaluacion_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evaluacion_material
    ADD CONSTRAINT evaluacion_material_evaluacion_id_foreign FOREIGN KEY (evaluacion_id) REFERENCES public.evaluacion(id) ON DELETE CASCADE;


--
-- Name: evaluacion evaluacion_subperiodo_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evaluacion
    ADD CONSTRAINT evaluacion_subperiodo_id_foreign FOREIGN KEY (subperiodo_id) REFERENCES public.subperiodo(id);


--
-- Name: evaluacion evaluacion_tipo_evaluacion_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evaluacion
    ADD CONSTRAINT evaluacion_tipo_evaluacion_id_foreign FOREIGN KEY (tipo_evaluacion_id) REFERENCES public.tipo_evaluacion(id);


--
-- Name: factor_riesgo factor_riesgo_prediccion_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.factor_riesgo
    ADD CONSTRAINT factor_riesgo_prediccion_id_foreign FOREIGN KEY (prediccion_id) REFERENCES public.prediccion_riesgo(id) ON DELETE CASCADE;


--
-- Name: matricula fk_matricula_aula_periodo; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.matricula
    ADD CONSTRAINT fk_matricula_aula_periodo FOREIGN KEY (aula_id, periodo_id) REFERENCES public.aula(id, periodo_id);


--
-- Name: historial_alerta historial_alerta_alerta_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.historial_alerta
    ADD CONSTRAINT historial_alerta_alerta_id_foreign FOREIGN KEY (alerta_id) REFERENCES public.alerta_estudiantil(id) ON DELETE CASCADE;


--
-- Name: historial_alerta historial_alerta_usuario_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.historial_alerta
    ADD CONSTRAINT historial_alerta_usuario_id_foreign FOREIGN KEY (usuario_id) REFERENCES public.usuario(id);


--
-- Name: horario horario_curso_aula_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.horario
    ADD CONSTRAINT horario_curso_aula_id_foreign FOREIGN KEY (curso_aula_id) REFERENCES public.curso_aula(id) ON DELETE CASCADE;


--
-- Name: incidencia incidencia_matricula_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.incidencia
    ADD CONSTRAINT incidencia_matricula_id_foreign FOREIGN KEY (matricula_id) REFERENCES public.matricula(id);


--
-- Name: incidencia incidencia_registrado_por_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.incidencia
    ADD CONSTRAINT incidencia_registrado_por_foreign FOREIGN KEY (registrado_por) REFERENCES public.usuario(id);


--
-- Name: incidencia incidencia_tipo_incidencia_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.incidencia
    ADD CONSTRAINT incidencia_tipo_incidencia_id_foreign FOREIGN KEY (tipo_incidencia_id) REFERENCES public.tipo_incidencia(id);


--
-- Name: institucion institucion_logo_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.institucion
    ADD CONSTRAINT institucion_logo_id_foreign FOREIGN KEY (logo_id) REFERENCES public.archivo(id) ON DELETE SET NULL;


--
-- Name: intervencion intervencion_alerta_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.intervencion
    ADD CONSTRAINT intervencion_alerta_id_foreign FOREIGN KEY (alerta_id) REFERENCES public.alerta_estudiantil(id) ON DELETE CASCADE;


--
-- Name: intervencion intervencion_responsable_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.intervencion
    ADD CONSTRAINT intervencion_responsable_id_foreign FOREIGN KEY (responsable_id) REFERENCES public.usuario(id);


--
-- Name: llamada_direccion llamada_direccion_incidencia_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.llamada_direccion
    ADD CONSTRAINT llamada_direccion_incidencia_id_foreign FOREIGN KEY (incidencia_id) REFERENCES public.incidencia(id) ON DELETE SET NULL;


--
-- Name: llamada_direccion llamada_direccion_matricula_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.llamada_direccion
    ADD CONSTRAINT llamada_direccion_matricula_id_foreign FOREIGN KEY (matricula_id) REFERENCES public.matricula(id);


--
-- Name: llamada_direccion llamada_direccion_registrado_por_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.llamada_direccion
    ADD CONSTRAINT llamada_direccion_registrado_por_foreign FOREIGN KEY (registrado_por) REFERENCES public.usuario(id);


--
-- Name: matricula matricula_estudiante_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.matricula
    ADD CONSTRAINT matricula_estudiante_id_foreign FOREIGN KEY (estudiante_id) REFERENCES public.estudiante(id);


--
-- Name: matricula matricula_periodo_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.matricula
    ADD CONSTRAINT matricula_periodo_id_foreign FOREIGN KEY (periodo_id) REFERENCES public.periodo_academico(id);


--
-- Name: matricula matricula_registrado_por_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.matricula
    ADD CONSTRAINT matricula_registrado_por_foreign FOREIGN KEY (registrado_por) REFERENCES public.usuario(id);


--
-- Name: nota_evaluacion nota_evaluacion_evaluacion_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.nota_evaluacion
    ADD CONSTRAINT nota_evaluacion_evaluacion_id_foreign FOREIGN KEY (evaluacion_id) REFERENCES public.evaluacion(id) ON DELETE CASCADE;


--
-- Name: nota_evaluacion nota_evaluacion_matricula_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.nota_evaluacion
    ADD CONSTRAINT nota_evaluacion_matricula_id_foreign FOREIGN KEY (matricula_id) REFERENCES public.matricula(id);


--
-- Name: nota_evaluacion nota_evaluacion_registrado_por_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.nota_evaluacion
    ADD CONSTRAINT nota_evaluacion_registrado_por_foreign FOREIGN KEY (registrado_por) REFERENCES public.usuario(id);


--
-- Name: notificacion notificacion_usuario_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notificacion
    ADD CONSTRAINT notificacion_usuario_id_foreign FOREIGN KEY (usuario_id) REFERENCES public.usuario(id) ON DELETE CASCADE;


--
-- Name: personal_administrativo personal_administrativo_persona_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.personal_administrativo
    ADD CONSTRAINT personal_administrativo_persona_id_foreign FOREIGN KEY (persona_id) REFERENCES public.persona(id);


--
-- Name: personal_administrativo personal_administrativo_usuario_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.personal_administrativo
    ADD CONSTRAINT personal_administrativo_usuario_id_foreign FOREIGN KEY (usuario_id) REFERENCES public.usuario(id);


--
-- Name: prediccion_riesgo prediccion_riesgo_matricula_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.prediccion_riesgo
    ADD CONSTRAINT prediccion_riesgo_matricula_id_foreign FOREIGN KEY (matricula_id) REFERENCES public.matricula(id);


--
-- Name: prediccion_riesgo prediccion_riesgo_modelo_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.prediccion_riesgo
    ADD CONSTRAINT prediccion_riesgo_modelo_id_foreign FOREIGN KEY (modelo_id) REFERENCES public.modelo_ml(id);


--
-- Name: prediccion_riesgo prediccion_riesgo_subperiodo_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.prediccion_riesgo
    ADD CONSTRAINT prediccion_riesgo_subperiodo_id_foreign FOREIGN KEY (subperiodo_id) REFERENCES public.subperiodo(id);


--
-- Name: recomendacion recomendacion_prediccion_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recomendacion
    ADD CONSTRAINT recomendacion_prediccion_id_foreign FOREIGN KEY (prediccion_id) REFERENCES public.prediccion_riesgo(id) ON DELETE CASCADE;


--
-- Name: recuperacion_password recuperacion_password_usuario_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recuperacion_password
    ADD CONSTRAINT recuperacion_password_usuario_id_foreign FOREIGN KEY (usuario_id) REFERENCES public.usuario(id) ON DELETE CASCADE;


--
-- Name: sesion_clase sesion_clase_curso_aula_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sesion_clase
    ADD CONSTRAINT sesion_clase_curso_aula_id_foreign FOREIGN KEY (curso_aula_id) REFERENCES public.curso_aula(id);


--
-- Name: sesion_clase sesion_clase_registrado_por_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sesion_clase
    ADD CONSTRAINT sesion_clase_registrado_por_foreign FOREIGN KEY (registrado_por) REFERENCES public.usuario(id);


--
-- Name: sesion_clase sesion_clase_subperiodo_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sesion_clase
    ADD CONSTRAINT sesion_clase_subperiodo_id_foreign FOREIGN KEY (subperiodo_id) REFERENCES public.subperiodo(id);


--
-- Name: subperiodo subperiodo_cerrado_por_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.subperiodo
    ADD CONSTRAINT subperiodo_cerrado_por_foreign FOREIGN KEY (cerrado_por) REFERENCES public.usuario(id);


--
-- Name: subperiodo subperiodo_periodo_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.subperiodo
    ADD CONSTRAINT subperiodo_periodo_id_foreign FOREIGN KEY (periodo_id) REFERENCES public.periodo_academico(id) ON DELETE CASCADE;


--
-- Name: uso_prediccion uso_prediccion_matricula_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.uso_prediccion
    ADD CONSTRAINT uso_prediccion_matricula_id_foreign FOREIGN KEY (matricula_id) REFERENCES public.matricula(id);


--
-- Name: usuario usuario_actualizado_por_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usuario
    ADD CONSTRAINT usuario_actualizado_por_foreign FOREIGN KEY (actualizado_por) REFERENCES public.usuario(id);


--
-- Name: usuario usuario_creado_por_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usuario
    ADD CONSTRAINT usuario_creado_por_foreign FOREIGN KEY (creado_por) REFERENCES public.usuario(id);


--
-- Name: usuario usuario_rol_id_foreign; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usuario
    ADD CONSTRAINT usuario_rol_id_foreign FOREIGN KEY (rol_id) REFERENCES public.rol(id);


--
-- PostgreSQL database dump complete
--

\unrestrict lhzDZ69Jqwgy5gk6sYReN7uNmn7pUpCSATGnZtRDhvLk6vJnk7Y59NJgTONbycb

