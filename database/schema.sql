CREATE TABLE IF NOT EXISTS "__EFMigrationsHistory" (
    "MigrationId" character varying(150) NOT NULL,
    "ProductVersion" character varying(32) NOT NULL,
    CONSTRAINT "PK___EFMigrationsHistory" PRIMARY KEY ("MigrationId")
);

START TRANSACTION;
CREATE TABLE "Ranchos" (
    "Id" uuid NOT NULL,
    "Nombre" character varying(150) NOT NULL,
    "Plan" character varying(20) NOT NULL,
    "FechaRegistro" timestamp with time zone NOT NULL,
    "FechaFinPruebaGratuita" timestamp with time zone NOT NULL,
    CONSTRAINT "PK_Ranchos" PRIMARY KEY ("Id")
);

CREATE TABLE "Usuarios" (
    "Id" uuid NOT NULL,
    "RanchoId" uuid NOT NULL,
    "Nombre" character varying(150) NOT NULL,
    "Email" character varying(200) NOT NULL,
    "PasswordHash" text NOT NULL,
    "Rol" character varying(20) NOT NULL,
    "FechaRegistro" timestamp with time zone NOT NULL,
    "Activo" boolean NOT NULL,
    CONSTRAINT "PK_Usuarios" PRIMARY KEY ("Id"),
    CONSTRAINT "FK_Usuarios_Ranchos_RanchoId" FOREIGN KEY ("RanchoId") REFERENCES "Ranchos" ("Id") ON DELETE CASCADE
);

CREATE UNIQUE INDEX "IX_Usuarios_Email" ON "Usuarios" ("Email");

CREATE INDEX "IX_Usuarios_RanchoId" ON "Usuarios" ("RanchoId");

INSERT INTO "__EFMigrationsHistory" ("MigrationId", "ProductVersion")
VALUES ('20260927011910_InitialCreate', '10.0.12');

COMMIT;

START TRANSACTION;
CREATE TABLE "Animales" (
    "Id" uuid NOT NULL,
    "RanchoId" uuid NOT NULL,
    "Arete" character varying(50) NOT NULL,
    "Sexo" character varying(10) NOT NULL,
    "Raza" character varying(100) NOT NULL,
    "Peso" numeric(7,2),
    "Estado" character varying(20) NOT NULL,
    "FechaRegistro" timestamp with time zone NOT NULL,
    CONSTRAINT "PK_Animales" PRIMARY KEY ("Id"),
    CONSTRAINT "FK_Animales_Ranchos_RanchoId" FOREIGN KEY ("RanchoId") REFERENCES "Ranchos" ("Id") ON DELETE CASCADE
);

CREATE UNIQUE INDEX "IX_Animales_RanchoId_Arete" ON "Animales" ("RanchoId", "Arete");

INSERT INTO "__EFMigrationsHistory" ("MigrationId", "ProductVersion")
VALUES ('20260927152829_AgregarAnimal', '10.0.12');

COMMIT;

START TRANSACTION;
ALTER TABLE "Animales" ADD "Color" character varying(40);

ALTER TABLE "Animales" ADD "FechaNacimiento" date;

ALTER TABLE "Animales" ADD "Nombre" character varying(100);

ALTER TABLE "Animales" ADD "Observaciones" character varying(500);

ALTER TABLE "Animales" ADD "PesoNacimiento" numeric(7,2);

INSERT INTO "__EFMigrationsHistory" ("MigrationId", "ProductVersion")
VALUES ('20261002034859_AmpliarFichaAnimal', '10.0.12');

COMMIT;

START TRANSACTION;
ALTER TABLE "Animales" ADD "Castrado" boolean NOT NULL DEFAULT FALSE;

INSERT INTO "__EFMigrationsHistory" ("MigrationId", "ProductVersion")
VALUES ('20261002070155_AgregarCastradoAnimal', '10.0.12');

COMMIT;

START TRANSACTION;
ALTER TABLE "Animales" ADD "CausaMuerte" character varying(30);

ALTER TABLE "Animales" ADD "DetalleCausaMuerte" character varying(100);

ALTER TABLE "Animales" ADD "FechaBaja" date;

ALTER TABLE "Animales" ADD "ObservacionBaja" character varying(500);

INSERT INTO "__EFMigrationsHistory" ("MigrationId", "ProductVersion")
VALUES ('20261004214612_RegistrarBajaAnimal', '10.0.12');

COMMIT;

START TRANSACTION;
CREATE TABLE "Pesajes" (
    "Id" uuid NOT NULL,
    "AnimalId" uuid NOT NULL,
    "Fecha" date NOT NULL,
    "Peso" numeric(7,2) NOT NULL,
    "Observacion" character varying(500),
    "FechaRegistro" timestamp with time zone NOT NULL,
    CONSTRAINT "PK_Pesajes" PRIMARY KEY ("Id"),
    CONSTRAINT "FK_Pesajes_Animales_AnimalId" FOREIGN KEY ("AnimalId") REFERENCES "Animales" ("Id") ON DELETE CASCADE
);

CREATE INDEX "IX_Pesajes_AnimalId_Fecha" ON "Pesajes" ("AnimalId", "Fecha");

INSERT INTO "__EFMigrationsHistory" ("MigrationId", "ProductVersion")
VALUES ('20261004221729_AgregarPesajes', '10.0.12');

COMMIT;

START TRANSACTION;
ALTER TABLE "Usuarios" ADD "VersionSesion" integer NOT NULL DEFAULT 0;

INSERT INTO "__EFMigrationsHistory" ("MigrationId", "ProductVersion")
VALUES ('20261005022008_AgregarVersionSesion', '10.0.12');

COMMIT;

START TRANSACTION;
CREATE TABLE "Vacunas" (
    "Id" uuid NOT NULL,
    "Nombre" character varying(100) NOT NULL,
    CONSTRAINT "PK_Vacunas" PRIMARY KEY ("Id")
);

CREATE TABLE "Vacunaciones" (
    "Id" uuid NOT NULL,
    "AnimalId" uuid NOT NULL,
    "VacunaId" uuid NOT NULL,
    "VeterinarioId" uuid NOT NULL,
    "Dosis" character varying(50) NOT NULL,
    "FechaAplicacion" date NOT NULL,
    "FechaProximaDosis" date,
    "Observacion" character varying(500),
    "FechaRegistro" timestamp with time zone NOT NULL,
    CONSTRAINT "PK_Vacunaciones" PRIMARY KEY ("Id"),
    CONSTRAINT "FK_Vacunaciones_Animales_AnimalId" FOREIGN KEY ("AnimalId") REFERENCES "Animales" ("Id") ON DELETE CASCADE,
    CONSTRAINT "FK_Vacunaciones_Usuarios_VeterinarioId" FOREIGN KEY ("VeterinarioId") REFERENCES "Usuarios" ("Id") ON DELETE RESTRICT,
    CONSTRAINT "FK_Vacunaciones_Vacunas_VacunaId" FOREIGN KEY ("VacunaId") REFERENCES "Vacunas" ("Id") ON DELETE RESTRICT
);

INSERT INTO "Vacunas" ("Id", "Nombre")
VALUES ('8f1a2b01-0000-4000-8000-000000000001', 'Fiebre aftosa');
INSERT INTO "Vacunas" ("Id", "Nombre")
VALUES ('8f1a2b01-0000-4000-8000-000000000002', 'Rabia bovina');
INSERT INTO "Vacunas" ("Id", "Nombre")
VALUES ('8f1a2b01-0000-4000-8000-000000000003', 'Brucelosis');
INSERT INTO "Vacunas" ("Id", "Nombre")
VALUES ('8f1a2b01-0000-4000-8000-000000000004', 'Carbunclo sintomático (mancha)');
INSERT INTO "Vacunas" ("Id", "Nombre")
VALUES ('8f1a2b01-0000-4000-8000-000000000005', 'Clostridiosis polivalente');
INSERT INTO "Vacunas" ("Id", "Nombre")
VALUES ('8f1a2b01-0000-4000-8000-000000000006', 'Leptospirosis');
INSERT INTO "Vacunas" ("Id", "Nombre")
VALUES ('8f1a2b01-0000-4000-8000-000000000007', 'IBR-DVB (reproductiva)');
INSERT INTO "Vacunas" ("Id", "Nombre")
VALUES ('8f1a2b01-0000-4000-8000-000000000008', 'Pasteurelosis');
INSERT INTO "Vacunas" ("Id", "Nombre")
VALUES ('8f1a2b01-0000-4000-8000-000000000009', 'Carbunclo bacteridiano (ántrax)');

CREATE INDEX "IX_Vacunaciones_AnimalId_FechaAplicacion" ON "Vacunaciones" ("AnimalId", "FechaAplicacion");

CREATE INDEX "IX_Vacunaciones_FechaProximaDosis" ON "Vacunaciones" ("FechaProximaDosis");

CREATE INDEX "IX_Vacunaciones_VacunaId" ON "Vacunaciones" ("VacunaId");

CREATE INDEX "IX_Vacunaciones_VeterinarioId" ON "Vacunaciones" ("VeterinarioId");

CREATE UNIQUE INDEX "IX_Vacunas_Nombre" ON "Vacunas" ("Nombre");

INSERT INTO "__EFMigrationsHistory" ("MigrationId", "ProductVersion")
VALUES ('20261005025338_AgregarVacunaciones', '10.0.12');

COMMIT;

START TRANSACTION;
ALTER TABLE "Animales" ADD "CorralId" uuid;

CREATE TABLE "Corrales" (
    "Id" uuid NOT NULL,
    "RanchoId" uuid NOT NULL,
    "Nombre" character varying(60) NOT NULL,
    "Capacidad" integer NOT NULL,
    "Activo" boolean NOT NULL,
    "FechaCreacion" timestamp with time zone NOT NULL,
    CONSTRAINT "PK_Corrales" PRIMARY KEY ("Id"),
    CONSTRAINT "FK_Corrales_Ranchos_RanchoId" FOREIGN KEY ("RanchoId") REFERENCES "Ranchos" ("Id") ON DELETE CASCADE
);

CREATE INDEX "IX_Animales_CorralId" ON "Animales" ("CorralId");

CREATE UNIQUE INDEX "IX_Corrales_RanchoId_Nombre" ON "Corrales" ("RanchoId", "Nombre");

ALTER TABLE "Animales" ADD CONSTRAINT "FK_Animales_Corrales_CorralId" FOREIGN KEY ("CorralId") REFERENCES "Corrales" ("Id") ON DELETE SET NULL;

INSERT INTO "__EFMigrationsHistory" ("MigrationId", "ProductVersion")
VALUES ('20261005035230_AgregarCorrales', '10.0.12');

COMMIT;

START TRANSACTION;
ALTER TABLE "Usuarios" ADD "Estado" character varying(15) NOT NULL DEFAULT 'Activo';

UPDATE "Usuarios" SET "Estado" = 'Inactivo' WHERE "Activo" = FALSE;

ALTER TABLE "Usuarios" DROP COLUMN "Activo";

UPDATE "Usuarios" SET "Email" = lower(trim("Email"));

CREATE UNIQUE INDEX "IX_Usuarios_Email_SinMayusculas" ON "Usuarios" (lower("Email"));

ALTER TABLE "Usuarios" ADD "UltimoAcceso" timestamp with time zone;

CREATE TABLE "Invitaciones" (
    "Id" uuid NOT NULL,
    "UsuarioId" uuid NOT NULL,
    "CodigoHash" character varying(64) NOT NULL,
    "FechaCreacion" timestamp with time zone NOT NULL,
    "FechaVencimiento" timestamp with time zone NOT NULL,
    "FechaUso" timestamp with time zone,
    CONSTRAINT "PK_Invitaciones" PRIMARY KEY ("Id"),
    CONSTRAINT "FK_Invitaciones_Usuarios_UsuarioId" FOREIGN KEY ("UsuarioId") REFERENCES "Usuarios" ("Id") ON DELETE CASCADE
);

CREATE UNIQUE INDEX "IX_Invitaciones_CodigoHash" ON "Invitaciones" ("CodigoHash");

CREATE INDEX "IX_Invitaciones_UsuarioId" ON "Invitaciones" ("UsuarioId");

INSERT INTO "__EFMigrationsHistory" ("MigrationId", "ProductVersion")
VALUES ('20261005161817_AgregarColaboradores', '10.0.12');

COMMIT;

START TRANSACTION;
ALTER TABLE "Animales" ADD "IdCliente" uuid;

CREATE UNIQUE INDEX "IX_Animales_RanchoId_IdCliente" ON "Animales" ("RanchoId", "IdCliente") WHERE "IdCliente" IS NOT NULL;

INSERT INTO "__EFMigrationsHistory" ("MigrationId", "ProductVersion")
VALUES ('20261006205724_AgregarIdClienteAnimal', '10.0.12');

COMMIT;

START TRANSACTION;
CREATE TABLE "Preneces" (
    "Id" uuid NOT NULL,
    "AnimalId" uuid NOT NULL,
    "FechaServicio" date NOT NULL,
    "FechaProbableParto" date NOT NULL,
    "FechaParto" date,
    "Observacion" character varying(500),
    "FechaRegistro" timestamp with time zone NOT NULL,
    CONSTRAINT "PK_Preneces" PRIMARY KEY ("Id"),
    CONSTRAINT "FK_Preneces_Animales_AnimalId" FOREIGN KEY ("AnimalId") REFERENCES "Animales" ("Id") ON DELETE CASCADE
);

CREATE INDEX "IX_Preneces_AnimalId_FechaServicio" ON "Preneces" ("AnimalId", "FechaServicio");

CREATE INDEX "IX_Preneces_FechaProbableParto" ON "Preneces" ("FechaProbableParto");

INSERT INTO "__EFMigrationsHistory" ("MigrationId", "ProductVersion")
VALUES ('20261015040845_AgregarPreneces', '10.0.12');

COMMIT;

START TRANSACTION;
CREATE TABLE "Tratamientos" (
    "Id" uuid NOT NULL,
    "AnimalId" uuid NOT NULL,
    "VeterinarioId" uuid NOT NULL,
    "Motivo" character varying(200) NOT NULL,
    "Medicamento" character varying(150) NOT NULL,
    "Dosis" character varying(100) NOT NULL,
    "FechaInicio" date NOT NULL,
    "DuracionDias" integer NOT NULL,
    "Observacion" character varying(500),
    "FechaRegistro" timestamp with time zone NOT NULL,
    CONSTRAINT "PK_Tratamientos" PRIMARY KEY ("Id"),
    CONSTRAINT "FK_Tratamientos_Animales_AnimalId" FOREIGN KEY ("AnimalId") REFERENCES "Animales" ("Id") ON DELETE CASCADE,
    CONSTRAINT "FK_Tratamientos_Usuarios_VeterinarioId" FOREIGN KEY ("VeterinarioId") REFERENCES "Usuarios" ("Id") ON DELETE RESTRICT
);

CREATE INDEX "IX_Tratamientos_AnimalId_FechaInicio" ON "Tratamientos" ("AnimalId", "FechaInicio");

CREATE INDEX "IX_Tratamientos_VeterinarioId" ON "Tratamientos" ("VeterinarioId");

INSERT INTO "__EFMigrationsHistory" ("MigrationId", "ProductVersion")
VALUES ('20261015042523_AgregarTratamientos', '10.0.12');

COMMIT;

START TRANSACTION;
CREATE TABLE "Notificaciones" (
    "Id" uuid NOT NULL,
    "RanchoId" uuid NOT NULL,
    "UsuarioId" uuid NOT NULL,
    "Tipo" character varying(30) NOT NULL,
    "Mensaje" character varying(300) NOT NULL,
    "ReferenciaTipo" character varying(30) NOT NULL,
    "ReferenciaId" uuid NOT NULL,
    "Clave" character varying(150) NOT NULL,
    "Leida" boolean NOT NULL,
    "Fecha" timestamp with time zone NOT NULL,
    CONSTRAINT "PK_Notificaciones" PRIMARY KEY ("Id"),
    CONSTRAINT "FK_Notificaciones_Usuarios_UsuarioId" FOREIGN KEY ("UsuarioId") REFERENCES "Usuarios" ("Id") ON DELETE CASCADE
);

CREATE UNIQUE INDEX "IX_Notificaciones_UsuarioId_Clave" ON "Notificaciones" ("UsuarioId", "Clave");

CREATE INDEX "IX_Notificaciones_UsuarioId_Leida" ON "Notificaciones" ("UsuarioId", "Leida");

INSERT INTO "__EFMigrationsHistory" ("MigrationId", "ProductVersion")
VALUES ('20261015043345_AgregarNotificaciones', '10.0.12');

COMMIT;

START TRANSACTION;
ALTER TABLE "Preneces" ADD "RegistradoPorId" uuid;

ALTER TABLE "Pesajes" ADD "RegistradoPorId" uuid;

CREATE TABLE "MovimientosCorral" (
    "Id" uuid NOT NULL,
    "AnimalId" uuid NOT NULL,
    "CorralOrigenId" uuid,
    "CorralOrigen" character varying(60),
    "CorralDestinoId" uuid,
    "CorralDestino" character varying(60),
    "Fecha" timestamp with time zone NOT NULL,
    "UsuarioId" uuid NOT NULL,
    CONSTRAINT "PK_MovimientosCorral" PRIMARY KEY ("Id"),
    CONSTRAINT "FK_MovimientosCorral_Animales_AnimalId" FOREIGN KEY ("AnimalId") REFERENCES "Animales" ("Id") ON DELETE CASCADE,
    CONSTRAINT "FK_MovimientosCorral_Usuarios_UsuarioId" FOREIGN KEY ("UsuarioId") REFERENCES "Usuarios" ("Id") ON DELETE RESTRICT
);

CREATE INDEX "IX_Preneces_RegistradoPorId" ON "Preneces" ("RegistradoPorId");

CREATE INDEX "IX_Pesajes_RegistradoPorId" ON "Pesajes" ("RegistradoPorId");

CREATE INDEX "IX_MovimientosCorral_AnimalId_Fecha" ON "MovimientosCorral" ("AnimalId", "Fecha");

CREATE INDEX "IX_MovimientosCorral_UsuarioId" ON "MovimientosCorral" ("UsuarioId");

ALTER TABLE "Pesajes" ADD CONSTRAINT "FK_Pesajes_Usuarios_RegistradoPorId" FOREIGN KEY ("RegistradoPorId") REFERENCES "Usuarios" ("Id") ON DELETE RESTRICT;

ALTER TABLE "Preneces" ADD CONSTRAINT "FK_Preneces_Usuarios_RegistradoPorId" FOREIGN KEY ("RegistradoPorId") REFERENCES "Usuarios" ("Id") ON DELETE RESTRICT;

INSERT INTO "__EFMigrationsHistory" ("MigrationId", "ProductVersion")
VALUES ('20261111220140_AgregarHistorialAnimal', '10.0.12');

COMMIT;

START TRANSACTION;
ALTER TABLE "Preneces" ADD "PartoRegistradoPorId" uuid;

CREATE TABLE "EventosEstadoAnimal" (
    "Id" uuid NOT NULL,
    "AnimalId" uuid NOT NULL,
    "EstadoAnterior" character varying(20) NOT NULL,
    "EstadoNuevo" character varying(20) NOT NULL,
    "FechaEvento" date NOT NULL,
    "FechaRegistro" timestamp with time zone NOT NULL,
    "UsuarioId" uuid,
    "Observacion" character varying(500),
    CONSTRAINT "PK_EventosEstadoAnimal" PRIMARY KEY ("Id"),
    CONSTRAINT "FK_EventosEstadoAnimal_Animales_AnimalId" FOREIGN KEY ("AnimalId") REFERENCES "Animales" ("Id") ON DELETE CASCADE,
    CONSTRAINT "FK_EventosEstadoAnimal_Usuarios_UsuarioId" FOREIGN KEY ("UsuarioId") REFERENCES "Usuarios" ("Id") ON DELETE RESTRICT
);

CREATE INDEX "IX_EventosEstadoAnimal_AnimalId_FechaEvento_FechaRegistro" ON "EventosEstadoAnimal" ("AnimalId", "FechaEvento", "FechaRegistro");

CREATE INDEX "IX_EventosEstadoAnimal_UsuarioId" ON "EventosEstadoAnimal" ("UsuarioId");

CREATE INDEX "IX_Preneces_PartoRegistradoPorId" ON "Preneces" ("PartoRegistradoPorId");

ALTER TABLE "Preneces" ADD CONSTRAINT "FK_Preneces_Usuarios_PartoRegistradoPorId" FOREIGN KEY ("PartoRegistradoPorId") REFERENCES "Usuarios" ("Id") ON DELETE RESTRICT;

INSERT INTO "__EFMigrationsHistory" ("MigrationId", "ProductVersion")
VALUES ('20261118190000_RegistrarEstadoAnimal', '10.0.12');

COMMIT;

START TRANSACTION;
ALTER TABLE "Tratamientos" RENAME COLUMN "Motivo" TO "Diagnostico";

ALTER TABLE "Tratamientos" ALTER COLUMN "Diagnostico" TYPE character varying(100);

ALTER TABLE "Tratamientos" ALTER COLUMN "Observacion" TYPE character varying(300);

ALTER TABLE "Tratamientos" ADD "FechaFinalizacion" date;

ALTER TABLE "Tratamientos" ADD "FinalizadoPorId" uuid;

ALTER TABLE "Tratamientos" ADD "Resultado" character varying(20);

ALTER TABLE "Preneces" ADD "Diagnostico" character varying(20);

ALTER TABLE "Preneces" ADD "FechaAborto" date;

ALTER TABLE "Preneces" ADD "FechaDiagnostico" date;

CREATE TABLE "SeguimientosTratamiento" (
    "Id" uuid NOT NULL,
    "TratamientoId" uuid NOT NULL,
    "Fecha" date NOT NULL,
    "Evolucion" character varying(20) NOT NULL,
    "Nota" character varying(300),
    "RegistradoPorId" uuid NOT NULL,
    "FechaRegistro" timestamp with time zone NOT NULL,
    CONSTRAINT "PK_SeguimientosTratamiento" PRIMARY KEY ("Id"),
    CONSTRAINT "FK_SeguimientosTratamiento_Tratamientos_TratamientoId" FOREIGN KEY ("TratamientoId") REFERENCES "Tratamientos" ("Id") ON DELETE CASCADE,
    CONSTRAINT "FK_SeguimientosTratamiento_Usuarios_RegistradoPorId" FOREIGN KEY ("RegistradoPorId") REFERENCES "Usuarios" ("Id") ON DELETE RESTRICT
);

CREATE INDEX "IX_Tratamientos_FinalizadoPorId" ON "Tratamientos" ("FinalizadoPorId");

CREATE INDEX "IX_SeguimientosTratamiento_RegistradoPorId" ON "SeguimientosTratamiento" ("RegistradoPorId");

CREATE UNIQUE INDEX "IX_SeguimientosTratamiento_TratamientoId_Fecha" ON "SeguimientosTratamiento" ("TratamientoId", "Fecha");

ALTER TABLE "Tratamientos" ADD CONSTRAINT "FK_Tratamientos_Usuarios_FinalizadoPorId" FOREIGN KEY ("FinalizadoPorId") REFERENCES "Usuarios" ("Id") ON DELETE RESTRICT;

INSERT INTO "__EFMigrationsHistory" ("MigrationId", "ProductVersion")
VALUES ('20261119181019_SeguimientoTratamientoYEventosPrenez', '10.0.12');

COMMIT;

