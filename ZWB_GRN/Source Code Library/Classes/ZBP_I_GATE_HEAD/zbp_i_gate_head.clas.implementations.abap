CLASS lhc_ZI_GATE_HEAD DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR zi_gate_head RESULT result.

    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR zi_gate_head RESULT result.

    METHODS update FOR MODIFY
      IMPORTING entities FOR UPDATE zi_gate_head.



    METHODS read FOR READ
      IMPORTING keys FOR READ zi_gate_head RESULT result.

    METHODS lock FOR LOCK
      IMPORTING keys FOR LOCK zi_gate_head.

    METHODS rba_Item FOR READ
      IMPORTING keys_rba FOR READ zi_gate_head\_Item FULL result_requested RESULT result LINK association_links.



ENDCLASS.

CLASS lhc_ZI_GATE_HEAD IMPLEMENTATION.

  METHOD get_instance_features.

  ENDMETHOD.

  METHOD get_instance_authorizations.
  ENDMETHOD.

  METHOD update.

  ENDMETHOD.




  METHOD read.
  ENDMETHOD.

  METHOD lock.
  ENDMETHOD.

  METHOD rba_Item.

    LOOP AT keys_rba ASSIGNING FIELD-SYMBOL(<ls_key>).

      " Read all items for this header key
      SELECT
          dmsrefno,
          itemnumber,
          doc_count,
          material,
          quantity,
          unitofmeasure,
          storagelocation,
          posting_ind,
          matdoc303,
          doc_quan303,
          plant
        FROM zdt_grn__item
        WHERE dmsrefno = @<ls_key>-ebeln
        INTO TABLE @DATA(lt_items).

      LOOP AT lt_items INTO DATA(ls_item).

        " Association link: head key → item key
        APPEND VALUE #(
          source-ebeln = <ls_key>-ebeln
          target-ebeln = ls_item-dmsrefno
          target-ebelp = ls_item-itemnumber
          target-doc_count = ls_item-doc_count
        ) TO association_links.

        " Full result if requested
        IF result_requested = abap_true.
          APPEND VALUE #(
            ebeln           = ls_item-dmsrefno
            ebelp           = ls_item-itemnumber
            doc_count       = ls_item-doc_count
            material        = ls_item-material
            quantity        = ls_item-quantity
            unitofmeasure   = ls_item-unitofmeasure
            storagelocation = ls_item-storagelocation
            posting_ind     = ls_item-posting_ind
            matdoc_303      = ls_item-matdoc303
            doc_quan303     = 0
            plant           = ls_item-plant
          ) TO result.
        ENDIF.

      ENDLOOP.

    ENDLOOP.

  ENDMETHOD.



ENDCLASS.

CLASS lhc_ZI_GATE_ITEM DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR zi_gate_item RESULT result.

    METHODS cretgate FOR MODIFY
      IMPORTING keys FOR ACTION zi_gate_item~cretgate RESULT result.

    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION    " ✅ ADD THIS
      IMPORTING keys REQUEST requested_authorizations FOR zi_gate_item RESULT result.

    METHODS update FOR MODIFY
      IMPORTING entities FOR UPDATE zi_gate_item.

    METHODS read FOR READ
      IMPORTING keys FOR READ zi_gate_item RESULT result.

    METHODS rba_Head FOR READ
      IMPORTING keys_rba FOR READ zi_gate_item\_Head FULL result_requested RESULT result LINK association_links.

ENDCLASS.

CLASS lhc_ZI_GATE_ITEM IMPLEMENTATION.

  METHOD get_instance_features.

      LOOP AT keys INTO DATA(ls_key).
      APPEND VALUE #(
        %key                       = ls_key-%key
        %features-%action-cretgate = if_abap_behv=>fc-o-enabled
      ) TO result.
    ENDLOOP.
    LOOP AT keys INTO DATA(lss_key).

      " Read material for this item from DB
      SELECT SINGLE material
        FROM zdt_grn__item
        WHERE dmsrefno   = @lss_key-ebeln
          AND itemnumber = @lss_key-ebelp
        INTO @DATA(lv_material).

      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.


      SELECT SINGLE IsBatchManagementRequired
        FROM I_Product
        WHERE Product = @lv_material
        INTO @DATA(lv_batch_req).

      IF sy-subrc = 0 AND lv_batch_req = abap_true.
        " Batch field → EDITABLE
        APPEND VALUE #(
          %key              = lss_key-%key
          %field-batch      = if_abap_behv=>fc-f-unrestricted
        ) TO result.
      ELSE.
        " Batch field → READ-ONLY
        APPEND VALUE #(
          %key              = lss_key-%key
          %field-batch      = if_abap_behv=>fc-f-read_only
        ) TO result.
      ENDIF.

    ENDLOOP.

*  LOOP AT keys INTO DATA(ls_key).
*
*    SELECT SINGLE material, batch
*      FROM zdt_grn__item
*      WHERE dmsrefno   = @ls_key-ebeln
*        AND itemnumber = @ls_key-ebelp
*        AND doc_count  = @ls_key-doc_count
*      INTO @DATA(ls_db).
*
*    DATA(lv_batch_req) = abap_false.
*    IF sy-subrc = 0.
*      SELECT SINGLE IsBatchManagementRequired
*        FROM I_Product
*        WHERE Product = @ls_db-material
*        INTO @lv_batch_req.
*    ENDIF.
*
*    APPEND VALUE #(
*      %key                       = ls_key-%key
*      %features-%action-cretgate = if_abap_behv=>fc-o-enabled
*      %field-batch               = COND #(
*                                     WHEN lv_batch_req = abap_true AND ls_db-batch IS INITIAL
*                                     THEN if_abap_behv=>fc-f-unrestricted
*                                     ELSE if_abap_behv=>fc-f-read_only )
*    ) TO result.
*
*  ENDLOOP.

  ENDMETHOD.

  METHOD get_instance_authorizations.
  ENDMETHOD.

  METHOD update.

*    DATA: lv_open_qty TYPE menge_d,
*          lv_inv_qty  TYPE menge_d,
*          lv_new_qty  TYPE menge_d.
*
*    LOOP AT entities INTO DATA(ls_entity).
*
*
*      SELECT SINGLE quantity, doc_quan303, batch
*        FROM zdt_grn__item
*        WHERE dmsrefno   = @ls_entity-ebeln
*          AND itemnumber = @ls_entity-ebelp
*        INTO (@DATA(lv_cur_qty), @DATA(lv_prev_disp), @DATA(lv_cur_batch)).
*
*      IF sy-subrc <> 0.
*        APPEND VALUE #( %key = ls_entity-%key ) TO failed-zi_gate_item.
*        APPEND VALUE #(
*          %key = ls_entity-%key
*          %msg = new_message_with_text(
*                   severity = if_abap_behv_message=>severity-error
*                   text     = 'Item record not found' )
*        ) TO reported-zi_gate_item.
*        CONTINUE.
*      ENDIF.
*
*      lv_open_qty = lv_cur_qty + lv_prev_disp.   " true requested qty before any earlier save
*      "-- Validation: invoice qty must not exceed open qty --------------
*      IF ls_entity-%control-doc_quan303 = if_abap_behv=>mk-on.
*        lv_inv_qty = ls_entity-doc_quan303.
*      ELSE.
*        lv_inv_qty = lv_prev_disp.
*      ENDIF.
*
*      DATA(lv_batch) = lv_cur_batch.
*      IF ls_entity-%control-batch = if_abap_behv=>mk-on.
*        lv_batch = ls_entity-batch.
*      ENDIF.
*      IF lv_inv_qty > lv_open_qty.
*        APPEND VALUE #( %key = ls_entity-%key ) TO failed-zi_gate_item.
*        APPEND VALUE #(
*          %key = ls_entity-%key
*          %msg = new_message_with_text(
*                   severity = if_abap_behv_message=>severity-error
*                   text     = 'Invoice Qty cannot exceed Open Qty' )
*        ) TO reported-zi_gate_item.
*        CONTINUE.
*      ENDIF.
*
*      lv_new_qty = lv_open_qty - lv_inv_qty.
*
*      "-- Write updated quantities directly to DB -----------------------
**      UPDATE zdt_grn__item
**        SET quantity    = @lv_new_qty,
**            doc_quan303 = @lv_inv_qty
**        WHERE dmsrefno   = @ls_entity-ebeln
**          AND itemnumber = @ls_entity-ebelp.
*      UPDATE zdt_grn__item
*        SET quantity    = @lv_new_qty,
*            doc_quan303 = @lv_inv_qty,
**            batch       = @ls_entity-batch
*            batch       = @lv_batch
*        WHERE dmsrefno   = @ls_entity-ebeln
*          AND itemnumber = @ls_entity-ebelp.
*
*
*      IF sy-subrc <> 0.   " ← check HERE, immediately after item update
*        APPEND VALUE #( %key = ls_entity-%key ) TO failed-zi_gate_item.
*        APPEND VALUE #(
*  %key = ls_entity-%key
*  %msg = new_message_with_text(
*           severity = if_abap_behv_message=>severity-error
*           text     = 'Database update failed for item' )
*) TO reported-zi_gate_item.
*        CONTINUE.
*      ENDIF.
*      READ ENTITIES OF zi_gate_head
*ENTITY zi_gate_item
*FROM VALUE #(
*  (
*    ebeln = ls_entity-ebeln
*    ebelp = ls_entity-ebelp
*  )
*)
*RESULT DATA(lt_result).
*
*      "Then proceed with posting indicator logic...
*
*
*
**   New Changes For Posting Indicator Start
*
*      DATA: lv_all_n TYPE abap_bool VALUE abap_true,
*            lv_all_f TYPE abap_bool VALUE abap_true,
*            lv_post  TYPE c LENGTH 1.
*
*      SELECT *
*        FROM zdt_grn__item
*        WHERE dmsrefno = @ls_entity-ebeln
*        INTO TABLE @DATA(lt_data).
*
*      LOOP AT lt_data INTO DATA(ls_data).
*
*        "If any item has invoice qty entered → not all-N
*        IF ls_data-doc_quan303 IS NOT INITIAL.
*          lv_all_n = abap_false.
*        ENDIF.
*
*        "If any item still has remaining open qty → not all-F
*        "After UPDATE: quantity holds the REMAINING open qty
*        "Fully invoiced means remaining qty = 0 AND some invoice qty was posted
*        IF ls_data-quantity <> 0." OR ls_data-doc_quan303 IS INITIAL.
*          lv_all_f = abap_false.
*        ENDIF.
*
*      ENDLOOP.
*
**      IF lv_all_n = abap_true.
**        lv_post = 'N'.
***        ENDIF.
**      ELSEIF lv_all_f = abap_true.
**        lv_post = 'F'.
**      ELSE.
**        lv_post = 'P'.
**      ENDIF.
**      UPDATE zdt_grn__header
**      SET postingind   = @lv_post
**      WHERE dmsrefno = @ls_entity-ebeln.
*
*
*
**   New Changes For Posting Indicator End
*
*
*      IF sy-subrc <> 0.
*        APPEND VALUE #( %key = ls_entity-%key ) TO failed-zi_gate_item.
*        APPEND VALUE #(
*          %key = ls_entity-%key
*          %msg = new_message_with_text(
*                   severity = if_abap_behv_message=>severity-error
*                   text     = 'Database update failed for item' )
*        ) TO reported-zi_gate_item.
*        CONTINUE.
*      ENDIF.
*
*
*      APPEND VALUE #(
*        %key = ls_entity-%key
*      ) TO mapped-zi_gate_item.
*
*
*      "-- Success toast message -----------------------------------------
*      APPEND VALUE #(
*        %key = ls_entity-%key
*        %msg = new_message_with_text(
*                 severity = if_abap_behv_message=>severity-success
*                 text     = 'Quantity updated successfully' )
*      ) TO reported-zi_gate_item.
*
*    ENDLOOP.


**********************************************************************
**********************************************************************

CONSTANTS lc_issuing_plant TYPE werks_d VALUE '18AA'.

    DATA: lv_open_qty TYPE menge_d,
          lv_inv_qty  TYPE menge_d,
          lv_new_qty  TYPE menge_d.

    LOOP AT entities INTO DATA(ls_entity).

      SELECT SINGLE quantity, doc_quan303, batch, material
        FROM zdt_grn__item
        WHERE dmsrefno   = @ls_entity-ebeln
          AND itemnumber = @ls_entity-ebelp
        INTO ( @DATA(lv_cur_qty), @DATA(lv_prev_disp),
               @DATA(lv_cur_batch), @DATA(lv_material) ).

      IF sy-subrc <> 0.
        APPEND VALUE #( %key = ls_entity-%key ) TO failed-zi_gate_item.
        APPEND VALUE #(
          %key = ls_entity-%key
          %msg = new_message_with_text(
                   severity = if_abap_behv_message=>severity-error
                   text     = 'Item record not found' )
        ) TO reported-zi_gate_item.
        CONTINUE.
      ENDIF.

      DATA(lv_batch) = ls_entity-batch.
      IF ls_entity-%control-batch = if_abap_behv=>mk-on.
        lv_batch = to_upper( ls_entity-batch ).
      ENDIF.

      IF ls_entity-%control-batch = if_abap_behv=>mk-on AND lv_batch IS NOT INITIAL.

        SELECT SINGLE @abap_true
          FROM I_Batch
          WHERE Material              = @lv_material
            AND Plant = @lc_issuing_plant
            AND Batch                 = @lv_batch
          INTO @DATA(lv_batch_ok).

        IF sy-subrc <> 0.
          APPEND VALUE #( %key = ls_entity-%key ) TO failed-zi_gate_item.
          APPEND VALUE #(
            %key           = ls_entity-%key
            %element-batch = if_abap_behv=>mk-on
            %msg           = new_message_with_text(
                               severity = if_abap_behv_message=>severity-error
                               text     = |Batch { lv_batch } is not valid for material { lv_material }| )
          ) TO reported-zi_gate_item.
          CONTINUE.
        ENDIF.
      ENDIF.

      lv_open_qty = lv_cur_qty + lv_prev_disp.

      IF ls_entity-%control-doc_quan303 = if_abap_behv=>mk-on.
        lv_inv_qty = ls_entity-doc_quan303.
      ELSE.
        lv_inv_qty = lv_prev_disp.
      ENDIF.

      IF lv_inv_qty > lv_open_qty.
        APPEND VALUE #( %key = ls_entity-%key ) TO failed-zi_gate_item.
        APPEND VALUE #(
          %key = ls_entity-%key
          %msg = new_message_with_text(
                   severity = if_abap_behv_message=>severity-error
                   text     = 'Dispatch Qty cannot exceed Requested Qty' )
        ) TO reported-zi_gate_item.
        CONTINUE.
      ENDIF.

      lv_new_qty = lv_open_qty - lv_inv_qty.

      UPDATE zdt_grn__item
        SET quantity    = @lv_new_qty,
            doc_quan303 = @lv_inv_qty,
            batch       = @lv_batch
        WHERE dmsrefno   = @ls_entity-ebeln
          AND itemnumber = @ls_entity-ebelp.

      IF sy-subrc <> 0.
        APPEND VALUE #( %key = ls_entity-%key ) TO failed-zi_gate_item.
        APPEND VALUE #(
          %key = ls_entity-%key
          %msg = new_message_with_text(
                   severity = if_abap_behv_message=>severity-error
                   text     = 'Database update failed for item' )
        ) TO reported-zi_gate_item.
        CONTINUE.
      ENDIF.

      APPEND VALUE #( %key = ls_entity-%key ) TO mapped-zi_gate_item.

      APPEND VALUE #(
        %key = ls_entity-%key
        %msg = new_message_with_text(
                 severity = if_abap_behv_message=>severity-success
                 text     = 'Quantity updated successfully' )
      ) TO reported-zi_gate_item.

    ENDLOOP.



  ENDMETHOD.

  METHOD read.

    LOOP AT keys INTO DATA(ls_key).

      SELECT SINGLE
          dmsrefno,
          itemnumber,
          doc_count,
          material,
          quantity,
          unitofmeasure,
          storagelocation,
          posting_ind,
          matdoc303,
          doc_quan303,
          plant

        FROM zdt_grn__item
        WHERE dmsrefno   = @ls_key-ebeln
          AND itemnumber = @ls_key-ebelp

        INTO @DATA(ls_db).

      IF sy-subrc = 0.

        "================================================================
        " Re-compute open qty fresh from DB at read time
        " Same logic as update method — ensures UI always sees latest
        "================================================================
        DATA(lv_fresh_open_qty) = ls_db-quantity.  " fallback

        SELECT SINGLE quantity
          FROM zdt_grn__item
          WHERE dmsrefno   = @ls_key-ebeln
            AND itemnumber = @ls_key-ebelp

          INTO @lv_fresh_open_qty.

        APPEND VALUE #(
          ebeln           = ls_db-dmsrefno
          ebelp           = ls_db-itemnumber
          doc_count       = ls_db-doc_count
          material        = ls_db-material
          quantity        = lv_fresh_open_qty    " ← fresh recomputed value
          unitofmeasure   = ls_db-unitofmeasure
          storagelocation = ls_db-storagelocation
          posting_ind     = ls_db-posting_ind
          matdoc_303       = ls_db-matdoc303
          doc_quan303     = '0'
          plant           = ls_db-plant
        ) TO result.

      ELSE.
        APPEND VALUE #( %key = ls_key-%key ) TO failed-zi_gate_item.
        APPEND VALUE #(
          %key = ls_key-%key
          %msg = new_message_with_text(
                   severity = if_abap_behv_message=>severity-error
                   text     = 'Record not found during read' )
        ) TO reported-zi_gate_item.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD rba_Head.
  ENDMETHOD.



  METHOD cretgate.

    DATA: lo_http_client  TYPE REF TO if_web_http_client,
          lo_request      TYPE REF TO if_web_http_request,
          lo_response     TYPE REF TO if_web_http_response,
          lv_csrf_token   TYPE string,
          lv_json_body    TYPE string,
          lv_response_str TYPE string,
          lv_status_code  TYPE i,
          lv_date_str     TYPE string,
          lv_auth         TYPE string,
          lv_items_json   TYPE string.

    DATA: ls_item TYPE zdt_grn__item,
          ls_head TYPE zdt_grn__header.

    " ----------------------------------------------------------------
    " Build auth once
    " KEEP YOUR EXISTING lv_plain LINE (placeholder below)
    " ----------------------------------------------------------------
    DATA lv_plain TYPE string.
    lv_plain = 'API_USER:dWL}(2zq)8}Ui2jT/$cQSxlYz7ehk+Sf3R\arl+%'.
    DATA(lv_xstring) = cl_abap_conv_codepage=>create_out( )->convert( source = lv_plain ).
    DATA(lv_auth2)   = cl_web_http_utility=>encode_x_base64( lv_xstring ).

    " ----------------------------------------------------------------
    " Build date once
    " ----------------------------------------------------------------
    DATA(lv_today) = cl_abap_context_info=>get_system_date( ).
    lv_date_str = |{ lv_today(4) }-{ lv_today+4(2) }-{ lv_today+6(2) }T00:00:00|.

    " ----------------------------------------------------------------
    " Read header once (from first key)
    " ----------------------------------------------------------------
    READ TABLE keys INDEX 1 ASSIGNING FIELD-SYMBOL(<ls_first>).
    IF sy-subrc <> 0. RETURN. ENDIF.

    SELECT SINGLE * FROM zdt_grn__header
      WHERE dmsrefno = @<ls_first>-ebeln
      INTO @ls_head.

    IF sy-subrc <> 0.
      LOOP AT keys ASSIGNING FIELD-SYMBOL(<ls_kh>).
        APPEND VALUE #( %key = <ls_kh>-%key ) TO failed-zi_gate_item.
        APPEND VALUE #(
          %key = <ls_kh>-%key
          %msg = new_message_with_text(
                   severity = if_abap_behv_message=>severity-error
                   text     = 'Header record not found' )
        ) TO reported-zi_gate_item.
      ENDLOOP.
      RETURN.
    ENDIF.
    " ================= any selected row with dispatch qty 0? =================

SELECT dmsrefno, itemnumber, doc_count, quantity, doc_quan303
  FROM zdt_grn__item
  FOR ALL ENTRIES IN @keys
  WHERE dmsrefno   = @keys-ebeln
    AND itemnumber = @keys-ebelp
    AND doc_count  = @keys-doc_count
  INTO TABLE @DATA(lt_sel).

IF line_exists( lt_sel[ doc_quan303 = 0 ] ).

  LOOP AT lt_sel ASSIGNING FIELD-SYMBOL(<s>).
    DATA(lv_back) = <s>-quantity + <s>-doc_quan303.   " requested + dispatch

    UPDATE zdt_grn__item
       SET quantity    = @lv_back,
           doc_quan303 = 0
     WHERE dmsrefno   = @<s>-dmsrefno
       AND itemnumber = @<s>-itemnumber
       AND doc_count  = @<s>-doc_count.
  ENDLOOP.

SELECT SINGLE postingind
    FROM zdt_grn__header
    WHERE dmsrefno = @ls_head-dmsrefno
    INTO @DATA(lv_ind_zero).

  IF sy-subrc = 0.
    UPDATE zdt_grn__header
       SET postingind = @lv_ind_zero
     WHERE dmsrefno = @ls_head-dmsrefno.
  ENDIF.
APPEND VALUE #( %key = keys[ 1 ]-%key
                %msg = new_message_with_text(
                            severity = if_abap_behv_message=>severity-success
                         text     = |Dispatch Qty cannot be zero| ) )
       TO reported-zi_gate_item.

  RETURN.   " nothing is posted
ENDIF.


    " ----------------------------------------------------------------
    " Collect valid items — build items JSON for ONE batch POST
    " ----------------------------------------------------------------
    DATA lt_valid_items TYPE TABLE OF zdt_grn__item.  " store valid items for DMS loop later
    DATA lv_first_item  TYPE abap_bool VALUE abap_true.

    LOOP AT keys ASSIGNING FIELD-SYMBOL(<ls_key>).

      SELECT SINGLE *
        FROM zdt_grn__item
        WHERE dmsrefno   = @<ls_key>-ebeln
          AND itemnumber = @<ls_key>-ebelp
          AND doc_count  = @<ls_key>-doc_count
        INTO @ls_item.

      IF sy-subrc <> 0.
        APPEND VALUE #( %key = <ls_key>-%key ) TO failed-zi_gate_item.
        APPEND VALUE #(
          %key = <ls_key>-%key
          %msg = new_message_with_text(
                   severity = if_abap_behv_message=>severity-error
                   text     = 'Item record not found' )
        ) TO reported-zi_gate_item.
        CONTINUE.
      ENDIF.

      IF ls_item-doc_quan303 = 0 OR ls_item-doc_quan303 IS INITIAL.
        APPEND VALUE #( %key = <ls_key>-%key ) TO failed-zi_gate_item.
        APPEND VALUE #(
          %key = <ls_key>-%key
          %msg = new_message_with_text(
                   severity = if_abap_behv_message=>severity-success
                   text     = |Item { ls_item-itemnumber }: Dispatch Qty cannot be zero| )
        ) TO reported-zi_gate_item.
        CONTINUE.
        EXIT.
      ENDIF.

      " Add comma separator between items
      IF lv_first_item = abap_false.
        lv_items_json = lv_items_json && |,|.
      ENDIF.
      lv_first_item = abap_false.

      " Append this item to the JSON array
      lv_items_json = lv_items_json &&
        |\{| &&
          |"Material":"{ ls_item-material }",| &&
          |"Plant":"18AA",| &&
          |"StorageLocation":"181A",| &&
          |"QuantityInEntryUnit":"{ ls_item-doc_quan303 }",| &&
          |"GoodsMovementType":"303",| &&
          |"IssuingOrReceivingStorageLoc":"{ ls_item-storagelocation }",| &&
          |"Batch":"{ ls_item-batch }",| &&
          |"IssuingOrReceivingPlant":"{ ls_item-plant }"| &&
        |\}|.

      " Keep this item in valid list for DMS calls later
      APPEND ls_item TO lt_valid_items.

    ENDLOOP.

    " If no valid items remain after validation, stop
    IF lv_items_json IS INITIAL.
      RETURN.
    ENDIF.

    " ----------------------------------------------------------------
    " Build ONE JSON body with ALL valid items
    " ----------------------------------------------------------------
    lv_json_body = |\{| &&
      |"DocumentDate":"{ lv_date_str }",| &&
      |"PostingDate":"{ lv_date_str }",| &&
      |"MaterialDocumentHeaderText":"{ ls_head-dmsrefno }",| &&
      |"GoodsMovementCode":"04",| &&
      |"to_MaterialDocumentItem":[{ lv_items_json }]| &&
    |\}|.

    " ----------------------------------------------------------------
    " Create ONE HTTP client
    " ----------------------------------------------------------------
    TRY.
        DATA(lv_url) = |https://my418361-api.s4hana.cloud.sap/sap/opu/odata/sap/API_MATERIAL_DOCUMENT_SRV/A_MaterialDocumentHeader|.
        DATA(lo_dest) = cl_http_destination_provider=>create_by_url( lv_url ).
        lo_http_client = cl_web_http_client_manager=>create_by_http_destination( lo_dest ).
      CATCH cx_http_dest_provider_error INTO DATA(lx_dest).
        LOOP AT keys ASSIGNING FIELD-SYMBOL(<ls_kd>).
          APPEND VALUE #( %key = <ls_kd>-%key ) TO failed-zi_gate_item.
          APPEND VALUE #(
            %key = <ls_kd>-%key
            %msg = new_message_with_text(
                     severity = if_abap_behv_message=>severity-error
                     text     = |Destination error: { lx_dest->get_text( ) }| )
          ) TO reported-zi_gate_item.
        ENDLOOP.
        RETURN.
    ENDTRY.

    " ----------------------------------------------------------------
    " ONE CSRF fetch
    " ----------------------------------------------------------------
    TRY.
        lo_request = lo_http_client->get_http_request( ).
        lo_request->set_header_field( i_name = 'Authorization' i_value = |Basic { lv_auth2 }| ).
        lo_request->set_header_field( i_name = 'x-csrf-token'  i_value = 'Fetch' ).
        lo_request->set_header_field( i_name = 'Accept'        i_value = 'application/json' ).
        lo_response   = lo_http_client->execute( if_web_http_client=>get ).
        lv_csrf_token = lo_response->get_header_field( 'x-csrf-token' ).
      CATCH cx_web_http_client_error INTO DATA(lx_get).
        lo_http_client->close( ).
        LOOP AT keys ASSIGNING FIELD-SYMBOL(<ls_kg>).
          APPEND VALUE #( %key = <ls_kg>-%key ) TO failed-zi_gate_item.
          APPEND VALUE #(
            %key = <ls_kg>-%key
            %msg = new_message_with_text(
                     severity = if_abap_behv_message=>severity-error
                     text     = |CSRF GET failed: { lx_get->get_text( ) }| )
          ) TO reported-zi_gate_item.
        ENDLOOP.
        RETURN.
    ENDTRY.

    " ----------------------------------------------------------------
    " ONE POST
    " ----------------------------------------------------------------
    TRY.
        lo_request = lo_http_client->get_http_request( ).
        lo_request->set_header_fields( VALUE #(
          ( name = 'Authorization' value = |Basic { lv_auth2 }| )
          ( name = 'x-csrf-token'  value = lv_csrf_token )
          ( name = 'Content-Type'  value = 'application/json' )
          ( name = 'Accept'        value = 'application/json' )
        ) ).
        lo_request->set_text( lv_json_body ).
        lo_response     = lo_http_client->execute( if_web_http_client=>post ).
        lv_status_code  = lo_response->get_status( )-code.
        lv_response_str = lo_response->get_text( ).
        lo_http_client->close( ).
      CATCH cx_web_http_client_error INTO DATA(lx_post).
        lo_http_client->close( ).
        LOOP AT keys ASSIGNING FIELD-SYMBOL(<ls_kp>).
          APPEND VALUE #( %key = <ls_kp>-%key ) TO failed-zi_gate_item.
          APPEND VALUE #(
            %key = <ls_kp>-%key
            %msg = new_message_with_text(
                     severity = if_abap_behv_message=>severity-error
                     text     = |POST failed: { lx_post->get_text( ) }| )
          ) TO reported-zi_gate_item.
        ENDLOOP.
        RETURN.
    ENDTRY.

    " ----------------------------------------------------------------
    " Parse response
    " ----------------------------------------------------------------
    TYPES: BEGIN OF ty_msg_inner,
             lang  TYPE string,
             value TYPE string,
           END OF ty_msg_inner.
    TYPES: BEGIN OF ty_error_body,
             code    TYPE string,
             message TYPE ty_msg_inner,
           END OF ty_error_body.
    TYPES: BEGIN OF ty_error_wrapper,
             error TYPE ty_error_body,
           END OF ty_error_wrapper.
    TYPES: BEGIN OF ty_d,
             MaterialDocumentYear TYPE string,
             MaterialDocument     TYPE string,
           END OF ty_d.
    TYPES: BEGIN OF ty_response,
             d TYPE ty_d,
           END OF ty_response.

    DATA: ls_err_resp  TYPE ty_error_wrapper,
          lv_error_msg TYPE string,
          ls_success   TYPE ty_response,
          lv_matdoc    TYPE string.


    IF lv_status_code = 201.

      " Parse mat doc number
      TRY.
          /ui2/cl_json=>deserialize(
            EXPORTING json = lv_response_str
            CHANGING  data = ls_success ).
          lv_matdoc = ls_success-d-MaterialDocument.
        CATCH cx_root.
          CLEAR lv_matdoc.
      ENDTRY.

      " ----------------------------------------------------------------
      " DMS call PER valid item — all using the SAME mat doc number
      " ----------------------------------------------------------------
*    LOOP AT lt_valid_items INTO DATA(ls_valid_item).
*      zcl_grn_dms_api=>post_grn(
*        iv_matdoc = lv_matdoc
*        iv_dmsref = ls_head-dmsrefno
*        iv_itemno = ls_valid_item-itemnumber ).
*    ENDLOOP.

      zcl_grn_dms_api=>post_grn(
      iv_matdoc = lv_matdoc
      iv_dmsref = ls_head-dmsrefno
      it_items  = lt_valid_items ).

*   IF lv_status_code = 201.
*  LOOP AT lt_valid_items INTO DATA(ls_valid_item).
*      UPDATE zdt_grn__item
*        SET doc_quan303 = '0',
*            batch       = '0'
*        WHERE dmsrefno   = @ls_head-dmsrefno
*          AND itemnumber = @ls_valid_item-itemnumber.
*    ENDLOOP.
*    ENDIF.
      IF lv_status_code = 201.

        " 1) POSTED rows: requested qty was already reduced on Save,
        "    so only clear dispatch qty and batch
        LOOP AT lt_valid_items INTO DATA(ls_valid_item).
          UPDATE zdt_grn__item
            SET doc_quan303 = '0',
                batch       = ''
            WHERE dmsrefno   = @ls_head-dmsrefno
              AND itemnumber = @ls_valid_item-itemnumber
              AND doc_count  = @ls_valid_item-doc_count.
        ENDLOOP.

        " 2) NOT-POSTED rows: reverse the Save-time subtraction
        SELECT *
          FROM zdt_grn__item
          WHERE dmsrefno = @ls_head-dmsrefno
          INTO TABLE @DATA(lt_all_items).

        LOOP AT lt_all_items INTO DATA(ls_all).

          " skip rows that were just posted
          READ TABLE lt_valid_items TRANSPORTING NO FIELDS
            WITH KEY itemnumber = ls_all-itemnumber
                     doc_count  = ls_all-doc_count.
          IF sy-subrc = 0.
            CONTINUE.
          ENDIF.

          " nothing to reverse if no dispatch qty is held on this row
          IF ls_all-doc_quan303 IS INITIAL.
            CONTINUE.
          ENDIF.

          DATA(lv_restored) = ls_all-quantity + ls_all-doc_quan303.

          UPDATE zdt_grn__item
            SET quantity    = @lv_restored,   " add dispatch qty back to requested qty
                doc_quan303 = '0',            " dispatch qty back to 0
                batch       = ''
            WHERE dmsrefno   = @ls_all-dmsrefno
              AND itemnumber = @ls_all-itemnumber
              AND doc_count  = @ls_all-doc_count.
        ENDLOOP.

      ENDIF.
      " Report success to ALL keys
      LOOP AT keys ASSIGNING FIELD-SYMBOL(<ls_kr>).
        APPEND VALUE #(
          %key   = <ls_kr>-%key
          %param = CORRESPONDING #( ls_item )    " last ls_item; adjust if %param needs specific data
        ) TO result.
        APPEND VALUE #(
          %key = <ls_kr>-%key
          %msg = new_message_with_text(
                   severity = if_abap_behv_message=>severity-success
                   text     = |Material document { lv_matdoc } created and posted to DMS| )
        ) TO reported-zi_gate_item.
      ENDLOOP.
            SELECT SINGLE SUM( quantity )
        FROM zdt_grn__item
        WHERE dmsrefno = @ls_head-dmsrefno
        INTO @DATA(lv_remaining_qty).

      IF lv_remaining_qty > 0.
        UPDATE zdt_grn__header
           SET postingind = 'P'
         WHERE dmsrefno = @ls_head-dmsrefno.
      ELSE.
        UPDATE zdt_grn__header
           SET postingind = 'F'
         WHERE dmsrefno = @ls_head-dmsrefno.
      ENDIF.


    ELSE.

SELECT dmsrefno, itemnumber, doc_count, quantity, doc_quan303
  FROM zdt_grn__item
  FOR ALL ENTRIES IN @keys
  WHERE dmsrefno   = @keys-ebeln
    AND itemnumber = @keys-ebelp
    AND doc_count  = @keys-doc_count
  INTO TABLE @DATA(lt_sell).

  LOOP AT lt_sell ASSIGNING FIELD-SYMBOL(<fs>).
    DATA(lv_back1) = <fs>-quantity + <fs>-doc_quan303.   " requested + dispatch

    UPDATE zdt_grn__item
       SET quantity    = @lv_back1,
           doc_quan303 = 0
     WHERE dmsrefno   = @<fs>-dmsrefno
       AND itemnumber = @<fs>-itemnumber
       AND doc_count  = @<fs>-doc_count.
  ENDLOOP.


      TRY.
          /ui2/cl_json=>deserialize(
            EXPORTING json = lv_response_str
            CHANGING  data = ls_err_resp ).
          lv_error_msg = ls_err_resp-error-message-value.
        CATCH cx_root.
          lv_error_msg = lv_response_str.
      ENDTRY.
      IF lv_error_msg IS INITIAL. lv_error_msg = lv_response_str. ENDIF.

*      LOOP AT keys ASSIGNING FIELD-SYMBOL(<ls_ke>).
       APPEND VALUE #( %key = keys[ 1 ]-%key
                %msg = new_message_with_text(
                            severity = if_abap_behv_message=>severity-success
                         text     = |Posting Failed: { lv_error_msg } | ) )
       TO reported-zi_gate_item.
         SELECT SINGLE postingind
         FROM zdt_grn__header
         WHERE dmsrefno = @ls_head-dmsrefno
         INTO @DATA(lv_ind_fail).

       IF sy-subrc = 0.
         UPDATE zdt_grn__header
            SET postingind = @lv_ind_fail
          WHERE dmsrefno = @ls_head-dmsrefno.
       ENDIF.

*      ENDLOOP.

    ENDIF.



  ENDMETHOD.



*  METHOD cretgate.
*
*    DATA: lo_http_client  TYPE REF TO if_web_http_client,
*          lo_request      TYPE REF TO if_web_http_request,
*          lo_response     TYPE REF TO if_web_http_response,
*          lv_csrf_token   TYPE string,
*          lv_json_body    TYPE string,
*          lv_response_str TYPE string,
*          lv_status_code  TYPE i,
*          lv_date_str     TYPE string,
*          lv_auth         TYPE string,
*          lv_items_json   TYPE string.
*
*    DATA: ls_item TYPE zdt_grn__item,
*          ls_head TYPE zdt_grn__header.
*
*    " ----------------------------------------------------------------
*    " Build auth once
*    " ----------------------------------------------------------------
*    DATA lv_plain TYPE string.
*    lv_plain = 'API_USER:dWL}(2zq)8}Ui2jT/$cQSxlYz7ehk+Sf3R\arl+%'.
*    DATA(lv_xstring) = cl_abap_conv_codepage=>create_out( )->convert( source = lv_plain ).
*    DATA(lv_auth2)   = cl_web_http_utility=>encode_x_base64( lv_xstring ).
*
*    " ----------------------------------------------------------------
*    " Build date once
*    " ----------------------------------------------------------------
*    DATA(lv_today) = cl_abap_context_info=>get_system_date( ).
*    lv_date_str = |{ lv_today(4) }-{ lv_today+4(2) }-{ lv_today+6(2) }T00:00:00|.
*
*    " ----------------------------------------------------------------
*    " Read header once (from first key)
*    " ----------------------------------------------------------------
*    READ TABLE keys INDEX 1 ASSIGNING FIELD-SYMBOL(<ls_first>).
*    IF sy-subrc <> 0. RETURN. ENDIF.
*
*    SELECT SINGLE * FROM zdt_grn__header
*      WHERE dmsrefno = @<ls_first>-ebeln
*      INTO @ls_head.
*
*    IF sy-subrc <> 0.
*      LOOP AT keys ASSIGNING FIELD-SYMBOL(<ls_kh>).
*        APPEND VALUE #( %key = <ls_kh>-%key ) TO failed-zi_gate_item.
*        APPEND VALUE #(
*          %key = <ls_kh>-%key
*          %msg = new_message_with_text(
*                   severity = if_abap_behv_message=>severity-error
*                   text     = 'Header record not found' )
*        ) TO reported-zi_gate_item.
*      ENDLOOP.
*      RETURN.
*    ENDIF.
*    " ================= any selected row with dispatch qty 0? =================
*
*SELECT dmsrefno, itemnumber, doc_count, quantity, doc_quan303
*  FROM zdt_grn__item
*  FOR ALL ENTRIES IN @keys
*  WHERE dmsrefno   = @keys-ebeln
*    AND itemnumber = @keys-ebelp
*    AND doc_count  = @keys-doc_count
*  INTO TABLE @DATA(lt_sel).
*
**IF line_exists( lt_sel[ doc_quan303 = 0 ] ).
**
**  LOOP AT lt_sel ASSIGNING FIELD-SYMBOL(<s>).
**    DATA(lv_back) = <s>-quantity + <s>-doc_quan303.   " requested + dispatch
**
**    UPDATE zdt_grn__item
**       SET quantity    = @lv_back,
**           doc_quan303 = 0
**     WHERE dmsrefno   = @<s>-dmsrefno
**       AND itemnumber = @<s>-itemnumber
**       AND doc_count  = @<s>-doc_count.
**  ENDLOOP.
**
**APPEND VALUE #( %key = keys[ 1 ]-%key
**                %msg = new_message_with_text(
**                            severity = if_abap_behv_message=>severity-success
**                         text     = |Dispatch Qty cannot be zero| ) )
**       TO reported-zi_gate_item.
**
**  RETURN.   " nothing is posted
**ENDIF.
*IF line_exists( lt_sel[ doc_quan303 = 0 ] ).
*
*  LOOP AT lt_sel ASSIGNING FIELD-SYMBOL(<s>).
*    DATA(lv_back) = <s>-quantity + <s>-doc_quan303.   " requested + dispatch
*
*    UPDATE zdt_grn__item
*       SET quantity    = @lv_back,
*           doc_quan303 = 0
*     WHERE dmsrefno   = @<s>-dmsrefno
*       AND itemnumber = @<s>-itemnumber
*       AND doc_count  = @<s>-doc_count.
*  ENDLOOP.
*
*  " ---- Keep posting indicator as stored in the table ----
*  SELECT SINGLE postingind
*    FROM zdt_grn__header
*    WHERE dmsrefno = @ls_head-dmsrefno
*    INTO @DATA(lv_cur_ind).
*
*  IF sy-subrc = 0.
*    UPDATE zdt_grn__header
*       SET postingind = @lv_cur_ind
*     WHERE dmsrefno = @ls_head-dmsrefno.
*  ENDIF.
*  " If something was posted earlier, leave the existing P/F untouched.
*
*  APPEND VALUE #( %key = keys[ 1 ]-%key
*                  %msg = new_message_with_text(
*                           severity = if_abap_behv_message=>severity-success
*                           text     = |Dispatch Qty cannot be zero| ) )
*         TO reported-zi_gate_item.
*
*  RETURN.   " nothing is posted
*ENDIF.
*
*
*    " ----------------------------------------------------------------
*    " Collect valid items — build items JSON for ONE batch POST
*    " ----------------------------------------------------------------
*    DATA lt_valid_items TYPE TABLE OF zdt_grn__item.  " store valid items for DMS loop later
*    DATA lv_first_item  TYPE abap_bool VALUE abap_true.
*
*    LOOP AT keys ASSIGNING FIELD-SYMBOL(<ls_key>).
*
*      SELECT SINGLE *
*        FROM zdt_grn__item
*        WHERE dmsrefno   = @<ls_key>-ebeln
*          AND itemnumber = @<ls_key>-ebelp
*          AND doc_count  = @<ls_key>-doc_count
*        INTO @ls_item.
*
*      IF sy-subrc <> 0.
*        APPEND VALUE #( %key = <ls_key>-%key ) TO failed-zi_gate_item.
*        APPEND VALUE #(
*          %key = <ls_key>-%key
*          %msg = new_message_with_text(
*                   severity = if_abap_behv_message=>severity-error
*                   text     = 'Item record not found' )
*        ) TO reported-zi_gate_item.
*        CONTINUE.
*      ENDIF.
*
*      IF ls_item-doc_quan303 = 0 OR ls_item-doc_quan303 IS INITIAL.
*        APPEND VALUE #( %key = <ls_key>-%key ) TO failed-zi_gate_item.
*        APPEND VALUE #(
*          %key = <ls_key>-%key
*          %msg = new_message_with_text(
*                   severity = if_abap_behv_message=>severity-success
*                   text     = |Item { ls_item-itemnumber }: Dispatch Qty cannot be zero| )
*        ) TO reported-zi_gate_item.
*        CONTINUE.
*        EXIT.
*      ENDIF.
*
*      " Add comma separator between items
*      IF lv_first_item = abap_false.
*        lv_items_json = lv_items_json && |,|.
*      ENDIF.
*      lv_first_item = abap_false.
*
*      " Append this item to the JSON array
*      lv_items_json = lv_items_json &&
*        |\{| &&
*          |"Material":"{ ls_item-material }",| &&
*          |"Plant":"18AA",| &&
*          |"StorageLocation":"181A",| &&
*          |"QuantityInEntryUnit":"{ ls_item-doc_quan303 }",| &&
*          |"GoodsMovementType":"303",| &&
*          |"IssuingOrReceivingStorageLoc":"{ ls_item-storagelocation }",| &&
*          |"Batch":"{ ls_item-batch }",| &&
*          |"IssuingOrReceivingPlant":"{ ls_item-plant }"| &&
*        |\}|.
*
*      " Keep this item in valid list for DMS calls later
*      APPEND ls_item TO lt_valid_items.
*
*    ENDLOOP.
*
*    " If no valid items remain after validation, stop
*    IF lv_items_json IS INITIAL.
*      RETURN.
*    ENDIF.
*
*    " ----------------------------------------------------------------
*    " Build ONE JSON body with ALL valid items
*    " ----------------------------------------------------------------
*    lv_json_body = |\{| &&
*      |"DocumentDate":"{ lv_date_str }",| &&
*      |"PostingDate":"{ lv_date_str }",| &&
*      |"MaterialDocumentHeaderText":"{ ls_head-dmsrefno }",| &&
*      |"GoodsMovementCode":"04",| &&
*      |"to_MaterialDocumentItem":[{ lv_items_json }]| &&
*    |\}|.
*
*    " ----------------------------------------------------------------
*    " Create ONE HTTP client
*    " ----------------------------------------------------------------
*    TRY.
*        DATA(lv_url) = |https://my418361-api.s4hana.cloud.sap/sap/opu/odata/sap/API_MATERIAL_DOCUMENT_SRV/A_MaterialDocumentHeader|.
*        DATA(lo_dest) = cl_http_destination_provider=>create_by_url( lv_url ).
*        lo_http_client = cl_web_http_client_manager=>create_by_http_destination( lo_dest ).
*      CATCH cx_http_dest_provider_error INTO DATA(lx_dest).
*        LOOP AT keys ASSIGNING FIELD-SYMBOL(<ls_kd>).
*          APPEND VALUE #( %key = <ls_kd>-%key ) TO failed-zi_gate_item.
*          APPEND VALUE #(
*            %key = <ls_kd>-%key
*            %msg = new_message_with_text(
*                     severity = if_abap_behv_message=>severity-error
*                     text     = |Destination error: { lx_dest->get_text( ) }| )
*          ) TO reported-zi_gate_item.
*        ENDLOOP.
*        RETURN.
*    ENDTRY.
*
*    " ----------------------------------------------------------------
*    " ONE CSRF fetch
*    " ----------------------------------------------------------------
*    TRY.
*        lo_request = lo_http_client->get_http_request( ).
*        lo_request->set_header_field( i_name = 'Authorization' i_value = |Basic { lv_auth2 }| ).
*        lo_request->set_header_field( i_name = 'x-csrf-token'  i_value = 'Fetch' ).
*        lo_request->set_header_field( i_name = 'Accept'        i_value = 'application/json' ).
*        lo_response   = lo_http_client->execute( if_web_http_client=>get ).
*        lv_csrf_token = lo_response->get_header_field( 'x-csrf-token' ).
*      CATCH cx_web_http_client_error INTO DATA(lx_get).
*        lo_http_client->close( ).
*        LOOP AT keys ASSIGNING FIELD-SYMBOL(<ls_kg>).
*          APPEND VALUE #( %key = <ls_kg>-%key ) TO failed-zi_gate_item.
*          APPEND VALUE #(
*            %key = <ls_kg>-%key
*            %msg = new_message_with_text(
*                     severity = if_abap_behv_message=>severity-error
*                     text     = |CSRF GET failed: { lx_get->get_text( ) }| )
*          ) TO reported-zi_gate_item.
*        ENDLOOP.
*        RETURN.
*    ENDTRY.
*
*    " ----------------------------------------------------------------
*    " ONE POST
*    " ----------------------------------------------------------------
*    TRY.
*        lo_request = lo_http_client->get_http_request( ).
*        lo_request->set_header_fields( VALUE #(
*          ( name = 'Authorization' value = |Basic { lv_auth2 }| )
*          ( name = 'x-csrf-token'  value = lv_csrf_token )
*          ( name = 'Content-Type'  value = 'application/json' )
*          ( name = 'Accept'        value = 'application/json' )
*        ) ).
*        lo_request->set_text( lv_json_body ).
*        lo_response     = lo_http_client->execute( if_web_http_client=>post ).
*        lv_status_code  = lo_response->get_status( )-code.
*        lv_response_str = lo_response->get_text( ).
*        lo_http_client->close( ).
*      CATCH cx_web_http_client_error INTO DATA(lx_post).
*        lo_http_client->close( ).
*        LOOP AT keys ASSIGNING FIELD-SYMBOL(<ls_kp>).
*          APPEND VALUE #( %key = <ls_kp>-%key ) TO failed-zi_gate_item.
*          APPEND VALUE #(
*            %key = <ls_kp>-%key
*            %msg = new_message_with_text(
*                     severity = if_abap_behv_message=>severity-error
*                     text     = |POST failed: { lx_post->get_text( ) }| )
*          ) TO reported-zi_gate_item.
*        ENDLOOP.
*        RETURN.
*    ENDTRY.
*
*    " ----------------------------------------------------------------
*    " Parse response
*    " ----------------------------------------------------------------
*    TYPES: BEGIN OF ty_msg_inner,
*             lang  TYPE string,
*             value TYPE string,
*           END OF ty_msg_inner.
*    TYPES: BEGIN OF ty_error_body,
*             code    TYPE string,
*             message TYPE ty_msg_inner,
*           END OF ty_error_body.
*    TYPES: BEGIN OF ty_error_wrapper,
*             error TYPE ty_error_body,
*           END OF ty_error_wrapper.
*    TYPES: BEGIN OF ty_d,
*             MaterialDocumentYear TYPE string,
*             MaterialDocument     TYPE string,
*           END OF ty_d.
*    TYPES: BEGIN OF ty_response,
*             d TYPE ty_d,
*           END OF ty_response.
*
*    DATA: ls_err_resp  TYPE ty_error_wrapper,
*          lv_error_msg TYPE string,
*          ls_success   TYPE ty_response,
*          lv_matdoc    TYPE string.
*
*
*    IF lv_status_code = 201.
*
*      " Parse mat doc number
*      TRY.
*          /ui2/cl_json=>deserialize(
*            EXPORTING json = lv_response_str
*            CHANGING  data = ls_success ).
*          lv_matdoc = ls_success-d-MaterialDocument.
*        CATCH cx_root.
*          CLEAR lv_matdoc.
*      ENDTRY.
*
*      " ----------------------------------------------------------------
*      " DMS call PER valid item — all using the SAME mat doc number
*      " ----------------------------------------------------------------
**    LOOP AT lt_valid_items INTO DATA(ls_valid_item).
**      zcl_grn_dms_api=>post_grn(
**        iv_matdoc = lv_matdoc
**        iv_dmsref = ls_head-dmsrefno
**        iv_itemno = ls_valid_item-itemnumber ).
**    ENDLOOP.
*
*      zcl_grn_dms_api=>post_grn(
*      iv_matdoc = lv_matdoc
*      iv_dmsref = ls_head-dmsrefno
*      it_items  = lt_valid_items ).
*
**   IF lv_status_code = 201.
**  LOOP AT lt_valid_items INTO DATA(ls_valid_item).
**      UPDATE zdt_grn__item
**        SET doc_quan303 = '0',
**            batch       = '0'
**        WHERE dmsrefno   = @ls_head-dmsrefno
**          AND itemnumber = @ls_valid_item-itemnumber.
**    ENDLOOP.
**    ENDIF.
*      IF lv_status_code = 201.
*
*        " 1) POSTED rows: requested qty was already reduced on Save,
*        "    so only clear dispatch qty and batch
*        LOOP AT lt_valid_items INTO DATA(ls_valid_item).
*          UPDATE zdt_grn__item
*            SET doc_quan303 = '0',
*                batch       = ''
*            WHERE dmsrefno   = @ls_head-dmsrefno
*              AND itemnumber = @ls_valid_item-itemnumber
*              AND doc_count  = @ls_valid_item-doc_count.
*        ENDLOOP.
*
*        " 2) NOT-POSTED rows: reverse the Save-time subtraction
*        SELECT *
*          FROM zdt_grn__item
*          WHERE dmsrefno = @ls_head-dmsrefno
*          INTO TABLE @DATA(lt_all_items).
*
*        LOOP AT lt_all_items INTO DATA(ls_all).
*
*          " skip rows that were just posted
*          READ TABLE lt_valid_items TRANSPORTING NO FIELDS
*            WITH KEY itemnumber = ls_all-itemnumber
*                     doc_count  = ls_all-doc_count.
*          IF sy-subrc = 0.
*            CONTINUE.
*          ENDIF.
*
*          " nothing to reverse if no dispatch qty is held on this row
*          IF ls_all-doc_quan303 IS INITIAL.
*            CONTINUE.
*          ENDIF.
*
*          DATA(lv_restored) = ls_all-quantity + ls_all-doc_quan303.
*
*          UPDATE zdt_grn__item
*            SET quantity    = @lv_restored,   " add dispatch qty back to requested qty
*                doc_quan303 = '0',            " dispatch qty back to 0
*                batch       = ''
*            WHERE dmsrefno   = @ls_all-dmsrefno
*              AND itemnumber = @ls_all-itemnumber
*              AND doc_count  = @ls_all-doc_count.
*        ENDLOOP.
*
*      ENDIF.
*      " Report success to ALL keys
*      LOOP AT keys ASSIGNING FIELD-SYMBOL(<ls_kr>).
*        APPEND VALUE #(
*          %key   = <ls_kr>-%key
*          %param = CORRESPONDING #( ls_item )    " last ls_item; adjust if %param needs specific data
*        ) TO result.
*        APPEND VALUE #(
*          %key = <ls_kr>-%key
*          %msg = new_message_with_text(
*                   severity = if_abap_behv_message=>severity-success
*                   text     = |Material document { lv_matdoc } created and posted to DMS| )
*        ) TO reported-zi_gate_item.
*      ENDLOOP.
*
*      SELECT *
*          FROM zdt_grn__item
*          WHERE dmsrefno = @ls_head-dmsrefno
*          INTO TABLE @DATA(lt_data).
*
*
*      DATA: sum_req_quan TYPE f VALUE 0.
*      LOOP AT lt_data INTO DATA(ls_data).
*
*        DATA(req_quan)      = ls_data-quantity.
*        sum_req_quan  = sum_req_quan + req_quan.
*
*      ENDLOOP.
*
*      IF Sum_req_quan > 0.
*        DATA(lv_post) = 'P'.
*      ELSE.
*        lv_post = 'F'.
*      ENDIF.
*      UPDATE zdt_grn__header
*      SET postingind   = @lv_post
*      WHERE dmsrefno = @ls_head-dmsrefno.
*
*
*    ELSE.
*
*SELECT dmsrefno, itemnumber, doc_count, quantity, doc_quan303
*  FROM zdt_grn__item
*  FOR ALL ENTRIES IN @keys
*  WHERE dmsrefno   = @keys-ebeln
*    AND itemnumber = @keys-ebelp
*    AND doc_count  = @keys-doc_count
*  INTO TABLE @DATA(lt_sell).
*
*  LOOP AT lt_sell ASSIGNING FIELD-SYMBOL(<fs>).
*    DATA(lv_back1) = <fs>-quantity + <fs>-doc_quan303.   " requested + dispatch
*
*    UPDATE zdt_grn__item
*       SET quantity    = @lv_back1,
*           doc_quan303 = 0
*     WHERE dmsrefno   = @<fs>-dmsrefno
*       AND itemnumber = @<fs>-itemnumber
*       AND doc_count  = @<fs>-doc_count.
*  ENDLOOP.
*
*
*      TRY.
*          /ui2/cl_json=>deserialize(
*            EXPORTING json = lv_response_str
*            CHANGING  data = ls_err_resp ).
*          lv_error_msg = ls_err_resp-error-message-value.
*        CATCH cx_root.
*          lv_error_msg = lv_response_str.
*      ENDTRY.
*      IF lv_error_msg IS INITIAL. lv_error_msg = lv_response_str. ENDIF.
*
**      LOOP AT keys ASSIGNING FIELD-SYMBOL(<ls_ke>).
*       APPEND VALUE #( %key = keys[ 1 ]-%key
*                %msg = new_message_with_text(
*                            severity = if_abap_behv_message=>severity-success
*                         text     = |Posting Failed: { lv_error_msg } | ) )
*       TO reported-zi_gate_item.
*
*        UPDATE zdt_grn__header
*      SET postingind   = 'P'
*      WHERE dmsrefno = @ls_head-dmsrefno.
*
*** write code here
**
**        DATA lv_fail_post TYPE c LENGTH 1.
**        DATA lv_all_equal TYPE abap_bool VALUE abap_true.
**
**        " 1) Requested qty per item (after the restore above)
**        SELECT itemnumber,
**               SUM( quantity ) AS req_qty
**          FROM zdt_grn__item
**          WHERE dmsrefno = @ls_head-dmsrefno
**          GROUP BY itemnumber
**          INTO TABLE @DATA(lt_req_qty).
**
**        IF lt_req_qty IS NOT INITIAL.
**
**
**          SELECT itemnumber ,
**                 doc_quan303
**            FROM zdt_grn__item
**            FOR ALL ENTRIES IN @lt_req_qty
**            WHERE dmsrefno     = @ls_head-dmsrefno
**              AND itemnumber = @lt_req_qty-itemnumber
**            INTO TABLE @DATA(lt_po_qty).
**
**          " 3) Compare item by item
**          LOOP AT lt_req_qty ASSIGNING FIELD-SYMBOL(<ls_req>).
**
**            READ TABLE lt_po_qty ASSIGNING FIELD-SYMBOL(<ls_po>)
**              WITH KEY itemnumber = <ls_req>-itemnumber.
**
**            IF sy-subrc <> 0 OR ( <ls_req>-req_qty - <ls_po>-doc_quan303 ) <> 0.
**              lv_all_equal = abap_false.
**              EXIT.
**            ENDIF.
**
**          ENDLOOP.
**        ENDIF.
**
**        IF lv_all_equal = abap_true.
**          lv_fail_post = 'F'.
**        ELSE.
**          lv_fail_post = 'N'.
**        ENDIF.
**
**        UPDATE zdt_grn__header
**          SET postingind = @lv_fail_post
**          WHERE dmsrefno = @ls_head-dmsrefno.
*** end here
*  " ---- Keep posting indicator as stored in the table ----
*  SELECT SINGLE postingind
*    FROM zdt_grn__header
*    WHERE dmsrefno = @ls_head-dmsrefno
*    INTO @DATA(lv_cur_ind1).
*
*  IF sy-subrc = 0.
*    UPDATE zdt_grn__header
*       SET postingind = @lv_cur_ind1
*     WHERE dmsrefno = @ls_head-dmsrefno.
*  ENDIF.
*
**      ENDLOOP.
*
*    ENDIF.
*
*
*
*  ENDMETHOD.
*
ENDCLASS.

CLASS lsc_ZI_GATE_HEAD DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.

    METHODS finalize REDEFINITION.

    METHODS check_before_save REDEFINITION.

    METHODS save REDEFINITION.

    METHODS cleanup REDEFINITION.

    METHODS cleanup_finalize REDEFINITION.

ENDCLASS.

CLASS lsc_ZI_GATE_HEAD IMPLEMENTATION.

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

