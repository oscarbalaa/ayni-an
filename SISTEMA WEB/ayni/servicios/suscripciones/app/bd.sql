CREATE SCHEMA IF NOT EXISTS plataforma;
SET search_path TO plataforma;

CREATE TABLE IF NOT EXISTS plan (
  codigo VARCHAR(20) PRIMARY KEY,
  nombre VARCHAR(40) NOT NULL,
  publico VARCHAR(60) NOT NULL,
  precio NUMERIC(8,2) NOT NULL CHECK (precio >= 0),
  estudiantes INTEGER NOT NULL,
  aulas INTEGER,
  gb NUMERIC(6,2) NOT NULL,
  predicciones INTEGER NOT NULL,
  acompanamiento VARCHAR(120) NOT NULL,
  orden SMALLINT NOT NULL
);
COMMENT ON TABLE plan IS 'Planes Cloud; precio mensual por colegio con IGV';

INSERT INTO plan VALUES
  ('gratis', 'Exploración gratis', 'Para conocer AYNI', 0, 40, 1, 0.5, 40, 'Ayuda en línea', 0),
  ('esencial', 'Esencial', 'Para colegios pequeños', 199, 120, NULL, 5, 600, 'Autocarga guiada y soporte por correo', 1),
  ('academico', 'Académico', 'Para colegios en crecimiento', 449, 600, NULL, 20, 3000, 'Importación inicial y capacitación grupal', 2),
  ('institucional', 'Institucional', 'Para colegios de mayor matrícula', 899, 1200, NULL, 60, 6000, 'Incorporación programada y soporte prioritario', 3)
ON CONFLICT (codigo) DO NOTHING;

CREATE TABLE IF NOT EXISTS colegio (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  codigo VARCHAR(40) NOT NULL UNIQUE,
  nombre VARCHAR(150) NOT NULL,
  correo VARCHAR(120) NOT NULL,
  plan VARCHAR(20) NOT NULL REFERENCES plan,
  vence_en TIMESTAMPTZ,
  eliminado_en TIMESTAMPTZ,
  aviso_7 BOOLEAN NOT NULL DEFAULT false,
  aviso_1 BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
COMMENT ON COLUMN colegio.codigo IS 'Código con el que ingresa el colegio; su esquema es c_<codigo>';
COMMENT ON COLUMN colegio.vence_en IS 'Fin del plan pagado; NULL en la exploración gratis';

CREATE TABLE IF NOT EXISTS compra (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  clave UUID NOT NULL UNIQUE DEFAULT gen_random_uuid(),
  pedido VARCHAR(30) NOT NULL UNIQUE,
  plan VARCHAR(20) NOT NULL REFERENCES plan,
  colegio_id BIGINT REFERENCES colegio,
  institucion VARCHAR(150) NOT NULL,
  administrador VARCHAR(120) NOT NULL,
  correo VARCHAR(120) NOT NULL,
  comprobante VARCHAR(10) NOT NULL CHECK (comprobante IN ('BOLETA', 'FACTURA')),
  ruc CHAR(11),
  importe NUMERIC(8,2) NOT NULL,
  estado VARCHAR(10) NOT NULL DEFAULT 'CREADA' CHECK (estado IN ('CREADA', 'PENDIENTE', 'RECHAZADA', 'PAGADA')),
  pagada_en TIMESTAMPTZ,
  vigencia_desde TIMESTAMPTZ,
  vigencia_hasta TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (comprobante = 'BOLETA' OR ruc IS NOT NULL)
);
COMMENT ON TABLE compra IS 'Pedidos. El pago es SIMULADO: no se piden ni guardan datos de tarjeta';

CREATE TABLE IF NOT EXISTS invitacion (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  token_hash CHAR(64) NOT NULL UNIQUE,
  institucion VARCHAR(150) NOT NULL,
  administrador VARCHAR(120) NOT NULL,
  correo VARCHAR(120) NOT NULL,
  plan VARCHAR(20) NOT NULL REFERENCES plan,
  compra_id BIGINT REFERENCES compra,
  vence_en TIMESTAMPTZ NOT NULL,
  usada_en TIMESTAMPTZ,
  colegio_id BIGINT REFERENCES colegio,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
ALTER TABLE invitacion ADD COLUMN IF NOT EXISTS por_aprobar BOOLEAN NOT NULL DEFAULT false;
COMMENT ON COLUMN invitacion.por_aprobar IS 'Enlace para quien acepta al colegio; no sirve para activar';
COMMENT ON TABLE invitacion IS 'Enlaces de un solo uso para crear la contraseña; solo se guarda el hash';

CREATE TABLE IF NOT EXISTS solicitud (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  tipo VARCHAR(10) NOT NULL CHECK (tipo IN ('PILOTO', 'DEMO', 'SOPORTE')),
  institucion VARCHAR(150) NOT NULL,
  nombre VARCHAR(120) NOT NULL,
  correo VARCHAR(120) NOT NULL,
  mensaje VARCHAR(500),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS evento (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  colegio_id BIGINT REFERENCES colegio,
  tipo VARCHAR(40) NOT NULL,
  detalle JSONB NOT NULL DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
COMMENT ON TABLE evento IS 'Historia de cada suscripción';
