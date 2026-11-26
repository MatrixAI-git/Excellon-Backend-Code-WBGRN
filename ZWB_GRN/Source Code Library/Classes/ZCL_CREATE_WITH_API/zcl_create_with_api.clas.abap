CLASS zcl_create_with_api DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    CONSTANTS:
      gc_base_url     TYPE string
        VALUE 'https://my436858-api.s4hana.cloud.sap/sap/opu/odata/sap/ZSB_MAN_GATE_NEW',
      gc_content_type TYPE string VALUE 'Content-Type',
      gc_json         TYPE string VALUE 'application/json',
      gc_csrf_fetch   TYPE string VALUE 'x-csrf-token',
      gc_fetch        TYPE string VALUE 'Fetch',
      gc_username     TYPE string VALUE 'TODO_LIST',
      gc_password     TYPE string VALUE 'lF<o9R[yPW~tHybws/7QMyFDuLlJ(kW>om&b>coT'.

    METHODS:
      set_basic_auth
        IMPORTING io_request TYPE REF TO if_web_http_request,

      patch_gate_head
        IMPORTING iv_ebeln           TYPE ebeln
                  iv_xblnr           TYPE string
                  iv_zxdat           TYPE string
                  iv_zcarr           TYPE string
                  iv_ztest           TYPE string
        EXPORTING ev_csrf            TYPE string
                  ev_body            TYPE string
                  ev_status          TYPE string
        RETURNING VALUE(rv_response) TYPE string
        RAISING   cx_static_check.

ENDCLASS.



CLASS ZCL_CREATE_WITH_API IMPLEMENTATION.


  METHOD if_oo_adt_classrun~main.
    TRY.
        DATA: lv_csrf   TYPE string,
              lv_body   TYPE string,
              lv_status TYPE string.

        DATA(lv_response) = patch_gate_head(
          EXPORTING
            iv_ebeln  = '1011000015'
            iv_xblnr  = 'INV-TEST-001'
            iv_zxdat  = '2026-06-02'
            iv_zcarr  = 'MH12AB1234'
            iv_ztest  = 'TEST305'
          IMPORTING
            ev_csrf   = lv_csrf
            ev_body   = lv_body
            ev_status = lv_status
        ).

        out->write( |CSRF Token : { lv_csrf }|     ).
        out->write( |JSON Body  : { lv_body }|     ).
        out->write( |HTTP Status: { lv_status }|   ).
        out->write( |Response   : { lv_response }| ).

      CATCH cx_static_check INTO DATA(lx_ex).
        out->write( |Error: { lx_ex->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD set_basic_auth.
    DATA(lv_plain)   = |{ gc_username }:{ gc_password }|.
    DATA(lv_encoded) = cl_web_http_utility=>encode_base64( lv_plain ).
    io_request->set_header_field(
      i_name  = 'Authorization'
      i_value = |Basic { lv_encoded }| ).
  ENDMETHOD.


  METHOD patch_gate_head.
    DATA(lv_url) = |{ gc_base_url }/ZC_GATE_HEAD('{ iv_ebeln }')|.

    " ---- Single client - keep alive across both calls ----
    DATA(lo_dest)   = cl_http_destination_provider=>create_by_url( lv_url ).
    DATA(lo_client) = cl_web_http_client_manager=>create_by_http_destination( lo_dest ).

    " == Step 1: GET to fetch CSRF token (same client, keep open) ==
    DATA(lo_get_req) = lo_client->get_http_request( ).

    set_basic_auth( lo_get_req ).

    lo_get_req->set_header_field(
      i_name  = gc_csrf_fetch
      i_value = gc_fetch ).
    lo_get_req->set_header_field(
      i_name  = 'Accept'
      i_value = gc_json ).

    DATA(lo_get_resp) = lo_client->execute( if_web_http_client=>get ).
    ev_csrf = lo_get_resp->get_header_field( 'x-csrf-token' ).

    " Check we actually got a token
    IF ev_csrf IS INITIAL OR ev_csrf = 'Required'.
      rv_response = lo_get_resp->get_text( ).
      ev_status   = 'CSRF fetch failed - check auth'.
      lo_client->close( ).
      RETURN.
    ENDIF.

    " == Step 2: PATCH on the SAME client (session cookie preserved) ==
    DATA(lo_patch_req) = lo_client->get_http_request( ).

    set_basic_auth( lo_patch_req ).
    lo_patch_req->set_header_field( i_name = gc_content_type i_value = gc_json ).
    lo_patch_req->set_header_field( i_name = 'Accept'        i_value = gc_json ).
    lo_patch_req->set_header_field( i_name = gc_csrf_fetch   i_value = ev_csrf ).

    ev_body = |\{"xblnr":"{ iv_xblnr }",| &
              |"zxdat":"{ iv_zxdat }T00:00:00",| &
              |"zcarr":"{ iv_zcarr }",| &
              |"ztest":"{ iv_ztest }"\}|.

    lo_patch_req->set_text( ev_body ).

    DATA(lo_patch_resp) = lo_client->execute( if_web_http_client=>patch ).
    DATA(ls_status)     = lo_patch_resp->get_status( ).

    ev_status   = |{ ls_status-code } { ls_status-reason }|.
    rv_response = lo_patch_resp->get_text( ).

    lo_client->close( ).
  ENDMETHOD.
ENDCLASS.