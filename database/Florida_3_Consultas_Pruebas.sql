USE FloridaBienesRaices;
GO

/* INICIO DE SESION */
EXEC sp_Login 'admin',    'Admin#2026';     -- perfil Administrador y todas las opciones
EXEC sp_Login 'msolis',   'Agente#2026';    -- perfil Agente
EXEC sp_Login 'acampos',  'Cliente#2026';   -- perfil Cliente: solo Venta y Pago (consultar)
EXEC sp_Login 'auditor1', 'Auditor#2026';   -- perfil Auditor: solo lectura
EXEC sp_Login 'admin',    'incorrecta';     -- Credenciales incorrectas
GO

/* CONSULTAS */
-- todos los registros
SELECT * FROM Propiedad;
SELECT * FROM Agente;
EXEC sp_ConsultarClientes 1;                -- cedula, telefono y email se descifran
EXEC sp_ConsultarVentas 1;
EXEC sp_ConsultarUsuarios 1;

-- por identificador (ID)
SELECT * FROM Propiedad WHERE id_propiedad = 3;
EXEC sp_ConsultarClientes 1, 4;

-- por distintos criterios
SELECT * FROM Propiedad WHERE estado_propiedad = 'Disponible' AND precio_propiedad BETWEEN 30000000 AND 120000000;
SELECT * FROM Propiedad WHERE tipo_propiedad = 'Casa';
SELECT * FROM Propiedad WHERE zona LIKE 'S%';

-- usando relaciones entre tablas: cada venta con su propiedad, cliente, agente y comision
SELECT v.id_venta, p.direccion_propiedad, v.tipo_venta, v.monto_venta,
       c.nombre_cliente + ' ' + c.primer_apellido AS cliente,
       a.nombre_agente + ' ' + a.primer_apellido AS agente,
       co.monto_comision, co.estado_comision
FROM Venta v
JOIN Propiedad p ON p.id_propiedad = v.id_propiedad --USO DE JOINS
JOIN Cliente c   ON c.id_cliente = v.id_cliente
JOIN Agente a    ON a.id_agente = v.id_agente
JOIN Comision co ON co.id_venta = v.id_venta;

-- propiedades asignadas a cada agente
SELECT a.nombre_agente + ' ' + a.primer_apellido AS agente, p.direccion_propiedad, p.estado_propiedad
FROM Asignado s JOIN Agente a ON a.id_agente = s.id_agente JOIN Propiedad p ON p.id_propiedad = s.id_propiedad
ORDER BY agente;

-- plan de pagos de la venta 1
SELECT id_pago, tipo_pago, fecha_vencimiento, monto_pago, estado_pago, fecha_pago FROM Pago WHERE id_venta = 1;

-- cuotas atrasadas con su recargo
SELECT pg.id_pago, pg.id_venta, pg.fecha_vencimiento, pg.monto_pago, at.dias_atraso, at.monto_atraso
FROM Pago pg JOIN Atraso at ON at.id_pago = pg.id_pago;

-- monto pendiente de cada cliente
SELECT c.nombre_cliente + ' ' + c.primer_apellido AS cliente, COUNT(*) AS cuotas_pendientes, SUM(pg.monto_pago) AS saldo
FROM Pago pg JOIN Venta v ON v.id_venta = pg.id_venta JOIN Cliente c ON c.id_cliente = v.id_cliente
WHERE pg.estado_pago IN ('Pendiente', 'Atrasado') GROUP BY c.nombre_cliente, c.primer_apellido;

-- historial de precios y reportes gerenciales
SELECT * FROM Historial_Precio;
EXEC sp_Reportes 1;
GO

/* ACTUALIZACIONES: UPDATES PARA ENTIDADES */
-- usuarios
EXEC sp_ActualizarUsuario 1, 3, 'Esteban Rojas Chaves', 'esteban.rojas@florida.cr', 2;
EXEC sp_ConsultarUsuarios 1;

-- perfiles
UPDATE Rol SET descripcion = 'Consulta reportes, pagos y ventas (solo lectura)' WHERE nombre_rol = 'Auditor';
SELECT * FROM Rol;

-- datos principales
UPDATE Propiedad SET direccion_propiedad = 'Torre Cielo, apartamento 802, Escazu centro' WHERE id_propiedad = 2;
UPDATE Agente SET porcentaje_comision = 3.25 WHERE id_agente = 3;
EXEC sp_CambiarPrecio 1, 5, 76500000;       -- el trigger agrega el cambio al historial

-- registros relacionados
EXEC sp_RegistrarPago 1, 2;                 -- se paga la cuota 2 de la venta 1 (estaba atrasada)
SELECT id_pago, estado_pago, fecha_pago FROM Pago WHERE id_venta = 1;
SELECT * FROM Atraso;                       -- el atraso queda registrado con los dias reales
SELECT * FROM Historial_Precio;
GO
/* ELIMINACIÓN
   NOTA:
   - Eliminación LÓGICA (cambio de estado): usuarios, propiedades, 
     ventas y cuotas, para conservar el historial.
   - Eliminación FÍSICA: solo datos sin relaciones (ej. registros por error).
   ============================================================ */

-- Eliminación lógica (desactivaciones y cancelaciones)
-- Desactivar un usuario (ya no puede iniciar sesión)
EXEC sp_DesactivarUsuario 1, 5;
EXEC sp_Login 'lsalas', 'Cliente#2026';     -- Usuario inactivo
UPDATE Usuario SET estado = 'Activo' WHERE id_usuario = 5;

-- Retirar una propiedad del mercado
UPDATE Propiedad SET estado_propiedad = 'Retirada' WHERE id_propiedad = 6;

-- Cancelar una venta (el trigger deja la propiedad otra vez Disponible)
UPDATE Venta SET estado_venta = 'Cancelada' WHERE id_venta = 4;
UPDATE Pago SET estado_pago = 'Cancelado' WHERE id_venta = 4 AND estado_pago <> 'Pagado';
UPDATE Comision SET estado_comision = 'Anulada' WHERE id_venta = 4;
SELECT id_propiedad, estado_propiedad FROM Propiedad WHERE id_propiedad = 7;    -- Disponible
GO
-------------------------------------------------------------------------------
--Pruebas de restricciones de integridad (Todas deben fallar)

-- Intento de eliminar Cliente con ventas asociadas
BEGIN TRY  --Validacion 
    DELETE FROM Cliente WHERE id_cliente = 1;   
    PRINT 'SE EJECUTÓ (no debería)'; 
END TRY
BEGIN CATCH 
    PRINT 'Cliente con ventas, no se puede eliminar: ' + ERROR_MESSAGE(); 
END CATCH
--------------------------------------------------------------------------------
-- Intento de eliminar Propiedad con ventas asociadas
BEGIN TRY 
    DELETE FROM Propiedad WHERE id_propiedad = 1; 
    PRINT 'SE EJECUTÓ (no debería)'; 
END TRY
BEGIN CATCH 
    PRINT 'Propiedad con ventas, no se puede eliminar: ' + ERROR_MESSAGE(); 
END CATCH
--------------------------------------------------------------------------------
-- Intento de eliminar Rol con usuarios asignados
BEGIN TRY 
    DELETE FROM Rol WHERE id_rol = 2;           
    PRINT 'SE EJECUTÓ (no debería)'; 
END TRY
BEGIN CATCH 
    PRINT 'Rol con usuarios, no se puede eliminar: ' + ERROR_MESSAGE(); 
END CATCH
----------------------------------------------------------------------------------
-- Intento de asignar un precio negativo a una propiedad (Viola el CHECK)
BEGIN TRY 
    UPDATE Propiedad SET precio_propiedad = -5 WHERE id_propiedad = 3; 
    PRINT 'SE EJECUTÓ (no debería)'; 
END TRY
BEGIN CATCH 
    PRINT 'Precio negativo rechazado: ' + ERROR_MESSAGE(); 
END CATCH
------------------------------------------------------------------------------------
-- Intento de vender una propiedad que ya se encuentra vendida
BEGIN TRY 
    INSERT INTO Venta (id_propiedad, id_cliente, id_agente, tipo_venta, monto_venta) 
    VALUES (1, 2, 1, 'Venta', 1000000);
    PRINT 'SE EJECUTÓ (no debería)';
END TRY
BEGIN CATCH 
    PRINT 'Propiedad ya vendida, no se puede vender otra vez: ' + ERROR_MESSAGE(); 
END CATCH
GO


-- Eliminación física (datos temporales o erróneos sin relaciones)
EXEC sp_RegistrarCliente 1, 'Prueba', 'Temporal', NULL, '9-9999-9999', NULL, NULL;

SELECT id_cliente, nombre_cliente 
FROM Cliente 
WHERE nombre_cliente = 'Prueba';

DELETE FROM Cliente 
WHERE nombre_cliente = 'Prueba';

SELECT COUNT(*) AS clientes_prueba_restantes 
FROM Cliente 
WHERE nombre_cliente = 'Prueba';   -- 0
GO

/* 5. PRUEBAS POR PERFIL DE USUARIO */


--  Administrador (usuario 1)

EXEC sp_Login 'admin',    'Admin#2026';
PRINT '--- Administrador: registrar usuario';
EXEC sp_RegistrarUsuario 1, 'Hugo Salazar Mora', 'auditor2', 'auditor2@florida.cr', 'Auditor#2026', 4;
EXEC sp_ConsultarUsuarios 1;
EXEC sp_Reportes 1;    -- 3 reportes
EXEC sp_ConsultarClientes 1;
GO

--Update Cliente Set id_cliente =? where id_usuario = ?;

-- Agente (usuario 2, Mariana)

EXEC sp_Login 'msolis',   'Agente#2026';
DECLARE @nc INT;     -- ID del cliente nuevo

PRINT '--- Agente: registrar y consultar cliente';
EXEC sp_RegistrarCliente 2, 'Fabian', 'Quiros', 'Mora', '1-1745-0620', '8412-6603', 'fquiros@correo.cr';
SET @nc = (SELECT id_cliente FROM Cliente WHERE nombre_cliente = 'Fabian');
EXEC sp_ConsultarClientes 2, @nc;           -- Datos descifrados

PRINT '--- Agente: registrar una venta propia';
EXEC sp_RegistrarVenta @id_usuario = 2, @id_propiedad = 3, @id_cliente = @nc, @tipo_venta = 'Venta', @monto = 36900000, @cuotas = 4;
SELECT id_propiedad, estado_propiedad FROM Propiedad WHERE id_propiedad = 3;    -- Vendida

PRINT '--- Agente: solo ve sus ventas y sus comisiones';
EXEC sp_ConsultarVentas 2;                  -- Solo ventas de Mariana
EXEC sp_ConsultarComisiones 2;              -- Solo comisiones de Mariana

PRINT '--- Agente: acciones que no puede hacer (ESPERADO: todas denegadas)';

BEGIN TRY 
    EXEC sp_RegistrarVenta @id_usuario = 2, @id_propiedad = 1, @id_cliente = @nc, @tipo_venta = 'Venta', @monto = 1000000;
    PRINT 'SE EJECUTÓ (no debería)'; 
END TRY
BEGIN CATCH 
    PRINT 'Vender propiedad ya vendida: ' + ERROR_MESSAGE(); 
END CATCH

BEGIN TRY 
    EXEC sp_RegistrarUsuario 2, 'Nuevo', 'nuevo', 'n@florida.cr', 'Clave#2026', 2;
    PRINT 'SE EJECUTÓ (no debería)'; 
END TRY
BEGIN CATCH 
    PRINT 'Administrar usuarios: ' + ERROR_MESSAGE(); 
END CATCH

BEGIN TRY 
    EXEC sp_Reportes 2;                          
    PRINT 'SE EJECUTÓ (no debería)'; 
END TRY
BEGIN CATCH 
    PRINT 'Ver reportes: ' + ERROR_MESSAGE(); 
END CATCH

BEGIN TRY 
    EXEC sp_DesactivarUsuario 2, 5;              
    PRINT 'SE EJECUTÓ (no debería)'; 
END TRY
BEGIN CATCH 
    PRINT 'Eliminar/desactivar: ' + ERROR_MESSAGE(); 
END CATCH
GO


-- Cliente (usuario 4, Andrea)
EXEC sp_Login 'acampos',  'Cliente#2026';
PRINT '--- Cliente: solo ve su propia venta';
EXEC sp_ConsultarVentas 4;                  -- Solo la venta 1

PRINT '--- Cliente: acciones que no puede hacer (ESPERADO: todas denegadas)';

BEGIN TRY 
    EXEC sp_ConsultarClientes 4;                 
    PRINT 'SE EJECUTÓ (no debería)'; 
END TRY
BEGIN CATCH 
    PRINT 'Ver datos de clientes: ' + ERROR_MESSAGE(); 
END CATCH

BEGIN TRY 
    EXEC sp_RegistrarVenta @id_usuario = 4, @id_propiedad = 5, @id_cliente = 1, @tipo_venta = 'Venta', @monto = 1000000, @id_agente = 1;
    PRINT 'SE EJECUTÓ (no debería)'; 
END TRY
BEGIN CATCH 
    PRINT 'Registrar venta: ' + ERROR_MESSAGE(); 
END CATCH

BEGIN TRY 
    EXEC sp_RegistrarPago 4, 3;                  
    PRINT 'SE EJECUTÓ (no debería)'; 
END TRY
BEGIN CATCH 
    PRINT 'Registrar pago: ' + ERROR_MESSAGE(); 
END CATCH
GO


-- Auditor (usuario 6)
EXEC sp_Login 'auditor1', 'Auditor#2026';
PRINT '--- Auditor: ve todo en modo lectura';
EXEC sp_ConsultarVentas 6;                  -- Todas las ventas
EXEC sp_ConsultarComisiones 6;
EXEC sp_Reportes 6;

PRINT '--- Auditor: acciones que no puede hacer (ESPERADO: todas denegadas)';

BEGIN TRY 
    EXEC sp_RegistrarVenta @id_usuario = 6, @id_propiedad = 5, @id_cliente = 1, @tipo_venta = 'Venta', @monto = 1000000, @id_agente = 1;
    PRINT 'SE EJECUTÓ (no debería)'; 
END TRY
BEGIN CATCH 
    PRINT 'Registrar venta: ' + ERROR_MESSAGE(); 
END CATCH

BEGIN TRY 
    EXEC sp_CambiarPrecio 6, 5, 70000000;        
    PRINT 'SE EJECUTÓ (no debería)'; 
END TRY
BEGIN CATCH 
    PRINT 'Cambiar precio: ' + ERROR_MESSAGE(); 
END CATCH

BEGIN TRY 
    EXEC sp_ConsultarClientes 6;                 
    PRINT 'SE EJECUTÓ (no debería)'; 
END TRY
BEGIN CATCH 
    PRINT 'Ver datos personales de clientes: ' + ERROR_MESSAGE(); 
END CATCH

BEGIN TRY 
    EXEC sp_ConsultarUsuarios 6;                 
    PRINT 'SE EJECUTÓ (no debería)'; 
END TRY
BEGIN CATCH 
    PRINT 'Administrar usuarios: ' + ERROR_MESSAGE(); 
END CATCH
GO