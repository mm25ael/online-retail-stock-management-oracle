/*============================================================
Task 11: Transfer stock between depot cells

Preparation
-------------
Run the supplied SetupCourseWork.sql once before attempting any task.
This task is independent; no other numbered task must be completed first.

Supplied table:
- RT11_Cell: Independent inter-depot inventory cells.

Deliverable
-------------
Create a procedure named RT11_Transfer.
Required procedure: RT11_Transfer(p_sku IN VARCHAR2,p_from IN NUMBER,p_to IN NUMBER,p_units IN NUMBER).

Requirement
-------------
Move a positive whole number of units of the requested SKU between two different depots. Both depot cells must exist and the source must have sufficient stock. Debit and credit the same number of units as one operation. Any invalid request raises -20111 and leaves both cells unchanged. Protect both cells against concurrent changes in ascending DepotID order.

Total Marks: 9
============================================================*/

SET SERVEROUTPUT ON
SET DEFINE OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK

-- Supplied task identifier; leave this block in place.
BEGIN
    DBMS_SESSION.SET_IDENTIFIER('COURSEWORK_TASK11');
    -- TODO: implement Task 11 below this session block using only supplied base objects.
END;
/

CREATE OR REPLACE PROCEDURE RT11_Transfer(
    p_sku   IN VARCHAR2,
    p_from  IN NUMBER,
    p_to    IN NUMBER,
    p_units IN NUMBER)
IS
    v_from_units NUMBER;
    v_to_units   NUMBER;
BEGIN
    SAVEPOINT rt11_transfer_start;

    IF p_sku IS NULL
       OR p_from IS NULL
       OR p_to IS NULL
       OR p_units IS NULL
       OR p_from = p_to
       OR p_units <= 0
       OR p_units <> TRUNC(p_units)
    THEN
        RAISE_APPLICATION_ERROR(
            -20111, 'Invalid stock transfer request');
    END IF;

    IF p_from < p_to THEN
        SELECT Units
        INTO v_from_units
        FROM RT11_Cell
        WHERE SKU = p_sku
        AND DepotID = p_from
        FOR UPDATE;

        SELECT Units
        INTO v_to_units
        FROM RT11_Cell
        WHERE SKU = p_sku
        AND DepotID = p_to
        FOR UPDATE;

    ELSE
        SELECT Units
        INTO v_to_units
        FROM RT11_Cell
        WHERE SKU = p_sku
        AND DepotID = p_to
        FOR UPDATE;

        SELECT Units
        INTO v_from_units
        FROM RT11_Cell
        WHERE SKU = p_sku
        AND DepotID = p_from
        FOR UPDATE;

    END IF;

    IF v_from_units < p_units THEN
        RAISE_APPLICATION_ERROR(
            -20111, 'Insufficient stock in source depot');
    END IF;

    UPDATE RT11_Cell
    SET Units = Units - p_units
    WHERE SKU = p_sku
    AND DepotID = p_from;

    UPDATE RT11_Cell
    SET Units = Units + p_units
    WHERE SKU = p_sku
    AND DepotID = p_to;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        ROLLBACK TO rt11_transfer_start;
        RAISE_APPLICATION_ERROR(
            -20111, 'Source or destination depot does not exist');

    WHEN OTHERS THEN
        ROLLBACK TO rt11_transfer_start;
        RAISE;
END;
/
