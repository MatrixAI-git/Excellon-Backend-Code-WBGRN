CLASS zcl_sales_price_api_test DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC
  INHERITING FROM cl_xco_cp_adt_simple_classrun.

  PUBLIC SECTION.
    METHODS main REDEFINITION.

ENDCLASS.



CLASS ZCL_SALES_PRICE_API_TEST IMPLEMENTATION.


  METHOD main.

    DATA: lo_http_client  TYPE REF TO if_web_http_client,
          lo_request      TYPE REF TO if_web_http_request,
          lo_response     TYPE REF TO if_web_http_response,
          lv_response_str TYPE string,
          lv_status_code  TYPE i,
          lv_auth2        TYPE string.

    TYPES: BEGIN OF ty_condition_record,
             conditionratevalue TYPE string,
           END OF ty_condition_record.

    TYPES: BEGIN OF ty_validity,
             material                   TYPE string,
             plant                      TYPE string,
             conditionvaliditystartdate TYPE string,
             to_slsprcgconditionrecord  TYPE ty_condition_record,
           END OF ty_validity.

    TYPES: BEGIN OF ty_results,
             results TYPE STANDARD TABLE OF ty_validity WITH DEFAULT KEY,
           END OF ty_results.

    TYPES: BEGIN OF ty_d,
             d TYPE ty_results,
           END OF ty_d.

    DATA ls_response TYPE ty_d.

    " ----------------------------------------------------------------
    " Build Auth
    " ----------------------------------------------------------------
    DATA(lv_xstring) = cl_abap_conv_codepage=>create_out( )->convert(
                         source = 'API_USER:dWL}(2zq)8}Ui2jT/$cQSxlYz7ehk+Sf3R\arl+%' ).
    lv_auth2 = cl_web_http_utility=>encode_x_base64( lv_xstring ).

    " ----------------------------------------------------------------
    " Build URL
    " ----------------------------------------------------------------
    DATA(lv_url) = `https://my418361-api.s4hana.cloud.sap/sap/opu/odata/sap/API_SLSPRICINGCONDITIONRECORD_SRV/A_SlsPrcgCndnRecdValidity?$filter=ConditionValidityStartDate le datetime'2026-06-24T00:00:00' and ConditionType eq 'PPR0'&$select=Material,` &&
`Plant,ConditionValidityStartDate,to_SlsPrcgConditionRecord/ConditionRateValue&$expand=to_SlsPrcgConditionRecord&$format=json`.

    " ----------------------------------------------------------------
    " Create HTTP Client
    " ----------------------------------------------------------------
    TRY.
        DATA(lo_dest) = cl_http_destination_provider=>create_by_url( lv_url ).
        lo_http_client = cl_web_http_client_manager=>create_by_http_destination( lo_dest ).
      CATCH cx_http_dest_provider_error INTO DATA(lx_dest).
        out->write( |Destination error: { lx_dest->get_text( ) }| ).
        RETURN.
    ENDTRY.

    " ----------------------------------------------------------------
    " GET Request
    " ----------------------------------------------------------------
    TRY.
        lo_request = lo_http_client->get_http_request( ).
        lo_request->set_header_field( i_name = 'Authorization' i_value = |Basic { lv_auth2 }| ).
        lo_request->set_header_field( i_name = 'Accept'        i_value = 'application/json' ).

        lo_response     = lo_http_client->execute( if_web_http_client=>get ).
        lv_status_code  = lo_response->get_status( )-code.
        lv_response_str = lo_response->get_text( ).
        lo_http_client->close( ).
      CATCH cx_web_http_client_error INTO DATA(lx_get).
        lo_http_client->close( ).
        out->write( |GET failed: { lx_get->get_text( ) }| ).
        RETURN.
    ENDTRY.

    " ----------------------------------------------------------------
    " Parse + Output
    " ----------------------------------------------------------------
    IF lv_status_code = 200.

      TRY.
          /ui2/cl_json=>deserialize(
            EXPORTING json        = lv_response_str
                      pretty_name = /ui2/cl_json=>pretty_mode-none
            CHANGING  data        = ls_response ).
        CATCH cx_root INTO DATA(lx_json).
          out->write( |JSON parse error: { lx_json->get_text( ) }| ).
          RETURN.
      ENDTRY.

      out->write( '=============================================' ).
      out->write( 'Material | Plant | Validity From | Base Price' ).
      out->write( '=============================================' ).

      LOOP AT ls_response-d-results INTO DATA(ls_rec).

        DATA(lv_mat)   = COND string( WHEN ls_rec-material IS INITIAL
                                      THEN '(blank)'
                                      ELSE ls_rec-material ).

        DATA(lv_plant) = COND string( WHEN ls_rec-plant IS INITIAL
                                      THEN '(blank)'
                                      ELSE ls_rec-plant ).

        DATA lv_date TYPE string.
        IF strlen( ls_rec-conditionvaliditystartdate ) >= 10.
          lv_date = ls_rec-conditionvaliditystartdate(10).
        ELSE.
          lv_date = ls_rec-conditionvaliditystartdate.
        ENDIF.

        DATA(lv_price) = ls_rec-to_slsprcgconditionrecord-conditionratevalue.

        out->write( |{ lv_mat } | &&
                    |{ lv_plant } | &&
                    |{ lv_date } | &&
                    |{ lv_price }| ).

      ENDLOOP.

      out->write( '=============================================' ).

    ELSE.
      out->write( |API Failed. HTTP Status: { lv_status_code }| ).
      out->write( |Response: { lv_response_str }| ).
    ENDIF.

  ENDMETHOD.
ENDCLASS.