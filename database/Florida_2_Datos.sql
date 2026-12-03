USE FloridaBienesRaices;
GO

/* INSERCCIÓN DE DATOS DE PRUEBA */

-- Roles
INSERT Rol (nombre_rol, descripcion) VALUES
 ('Administrador', 'Gestiona la configuracion del sistema, los usuarios y los agentes'),
 ('Agente',        'Gestiona propiedades, clientes, ventas y pagos'),
 ('Cliente',       'Consulta sus propias ventas y pagos'),
 ('Auditor',       'Consulta reportes e informacion en modo solo lectura');

-- Permisos (rol, modulo, crear, consultar, actualizar, eliminar)
INSERT Permiso VALUES
 (1,'Usuario',1,1,1,1),   (1,'Cliente',1,1,1,1), (1,'Propiedad',1,1,1,1), (1,'Venta',1,1,1,1),
 (1,'Pago',1,1,1,1),      (1,'Comision',1,1,1,1), (1,'Reporte',1,1,1,1),
 (2,'Usuario',0,0,0,0),   (2,'Cliente',1,1,1,0), (2,'Propiedad',1,1,1,0), (2,'Venta',1,1,1,0),
 (2,'Pago',1,1,1,0),      (2,'Comision',0,1,0,0), (2,'Reporte',0,0,0,0),
 (3,'Usuario',0,0,0,0),   (3,'Cliente',0,0,0,0), (3,'Propiedad',0,0,0,0), (3,'Venta',0,1,0,0),
 (3,'Pago',0,1,0,0),      (3,'Comision',0,0,0,0), (3,'Reporte',0,0,0,0),
 (4,'Usuario',0,0,0,0),   (4,'Cliente',0,0,0,0), (4,'Propiedad',0,1,0,0), (4,'Venta',0,1,0,0),
 (4,'Pago',0,1,0,0),      (4,'Comision',0,1,0,0), (4,'Reporte',0,1,0,0);

-- Usuarios (la contrasena se guarda como hash)
INSERT Usuario (nombre_completo, nombre_usuario, correo, contrasena, id_rol) VALUES
 ('Administrador del Sistema', 'admin',    'admin@florida.cr',    HASHBYTES('SHA2_256', 'Admin#2026'),   1),
 ('Mariana Solis Vargas',      'msolis',   'msolis@florida.cr',   HASHBYTES('SHA2_256', 'Agente#2026'),  2),
 ('Esteban Rojas Chaves',      'erojas',   'erojas@florida.cr',   HASHBYTES('SHA2_256', 'Agente#2026'),  2),
 ('Andrea Campos Rojas',       'acampos',  'acampos@correo.cr',   HASHBYTES('SHA2_256', 'Cliente#2026'), 3),
 ('Luis Fernando Salas Arias', 'lsalas',   'lfsalas@correo.cr',   HASHBYTES('SHA2_256', 'Cliente#2026'), 3),
 ('Silvia Barrantes Mena',     'auditor1', 'auditor1@florida.cr', HASHBYTES('SHA2_256', 'Auditor#2026'), 4);

-- Agentes
INSERT Agente (nombre_agente, primer_apellido, cedula, porcentaje_comision, id_usuario) VALUES
 ('Mariana', 'Solis',   '1-1180-0452', 3.00, 2),
 ('Esteban', 'Rojas',   '2-0645-0731', 3.50, 3),
 ('Karla',   'Jimenez', '1-1327-0885', 3.00, NULL);
GO

-- Clientes (los registra el administrador, usuario 1, con el procedimiento que cifra los datos)
EXEC sp_RegistrarCliente 1, 'Andrea',   'Campos',   'Rojas',   '1-1456-0378', '8812-3045', 'acampos@correo.cr';
EXEC sp_RegistrarCliente 1, 'Luis Fernando', 'Salas', 'Arias', '1-1502-0914', '8934-1120', 'lfsalas@correo.cr';
EXEC sp_RegistrarCliente 1, 'Gabriela', 'Porras',   'Vega',    '2-0587-0123', '8456-9031', 'gporras@correo.cr';
EXEC sp_RegistrarCliente 1, 'Ricardo',  'Alfaro',   'Montero', '1-1290-0655', '8277-6540', 'ralfaro@correo.cr';
EXEC sp_RegistrarCliente 1, 'Natalia',  'Zamora',   'Cruz',    '4-0213-0870', '8601-2284', 'nzamora@correo.cr';
EXEC sp_RegistrarCliente 1, 'Oscar',    'Villalobos', 'Ruiz',  '1-1611-0342', '8145-3376', 'ovillalobos@correo.cr';

-- los clientes 1 y 2 tienen usuario para iniciar sesion
UPDATE Cliente SET id_usuario = 4 WHERE id_cliente = 1;
UPDATE Cliente SET id_usuario = 5 WHERE id_cliente = 2;
GO

-- Propiedades
INSERT Propiedad (direccion_propiedad, zona, tipo_propiedad, precio_propiedad) VALUES
 ('Residencial Los Cafetales, casa 14',   'Alajuela',   'Casa',        92000000),
 ('Torre Cielo, apartamento 802',         'Escazu',     'Apartamento', 118000000),
 ('Urbanizacion Monte Verde, lote 9',     'Atenas',     'Lote',        38500000),
 ('Plaza Real, local 5',                  'Heredia',    'Local',       145000000),
 ('Calle El Roble, San Ramon centro',     'San Ramon',  'Casa',        78000000),
 ('Finca de 2 hectareas, Sarchi Norte',   'Sarchi',     'Finca',       165000000),
 ('Barrio San Jose, casa esquinera',      'Grecia',     'Casa',        84500000),
 ('Torres del Parque, apartamento 3B',    'San Pedro',  'Apartamento', 98000000);

-- se registran como si llevaran varias semanas en el mercado
UPDATE Propiedad SET fecha_registro = DATEADD(DAY, -(id_propiedad * 15 + 60), GETDATE());

-- Asignacion de propiedades a agentes
INSERT Asignado (id_propiedad, id_agente) VALUES
 (1,1),(2,1),(3,1),
 (4,2),(5,2),(6,2),
 (7,3),(8,3);
GO

-- Ventas y alquileres
EXEC sp_RegistrarVenta @id_usuario = 2, @id_propiedad = 1, @id_cliente = 1, @tipo_venta = 'Venta',    @monto = 90000000,  @cuotas = 6;
EXEC sp_RegistrarVenta @id_usuario = 2, @id_propiedad = 2, @id_cliente = 2, @tipo_venta = 'Alquiler', @monto = 7800000,   @cuotas = 12;
EXEC sp_RegistrarVenta @id_usuario = 3, @id_propiedad = 4, @id_cliente = 3, @tipo_venta = 'Venta',    @monto = 145000000, @cuotas = 1;
-- el administrador registra una venta a nombre de la agente Karla (3)
EXEC sp_RegistrarVenta @id_usuario = 1, @id_propiedad = 7, @id_cliente = 4, @tipo_venta = 'Venta',    @monto = 84500000,  @cuotas = 3, @id_agente = 3;
GO

-- Pagos: la venta 1 se "retrocede" 75 dias para que tenga cuotas vencidas
UPDATE Pago SET fecha_vencimiento = DATEADD(DAY, -75, fecha_vencimiento) WHERE id_venta = 1;
EXEC sp_RegistrarPago 1, 1;     -- cuota 1 de la venta 1, pagada tarde (queda con atraso)
EXEC sp_RegistrarPago 1, 19;    -- venta 3 de contado, pagada
EXEC sp_CalcularAtrasos 1;      -- la cuota 2 de la venta 1 queda como Atrasado

-- Algunos cambios de precio para tener historial
EXEC sp_CambiarPrecio 1, 3, 36900000;
EXEC sp_CambiarPrecio 1, 8, 95000000;
GO
