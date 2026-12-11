/*============================================================
Task 13: Settle a receivable exactly once

Preparation
-------------
Run the supplied SetupCourseWork.sql once before attempting any task.
This task is independent; no other numbered task must be completed first.

Supplied tables:
- RT13_Receivable: Unsettled bill balances.
- RT13_Settlement: Exactly one settlement per bill.

Deliverable
-------------
Create a procedure named RT13_Settle.
Required procedure: RT13_Settle(p_bill IN NUMBER,p_amount IN NUMBER).

Requirement
-------------
Settle an existing unpaid bill exactly once. Accept only a positive amount equal to AmountDue. Record one matching settlement and its settlement time together. Missing bills, incorrect amounts and repeated settlement raise -20113. Failures must leave no partial changes. Protect the bill against conflicting simultaneous settlement.

Total Marks: 8
============================================================*/

SET SERVEROUTPUT ON
SET DEFINE OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK

-- Supplied task identifier; leave this block in place.
BEGIN
    DBMS_SESSION.SET_IDENTIFIER('COURSEWORK_TASK13');
    -- TODO: implement Task 13 below this session block using only supplied base objects.
END;
/

CREATE OR REPLACE PROCEDURE RT13_Settle(
    p_bill   IN NUMBER,
    p_amount IN NUMBER
)
IS
    v_amount_due RT13_Receivable.AmountDue%TYPE;
    v_settled_on RT13_Receivable.SettledOn%TYPE;
BEGIN
    SAVEPOINT rt13_settle_start;

    IF p_bill IS NULL
       OR p_amount IS NULL
       OR p_amount <= 0
    THEN
        RAISE_APPLICATION_ERROR(
            -20113, 'Invalid bill or settlement amount');
    END IF;

    SELECT AmountDue, SettledOn
    INTO v_amount_due, v_settled_on
    FROM RT13_Receivable
    WHERE BillID = p_bill
    FOR UPDATE;

    IF v_settled_on IS NOT NULL THEN
        RAISE_APPLICATION_ERROR(
            -20113, 'Bill has already been settled');
    END IF;

    IF p_amount <> v_amount_due THEN
        RAISE_APPLICATION_ERROR(
            -20113, 'Settlement amount must equal the amount due');
    END IF;

    INSERT INTO RT13_Settlement (BillID, Amount)
    VALUES (p_bill, p_amount);
    UPDATE RT13_Receivable
    SET SettledOn = SYSDATE
    WHERE BillID = p_bill;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        ROLLBACK TO rt13_settle_start;
        RAISE_APPLICATION_ERROR(
            -20113, 'Bill does not exist');

    WHEN OTHERS THEN
        ROLLBACK TO rt13_settle_start;
        RAISE;
END;
/