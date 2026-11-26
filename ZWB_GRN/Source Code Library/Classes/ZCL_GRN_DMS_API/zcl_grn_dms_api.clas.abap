CLASS zcl_grn_dms_api DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    CLASS-METHODS post_grn
      IMPORTING
        iv_matdoc TYPE string
        iv_dmsref TYPE zdt_grn__header-dmsrefno
        it_items  TYPE STANDARD TABLE.

  PROTECTED SECTION.
  PRIVATE SECTION.

ENDCLASS.



CLASS ZCL_GRN_DMS_API IMPLEMENTATION.


  METHOD post_grn.

    DATA: lo_http_client  TYPE REF TO if_web_http_client,
          lo_request      TYPE REF TO if_web_http_request,
          lo_response     TYPE REF TO if_web_http_response,
          lv_json_body    TYPE string,
          lv_response_str TYPE string,
          lv_status_code  TYPE i,
          lv_auth         TYPE string,
          lv_items_json   TYPE string,
          lv_date_str     TYPE string.

    DATA ls_item TYPE zdt_grn__item.

    IF it_items IS INITIAL.
      RETURN.
    ENDIF.

*--------------------------------------------------------------------*
* Date Format
*--------------------------------------------------------------------*
    DATA: lv_timestamp TYPE timestampl,
          lv_date      TYPE d,
          lv_time      TYPE t.

    GET TIME STAMP FIELD lv_timestamp.

    CONVERT TIME STAMP lv_timestamp
            TIME ZONE 'INDIA'
            INTO DATE lv_date
                 TIME lv_time.

    lv_date_str =
      |{ lv_date DATE = ISO }T{ lv_time TIME = ISO }|.

*--------------------------------------------------------------------*
* Build Items JSON from table — all items in one array
*--------------------------------------------------------------------*
    DATA lv_first TYPE abap_bool VALUE abap_true.
    DATA lv_cost  TYPE i_productvaluationbasic-standardprice.
    DATA: ls_data    TYPE i_batchdistinct,
          lv_object  TYPE i_clfnobjectcharcvalue,
          lv_chassis TYPE string,
          lv_engine  TYPE string,
          lv_vin     TYPE string.
          lv_first = abap_true.   " make sure this is set before the loop

LOOP AT it_items INTO ls_item.

  CLEAR: lv_cost, lv_chassis, lv_engine, lv_vin,
         ls_data-clfnobjectinternalid.

  " ---- Cost (always) ----
  SELECT SINGLE inventoryvaluationprocedure, movingaverageprice, standardprice
    FROM i_productvaluationbasic
    WHERE product = @ls_item-material
    INTO @DATA(ls_cost).
  IF sy-subrc = 0.
    lv_cost = COND #( WHEN ls_cost-inventoryvaluationprocedure = 'V'
                      THEN ls_cost-movingaverageprice
                      ELSE ls_cost-standardprice ).
  ENDIF.

  " ---- Batch characteristics (only if batch exists) ----
  IF ls_item-batch IS NOT INITIAL.

    SELECT SINGLE clfnobjectinternalid
      FROM i_batchdistinct
      WHERE batch    = @ls_item-batch
        AND material = @ls_item-material
      INTO @ls_data-clfnobjectinternalid.

    IF sy-subrc = 0.
      SELECT charcinternalid, charcvalue
        FROM i_clfnobjectcharcvalue
        WHERE clfnobjectinternalid = @ls_data-clfnobjectinternalid
          AND charcinternalid IN ( '0000000905', '0000000906', '0000000907' )
        INTO TABLE @DATA(lt_charc).

      lv_chassis = VALUE #( lt_charc[ charcinternalid = '0000000905' ]-charcvalue OPTIONAL ).
      lv_engine  = VALUE #( lt_charc[ charcinternalid = '0000000906' ]-charcvalue OPTIONAL ).
      lv_vin     = VALUE #( lt_charc[ charcinternalid = '0000000907' ]-charcvalue OPTIONAL ).
    ENDIF.

  ENDIF.

  " ---- Build JSON (always, with or without batch) ----
  IF lv_first = abap_false.
    lv_items_json = lv_items_json && ','.
  ENDIF.
  lv_first = abap_false.

  lv_items_json = lv_items_json &&
    |\{| &&
    |"MaterialDocumentDate":"{ lv_date_str }",| &&
    |"UnitOfMeasure":"{ ls_item-unitofmeasure }",| &&
    |"MaterialDocument":"{ iv_matdoc }",| &&
    |"ManufacturingDate":"",| &&
    |"Quantity":"{ ls_item-doc_quan303 }",| &&
    |"Cost":"{ lv_cost }",| &&
    |"Material":"{ ls_item-material }",| &&
    |"ChassisNo":"{ lv_chassis }",| &&
    |"EngineNo":"{ lv_engine }",| &&
    |"VIN":"{ lv_vin }",| &&
    |"Batch":"{ ls_item-batch }"| &&
    |\}|.

ENDLOOP.

*    LOOP AT it_items INTO ls_item.
*
*      CLEAR lv_cost.
*
*      SELECT SINGLE inventoryvaluationprocedure,
*                    movingaverageprice,
*                    standardprice
*        FROM i_productvaluationbasic
*        WHERE product = @ls_item-material
*        INTO @DATA(ls_cost).
*
*      SELECT SINGLE clfnobjectinternalid
*    FROM i_batchdistinct
*    WHERE batch   = @ls_item-batch
*      AND material = @ls_item-material
*    INTO @ls_data-clfnobjectinternalid.
*
*      IF sy-subrc <> 0.
*        CONTINUE.
*      ENDIF.
*
*      "Fetch Chassis Number: Characteristic ID 905
*      SELECT SINGLE charcvalue
*        FROM i_clfnobjectcharcvalue
*        WHERE clfnobjectinternalid = @ls_data-clfnobjectinternalid
*          AND charcinternalid      = '0000000905'
*        INTO @lv_chassis.
*
*      "Fetch Engine Number: Characteristic ID 906
*      SELECT SINGLE charcvalue
*        FROM i_clfnobjectcharcvalue
*        WHERE clfnobjectinternalid = @ls_data-clfnobjectinternalid
*          AND charcinternalid      = '0000000906'
*        INTO @lv_engine.
*
*      "Fetch VIN: Characteristic ID 907
*      SELECT SINGLE charcvalue
*        FROM i_clfnobjectcharcvalue
*        WHERE clfnobjectinternalid = @ls_data-clfnobjectinternalid
*          AND charcinternalid      = '0000000907'
*        INTO @lv_vin.
*
*
*
*      IF sy-subrc = 0.
*        IF ls_cost-inventoryvaluationprocedure = 'V'.
*          lv_cost = ls_cost-movingaverageprice.
*        ELSE.
*          lv_cost = ls_cost-standardprice.
*        ENDIF.
*      ENDIF.
*
*      IF lv_first = abap_false.
*        lv_items_json = lv_items_json && ','.
*      ENDIF.
*      lv_first = abap_false.
*
*      lv_items_json = lv_items_json &&
*        |\{| &&
*        |"MaterialDocumentDate":"{ lv_date_str }",| &&
*        |"UnitOfMeasure":"{ ls_item-unitofmeasure }",| &&
*        |"MaterialDocument":"{ iv_matdoc }",| &&
*        |"ManufacturingDate":"",| &&
*        |"Quantity":"{ ls_item-doc_quan303 }",| &&
*        |"Cost":"{ lv_cost }",| &&
*        |"Material":"{ ls_item-material }"| &&
*        |"ChassisNo":"{ lv_chassis }"| &&
*        |"EngineNo":"{ lv_engine }"| &&
*        |"VIN":"{ lv_vin }"| &&
*        |"Batch":"{ ls_item-batch }"| &&
*        |\}|.
*
*    ENDLOOP.
*
**--------------------------------------------------------------------*
* Final JSON — Plant/StorageLocation from first item
*--------------------------------------------------------------------*
    READ TABLE it_items INTO ls_item INDEX 1.

    lv_json_body =
      |\{| &&
      |"Plant":"{ ls_item-plant }",| &&
      |"StorageLocation":"{ ls_item-storagelocation }",| &&
      |"DMSReferenceNo":"{ iv_dmsref }",| &&
      |"Items":[{ lv_items_json }]| &&
      |\}|.

*--------------------------------------------------------------------*
* Basic Auth
*--------------------------------------------------------------------*
    DATA(lv_plain) = |dms:123|.

    DATA(lv_xstring) =
      cl_abap_conv_codepage=>create_out(
      )->convert( source = lv_plain ).

    lv_auth =
      cl_web_http_utility=>encode_x_base64( lv_xstring ).

*--------------------------------------------------------------------*
* Create HTTP Client
*--------------------------------------------------------------------*
    TRY.
        DATA(lo_dest) =
          cl_http_destination_provider=>create_by_url(
            'https://saps4hanawebapi.excelloncloud.com/api/sap/PurchaseFlow/grn' ).

        lo_http_client =
          cl_web_http_client_manager=>create_by_http_destination( lo_dest ).

      CATCH cx_http_dest_provider_error INTO DATA(lx_dest).
        RETURN.
    ENDTRY.

*--------------------------------------------------------------------*
* POST
*--------------------------------------------------------------------*
    TRY.
        lo_request = lo_http_client->get_http_request( ).

        lo_request->set_header_fields(
          VALUE #(
            ( name = 'Authorization' value = |Basic { lv_auth }| )
            ( name = 'Content-Type'  value = 'application/json' )
            ( name = 'Accept'        value = 'application/json' )
          ) ).

        lo_request->set_text( lv_json_body ).

        lo_response =
          lo_http_client->execute( if_web_http_client=>post ).

        lv_status_code  = lo_response->get_status( )-code.
        lv_response_str = lo_response->get_text( ).

        lo_http_client->close( ).

      CATCH cx_web_http_client_error INTO DATA(lx_post).
        lo_http_client->close( ).
        RETURN.
    ENDTRY.

*--------------------------------------------------------------------*
* Handle Response
*--------------------------------------------------------------------*
    IF lv_status_code = 200 OR lv_status_code = 201.
      " Success

    ELSE.
      " Parse error detail
      TYPES: BEGIN OF ty_dms_error,
               type   TYPE string,
               title  TYPE string,
               status TYPE i,
               detail TYPE string,
             END OF ty_dms_error.

      DATA: ls_dms_err   TYPE ty_dms_error,
            lv_error_msg TYPE string.

      TRY.
          /ui2/cl_json=>deserialize(
            EXPORTING json = lv_response_str
            CHANGING  data = ls_dms_err ).
          lv_error_msg = ls_dms_err-detail.
        CATCH cx_root.
          lv_error_msg = lv_response_str.
      ENDTRY.

      IF lv_error_msg IS INITIAL.
        lv_error_msg = lv_response_str.
      ENDIF.



    ENDIF.

  ENDMETHOD.
ENDCLASS.