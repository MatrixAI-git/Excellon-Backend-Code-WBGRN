CLASS lhc_ZI_MAN_GATE DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR zi_man_gate RESULT result.

    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR zi_man_gate RESULT result.

    METHODS read FOR READ
      IMPORTING keys FOR READ zi_man_gate RESULT result.

    METHODS lock FOR LOCK
      IMPORTING keys FOR LOCK zi_man_gate.

    METHODS addline FOR MODIFY
      IMPORTING keys FOR ACTION zi_man_gate~addline.

    METHODS cretgate FOR MODIFY
      IMPORTING keys FOR ACTION zi_man_gate~cretgate RESULT result.

    METHODS getdata FOR MODIFY
      IMPORTING keys FOR ACTION zi_man_gate~getdata.

ENDCLASS.

CLASS lhc_ZI_MAN_GATE IMPLEMENTATION.

  METHOD get_instance_features.
    result = VALUE #(
      FOR ls_key IN keys
      (
        %tky = ls_key-%tky
        %action-cretgate = if_abap_behv=>fc-o-enabled
      )
  ).
  ENDMETHOD.

  METHOD get_instance_authorizations.
  ENDMETHOD.

  METHOD read.
  ENDMETHOD.

  METHOD lock.
  ENDMETHOD.

  METHOD addline.
  ENDMETHOD.

  METHOD cretgate.
  ENDMETHOD.

  METHOD getdata.
  ENDMETHOD.

ENDCLASS.

CLASS lsc_ZI_MAN_GATE DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.

    METHODS finalize REDEFINITION.

    METHODS check_before_save REDEFINITION.

    METHODS save REDEFINITION.

    METHODS cleanup REDEFINITION.

    METHODS cleanup_finalize REDEFINITION.

ENDCLASS.

CLASS lsc_ZI_MAN_GATE IMPLEMENTATION.

  METHOD finalize.
  ENDMETHOD.

  METHOD check_before_save.
  ENDMETHOD.

  METHOD save.
  ENDMETHOD.

  METHOD cleanup.
  ENDMETHOD.

  METHOD cleanup_finalize.
  ENDMETHOD.

ENDCLASS.