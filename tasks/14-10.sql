/*============================================================
Task 14: Reserve a basket line with captured pricing

Preparation
-------------
Run the supplied SetupCourseWork.sql once before attempting any task.
This task is independent; no other numbered task must be completed first.

Supplied tables:
- RT14_Buyer: Reservation buyers.
- RT14_Lot: Single-lot sale availability.
- RT14_Reservation: Captured-price stock reservations.
For the 0/1 flag columns (Enabled), 1 means true and 0 means false.

Deliverable
-------------
Create a procedure named RT14_Reserve.
Required procedure: RT14_Reserve(p_buyer IN NUMBER,p_sku IN VARCHAR2,p_units IN NUMBER,p_reservation OUT NUMBER).

Requirement
-------------
Reserve a positive whole number of units for an active buyer from an existing stock lot with sufficient availability. Record the buyer, SKU, quantity and current TicketPrice, reduce availability by the reserved units and return the new ReservationID. These changes succeed together. Missing, ineligible or invalid requests raise -20114 without partial changes. Protect the buyer and lot against conflicting changes.

Total Marks: 10
============================================================*/

SET SERVEROUTPUT ON
SET DEFINE OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK

-- Supplied task identifier; leave this block in place.
BEGIN
    DBMS_SESSION.SET_IDENTIFIER('COURSEWORK_TASK14');
    -- TODO: implement Task 14 below this session block using only supplied base objects.
END;
/


CREATE OR REPLACE PROCEDURE RT14_Reserve(
    p_buyer       IN NUMBER,
    p_sku         IN VARCHAR2,
    p_units       IN NUMBER,
    p_reservation OUT NUMBER)
IS
    v_enabled      RT14_Buyer.Enabled%TYPE;
    v_available    RT14_Lot.Available%TYPE;
    v_ticket_price RT14_Lot.TicketPrice%TYPE;
BEGIN
    SAVEPOINT rt14_reserve_start;
    p_reservation := NULL;

    IF p_buyer IS NULL
       OR p_sku IS NULL
       OR p_units IS NULL
       OR p_units <= 0
       OR p_units <> TRUNC(p_units)
    THEN
        RAISE_APPLICATION_ERROR(
            -20114, 'Invalid reservation request');
    END IF;

    SELECT Enabled
    INTO v_enabled
    FROM RT14_Buyer
    WHERE BuyerID = p_buyer
    FOR UPDATE;

    IF v_enabled <> 1 THEN
        RAISE_APPLICATION_ERROR(
            -20114, 'Buyer is not active');
    END IF;

    SELECT Available, TicketPrice
    INTO v_available, v_ticket_price
    FROM RT14_Lot
    WHERE SKU = p_sku
    FOR UPDATE;

    IF v_available < p_units THEN
        RAISE_APPLICATION_ERROR(
            -20114, 'Insufficient stock available');
    END IF;

    INSERT INTO RT14_Reservation(
        BuyerID,
        SKU,
        Units,
        CapturedPrice)
    VALUES (
        p_buyer,
        p_sku,
        p_units,
        v_ticket_price)
    RETURNING ReservationID INTO p_reservation;

    UPDATE RT14_Lot
    SET Available = Available - p_units
    WHERE SKU = p_sku;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        ROLLBACK TO rt14_reserve_start;
        p_reservation := NULL;
        RAISE_APPLICATION_ERROR(
            -20114, 'Buyer or stock lot does not exist');

    WHEN OTHERS THEN
        ROLLBACK TO rt14_reserve_start;
        p_reservation := NULL;
        RAISE;
END;
/
