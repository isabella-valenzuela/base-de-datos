SET SERVEROUTPUT ON;


--Pregunta 1

CREATE OR REPLACE TRIGGER TR_BOOKING_AUDIT
BEFORE UPDATE ON ex261_bookings 
FOR EACH ROW
BEGIN
    :NEW.updated_at := SYSTIMESTAMP;
    :NEW.updated_by := USER;
    
END TR_BOOKING_AUDIT;
/

CREATE OR REPLACE TRIGGER TR_VALIDTE_BOOKING 
BEFORE INSERT ON ex261_bookings
FOR EACH ROW
    DECLARE
    v_cruces NUMBER;
    BEGIN
    
    SELECT COUNT(*) INTO v_cruces
    FROM ex261_bookings b
    WHERE :NEW.ROOM_ID = b.ROOM_ID
    AND :NEW.CHECK_IN < b.CHECK_OUT
    AND :NEW.CHECK_OUT > b.CHECK_IN
    AND b.BOOKING_STATUS != 'Cancelled';
    
    IF(v_cruces > 0) THEN
    RAISE_APPLICATION_ERROR(-20001, 'Habitación ya reservada para las fechas seleccionadas.');
    END IF;
    
    END TR_VALIDTE_BOOKING;
    /
   
--Caso 1    
INSERT INTO ex261_bookings (booking_id, GUEST_ID, ROOM_ID, CHECK_IN, CHECK_OUT, 
TOTAL_AMOUNT, BOOKING_STATUS, CREATED_AT, CREATED_BY) 
VALUES  
(13,10,10, TO_DATE('07/09/2026','DD/MM/YYYY'), TO_DATE('08/09/2026','DD/MM/YYYY'), 
500,'Pending', SYSTIMESTAMP, USER); 
--Caso 2  
INSERT INTO ex261_bookings (booking_id, GUEST_ID, ROOM_ID, CHECK_IN, CHECK_OUT, 
TOTAL_AMOUNT, BOOKING_STATUS, CREATED_AT, CREATED_BY) 
VALUES  
(14,7,4, TO_DATE('15/07/2026','DD/MM/YYYY'), TO_DATE('17/07/2026','DD/MM/YYYY'), 
550,'Pending', SYSTIMESTAMP, USER); 

CREATE OR REPLACE TRIGGER TR_VALIDATE_PAYMENT 
BEFORE INSERT ON ex261_FINANCIAL_TRANSACTIONS
FOR EACH ROW
DECLARE
    v_nuevo_total NUMBER;
    v_total_maximo NUMBER;
    v_total_acumulado NUMBER;
BEGIN

SELECT NVL(SUM(AMOUNT),0) INTO v_total_acumulado
FROM ex261_financial_transactions f
WHERE f.booking_id = :NEW.booking_id;


SELECT total_amount INTO v_total_maximo
FROM ex261_bookings b
WHERE :NEW.BOOKING_ID = b.booking_id;

v_nuevo_total := v_total_acumulado + :NEW.AMOUNT;

IF (v_nuevo_total > v_total_maximo) THEN
    RAISE_APPLICATION_ERROR(-20002, 'El pago supera el total de la reserva.');
END IF;

END TR_VALIDATE_PAYMENT;
/

INSERT INTO ex261_BOOKINGS 
(booking_id, guest_id, room_id, check_in, check_out, total_amount, booking_status) 
VALUES 
(100, 1, 1, TO_DATE('01/08/2026','DD/MM/YYYY'), TO_DATE('05/08/2026','DD/MM/YYYY'), 
1000,'Confirmed'); 
  
--No existen pagos registrados. Insertamos un pago. 
  
INSERT INTO ex261_FINANCIAL_TRANSACTIONS 
(transaction_id, booking_id, transaction_type_id, payment_method_id, amount, 
description) 
VALUES  
(100, 100, 1, 1, 400, 'Primer pago'); 
  
INSERT INTO ex261_FINANCIAL_TRANSACTIONS 
(transaction_id, booking_id, transaction_type_id, payment_method_id, amount, 
description) 
VALUES 
(101, 100, 1, 1, 600, 'Pago final'); 
--Ahora la reserva ya tiene 1000 registrados. 
INSERT INTO ex261_FINANCIAL_TRANSACTIONS 
(transaction_id, 
booking_id, 
transaction_type_id, payment_method_id, amount, 
description) 
VALUES 
(102, 100, 1, 1, 100,'Pago adicional'); 


--Pregunta 2


CREATE OR REPLACE FUNCTION FN_VALOR_LINEA_POR_CLIENTE (
p_cliente_id IN NUMBER,
p_linea IN VARCHAR2)
RETURN NUMBER 
IS

 v_total NUMBER := 0;
CURSOR cursor1(id_cliente IN NUMBER, linea IN VARCHAR2) IS 
SELECT NVL(d.CANTIDAD_PARES,0) as cantidad, NVL(m.PRECIO_MAYOR,0) as precio
FROM COM_CLIENTES c
INNER JOIN COM_PEDIDOS p
ON p.CLIENTE_ID = c.CLIENTE_ID
INNER JOIN COM_DETALLES_PEDIDOS d
ON d.PEDIDO_ID = P.PEDIDO_ID
INNER JOIN CAT_MODELOS m
ON m.MODELO_ID = d.MODELO_ID
WHERE c.CLIENTE_ID = id_cliente
AND m.LINEA  = linea;

registro cursor1%ROWTYPE;
BEGIN
OPEN cursor1(p_cliente_id, p_linea);

    LOOP
        FETCH cursor1 into registro;
        EXIT WHEN cursor1%NOTFOUND;
        v_total := v_total + (registro.cantidad * registro.precio);
    END LOOP;
    
    return ROUND(v_total, 2);
CLOSE cursor1;

END FN_VALOR_LINEA_POR_CLIENTE;
/
SET SERVEROUTPUT ON;
DECLARE 
v_total NUMBER;
BEGIN
v_total := fn_valor_linea_por_cliente(101, 'DAMAS');
DBMS_OUTPUT.PUT_LINE(v_total);
END;


--Pregunta 2b
SET SERVEROUTPUT ON;
CREATE OR REPLACE PROCEDURE PRC_REPORTE_PROVEEDORES (
p_porcentaje IN NUMBER)
IS

CURSOR c_proveedores IS
SELECT p.PROVEEDOR_ID, p.RAZON_SOCIAL, p.DESC_VOLUMEN_PCT
FROM COM_PROVEEDORES p
WHERE p.ACTIVO = 1;

CURSOR c_precios(id_proveedor NUMBER) IS
SELECT m.DESCRIPCION, p.PRECIO_UNITARIO
FROM COM_PRECIOS_PACTADOS p, ALM_MATERIAS_PRIMAS m
WHERE id_proveedor = p.PROVEEDOR_ID
AND m.MATERIA_PRIMA_ID = p.MATERIA_PRIMA_ID;
BEGIN   
DBMS_OUTPUT.PUT_LINE('Proveedores que ofrecen descuento mayor a '|| p_porcentaje || ' %');
DBMS_OUTPUT.PUT_LINE('==================================================================');

FOR r_proveedores IN c_proveedores LOOP
    if r_proveedores.DESC_VOLUMEN_PCT > p_porcentaje THEN
        DBMS_OUTPUT.PUT_LINE('Proveedor: '||r_proveedores.RAZON_SOCIAL);
        DBMS_OUTPUT.PUT_LINE('Descuento ofrecido: ' || r_proveedores.DESC_VOLUMEN_PCT || ' %');
        DBMS_OUTPUT.PUT_LINE('  Listado de precios vigentes:');
        FOR r_precios IN c_precios(r_proveedores.PROVEEDOR_ID) LOOP
        DBMS_OUTPUT.PUT_LINE('      - '||r_precios.DESCRIPCION||': S/. ' || ROUND(r_precios.PRECIO_UNITARIO, 2));
        END LOOP;
        DBMS_OUTPUT.PUT_LINE('----------------------------------------------------------------');
END IF;
END LOOP;
END PRC_REPORTE_PROVEEDORES;
/

EXEC PRC_REPORTE_PROVEEDORES(4);