CLASS lhc_ZI_POGRNMIRO DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR zi_pogrnmiro RESULT result.

    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR zi_pogrnmiro RESULT result.

    METHODS CreateGrn FOR MODIFY
      IMPORTING keys FOR ACTION zi_pogrnmiro~CreateGrn RESULT result.

    METHODS CreatePO FOR MODIFY
      IMPORTING keys FOR ACTION zi_pogrnmiro~CreatePO RESULT result.

    METHODS fetchname FOR DETERMINE ON MODIFY
      IMPORTING keys FOR zi_pogrnmiro~fetchname.

    METHODS createmiro FOR MODIFY
      IMPORTING keys FOR ACTION zi_pogrnmiro~createmiro RESULT result.



ENDCLASS.

CLASS lhc_ZI_POGRNMIRO IMPLEMENTATION.

  METHOD get_instance_features.

    " Read the active flag of the existing members
    READ ENTITIES OF zi_pogrnmiro IN LOCAL MODE
        ENTITY zi_pogrnmiro
          FIELDS ( Ebeln Mblnr ) WITH CORRESPONDING #( keys )
        RESULT DATA(members)
        FAILED failed.

    result = VALUE #(
     FOR member IN members ( %key  = member-%key


      %features-%action-CreatePO  = COND #( WHEN member-Ebeln IS NOT INITIAL
                             THEN if_abap_behv=>fc-o-disabled
                             ELSE if_abap_behv=>fc-o-enabled )


      %features-%action-CreateGrn  = COND #( WHEN member-Ebeln IS INITIAL
                             THEN if_abap_behv=>fc-o-disabled
                             ELSE
                             COND #( WHEN member-Mblnr IS NOT INITIAL
                             THEN if_abap_behv=>fc-o-disabled
                             ELSE if_abap_behv=>fc-o-enabled ) )

      %features-%action-CreateMiro  = COND #( WHEN member-Ebeln IS INITIAL
                                              OR member-Mblnr IS INITIAL
                             THEN if_abap_behv=>fc-o-disabled
                             ELSE
                             COND #( WHEN member-Mirodoc IS NOT INITIAL
                             THEN if_abap_behv=>fc-o-disabled
                             ELSE if_abap_behv=>fc-o-enabled ) )

     ) ).

  ENDMETHOD.

  METHOD get_instance_authorizations.
  ENDMETHOD.

  METHOD CreateGrn.

    DATA : update_lines TYPE TABLE FOR UPDATE zi_pogrnmiro,
           update_line  TYPE STRUCTURE FOR UPDATE zi_pogrnmiro.

    DATA:
      it_grn   TYPE TABLE FOR CREATE i_materialdocumenttp\_MaterialDocumentItem,
      wa_grn   LIKE LINE OF it_grn,
      lv_posnr TYPE posnr.

    DATA                 st_date TYPE d.

    DATA : day      TYPE int4,
           lv_matnr TYPE matnr,
           lv_batch TYPE charg_d.
    DATA: days(3) TYPE n.


    READ ENTITIES OF zi_pogrnmiro IN LOCAL MODE
      ENTITY zi_pogrnmiro
      ALL FIELDS WITH CORRESPONDING #( keys )
*        FIELDS ( Plant  Matnr Quantity Batch Ebeln Mblnr Mjahr Currency ) WITH CORRESPONDING #( keys )
      RESULT DATA(members).

    SELECT * FROM zmaks_excel_data
   FOR ALL ENTRIES IN @members
   WHERE ap_invoice = @members-Ap_inv
   INTO TABLE @DATA(it_maks).

    SORT it_maks BY line_id line_no .

    LOOP AT members INTO DATA(member) WHERE ebeln IS NOT INITIAL
                                        AND mblnr IS INITIAL.


      LOOP AT it_maks ASSIGNING FIELD-SYMBOL(<fs_maks>)
       WHERE ap_invoice = member-Ap_inv.
        lv_posnr += 10 .
        wa_grn = VALUE #(
          %cid_ref = 'CID_001'
          %target  = VALUE #(
            (
              %cid                     = |My%CID_GRN_ITEM{ lv_posnr }|
              plant                    = <fs_maks>-plant
              material                 = <fs_maks>-matnr
              GoodsMovementType        = '101'
              StorageLocation          = <fs_maks>-lgort
              QuantityInEntryUnit      = <fs_maks>-gr_quantity
              EntryUnit                = <fs_maks>-unit_of_measure
              GoodsMovementRefDocType  = 'B'
*       Batch                    = <fs_maks>-batch
              PurchaseOrder            = member-ebeln
              PurchaseOrderItem        = lv_posnr
              YY1_vin_no_MMI           = <fs_maks>-vin_no
              YY1_Engine_no_MMI        = <fs_maks>-engine_no
              YY1_fuel_MMI             = <fs_maks>-fuel
              YY1_Transmission_typ_MMI = <fs_maks>-trans_typ
              YY1_colour_MMI           = <fs_maks>-colour

              %control = VALUE #(
                plant                    = cl_abap_behv=>flag_changed
                material                 = cl_abap_behv=>flag_changed
                GoodsMovementType        = cl_abap_behv=>flag_changed
                StorageLocation          = cl_abap_behv=>flag_changed
                QuantityInEntryUnit      = cl_abap_behv=>flag_changed
                EntryUnit                = cl_abap_behv=>flag_changed
*         Batch                    = cl_abap_behv=>flag_changed
                PurchaseOrder            = cl_abap_behv=>flag_changed
                PurchaseOrderItem        = cl_abap_behv=>flag_changed
                GoodsMovementRefDocType  = cl_abap_behv=>flag_changed
                YY1_vin_no_MMI           = cl_abap_behv=>flag_changed
                YY1_Engine_no_MMI        = cl_abap_behv=>flag_changed
                YY1_fuel_MMI             = cl_abap_behv=>flag_changed
                YY1_Transmission_typ_MMI = cl_abap_behv=>flag_changed
                YY1_colour_MMI           = cl_abap_behv=>flag_changed
              )
            )
          )
        ).

        APPEND wa_grn TO it_grn.

      ENDLOOP.

      READ TABLE it_maks INTO DATA(wa_maks1) INDEX 1.

      IF wa_maks1-post_dt IS INITIAL.
        wa_maks1-post_dt =  cl_abap_context_info=>get_system_date(  ).
      ENDIF.

      MODIFY ENTITIES OF i_materialdocumenttp
       FORWARDING PRIVILEGED
       ENTITY MaterialDocument
       CREATE FROM VALUE #( ( %cid = 'CID_001'
       goodsmovementcode          = '01'
       postingdate                = wa_maks1-post_dt "creation_date
       documentdate               = wa_maks1-post_dt
       %control-goodsmovementcode = cl_abap_behv=>flag_changed
       %control-postingdate       = cl_abap_behv=>flag_changed
       %control-documentdate      = cl_abap_behv=>flag_changed
       ) )

         ENTITY MaterialDocument
         CREATE BY \_MaterialDocumentItem
         FROM it_grn
         MAPPED DATA(ls_create_mapped)
         FAILED DATA(ls_create_failed)
         REPORTED DATA(ls_create_reported).

      "retrieve the generated
      zbp_i_pogrnmiro=>mapped_material_document-materialdocument = ls_create_mapped-materialdocument.

      LOOP AT keys INTO DATA(key).
        IF line_exists( members[ id = key-id ] ).
*        update_line-DirtyFlag              = abap_true.
          update_line-%tky                   = key-%tky.
          update_line-Mblnr                  = 'X'.
          APPEND update_line TO update_lines.
        ENDIF.
      ENDLOOP.

      MODIFY ENTITIES OF zi_pogrnmiro IN LOCAL MODE
            ENTITY zi_pogrnmiro
              UPDATE
                FIELDS ( Mblnr )
                WITH update_lines
                REPORTED reported
                FAILED failed
                MAPPED mapped.

      IF failed IS INITIAL.

        "Read the changed data for action result
        READ ENTITIES OF zi_pogrnmiro IN LOCAL MODE
          ENTITY zi_pogrnmiro
            ALL FIELDS WITH
            CORRESPONDING #( keys )
          RESULT DATA(result_read).

        "Return result entities
        result = VALUE #( FOR result_order IN result_read ( %tky   = result_order-%tky
                                                            %param = result_order ) ).
      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD CreatePO.

    TYPES : BEGIN OF ty_error,
              messid(10)   TYPE c,
              err_type(2)  TYPE c,
              err_text(40) TYPE c,
            END OF ty_eRROR.

    DATA : it_error TYPE TABLE OF ty_eRROR,
           wa_error TYPE ty_eRROR.
    DATA: purchase_orders      TYPE TABLE FOR CREATE i_purchaseordertp_2,
          purchase_order       LIKE LINE OF purchase_orders,
          purchase_order_items TYPE TABLE FOR CREATE i_purchaseordertp_2\_purchaseorderitem,
          purchase_order_item  LIKE LINE OF purchase_order_items,
          it_prcd              TYPE TABLE FOR CREATE I_PurchaseOrderItemTP_2\_PurOrdPricingElement,
          wa_prcd              LIKE LINE OF it_prcd,

          lv_matnr             TYPE matnr,
          lv_lifnr             TYPE lifnr,
          pymt_trm             TYPE i_purchaseordertp_2-PaymentTerms,
          lv_enddate           TYPE cl_abap_context_info=>ty_system_date,
          lv_posnr             TYPE posnr.

    DATA : update_lines               TYPE TABLE FOR UPDATE zi_pogrnmiro,
           update_line                TYPE STRUCTURE FOR UPDATE zi_pogrnmiro,
           purchase_order_description TYPE c LENGTH 40.

    DATA lt_cond TYPE TABLE FOR UPDATE I_PurchaseOrderTP_2\\PurOrderItemPricingElement.

    DATA(n1) = 0.
    DATA(n2) = 0.
    DATA(lv_today) = cl_abap_context_info=>get_system_date( ).
    lv_enddate = lv_today .
    lv_enddate+0(4) = lv_today+0(4) + 1.

    READ ENTITIES OF zi_pogrnmiro IN LOCAL MODE
     ENTITY zi_pogrnmiro
     ALL FIELDS WITH CORRESPONDING #( keys )
*        FIELDS ( Plant  Matnr Quantity Batch Ebeln Mblnr Mjahr Currency ) WITH CORRESPONDING #( keys )
     RESULT DATA(members).

    SELECT * FROM zmaks_excel_data
     FOR ALL ENTRIES IN @members
     WHERE ap_invoice = @members-Ap_inv
     INTO TABLE @DATA(it_maks).

    SORT it_maks BY line_id line_no .
    READ TABLE it_maks INTO DATA(wa_maks2) INDEX 1.
    LOOP AT members INTO DATA(member) WHERE ebeln IS INITIAL.
      DATA: lv_ebeln TYPE ebeln.
      lv_lifnr = member-Lifnr .
      lv_lifnr = |{ lv_lifnr ALPHA = IN }|.
      pymt_trm = member-PymtTrm ."wa_data-pyment_trm .
      pymt_trm = |{ pymt_trm ALPHA = IN }|.
      n1 += 1.
      purchase_order =  VALUE #( %cid = |My%CID_{ n1 }|
      purchaseordertype      = member-PoType
      companycode            = member-bukrs
      purchasingorganization = member-Ekorg
      purchasinggroup        = member-Ekgrp
      supplier               = lv_lifnr "'0001000000'
      PaymentTerms           = pymt_trm
      ValidityStartDate      = lv_today
      ValidityEndDate        = lv_enddate
      PurchaseOrderDate      = cl_abap_context_info=>get_system_date( )
      yy1_ap_invoice_pdh     = member-Ap_inv

                        %control = VALUE #(
                                   purchaseordertype      = cl_abap_behv=>flag_changed
                                   companycode            = cl_abap_behv=>flag_changed
                                   purchasingorganization = cl_abap_behv=>flag_changed
                                   purchasinggroup        = cl_abap_behv=>flag_changed
                                   supplier               = cl_abap_behv=>flag_changed
                                   PurchaseOrderDate      = cl_abap_behv=>flag_changed
                                   PaymentTerms           =   cl_abap_behv=>flag_changed
                                   ValidityStartDate      =   cl_abap_behv=>flag_changed
                                   ValidityEndDate        =   cl_abap_behv=>flag_changed
                                   yy1_ap_invoice_pdh     =   cl_abap_behv=>flag_changed
                                                            ) ).
      APPEND purchase_order TO purchase_orders.

      LOOP AT it_maks ASSIGNING FIELD-SYMBOL(<fs_maks>) WHERE ap_invoice = member-Ap_inv.
        lv_posnr += 10 .

*        TRY.
*            DATA(lv_cid) = cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( ).
*          CATCH cx_uuid_error.
*            "Error handling
*        ENDTRY.
*        IF <fs_maks>-rate IS NOT INITIAL.
*          APPEND  VALUE #( %cid_ref = |My%CID_ITEM{ lv_posnr }|   "<<< must refer to ITEM %cid
*               %target = VALUE #(
*                 ( %cid = cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( )
*                   conditiontype = 'PMP0'
*                   conditionrateamount = <fs_maks>-rate
*                   conditioncurrency   = <fs_maks>-currency
*                   conditionquantity   = '1'
*                   ConditionQuantityUnit = 'EA'
*                   %control-conditiontype = if_abap_behv=>mk-on
*                   %control-conditionrateamount = if_abap_behv=>mk-on
*                   %control-conditioncurrency = if_abap_behv=>mk-on
*                   %control-conditionquantity = if_abap_behv=>mk-on
*                   %control-ConditionQuantityUnit = if_abap_behv=>mk-on ) ) )  TO it_prcd .
*        ENDIF.

        IF <fs_maks>-zdc1 IS NOT INITIAL.
          APPEND  VALUE #( %cid_ref = |My%CID_ITEM{ lv_posnr }|   "<<< must refer to ITEM %cid
               %target = VALUE #(
                 ( %cid = cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( )
                   conditiontype = 'ZDC1'
                   conditionrateamount = <fs_maks>-zdc1
                   conditioncurrency   = <fs_maks>-currency
                   conditionquantity   = '1'
                   ConditionQuantityUnit = 'EA'
                   %control-conditiontype = if_abap_behv=>mk-on
                   %control-conditionrateamount = if_abap_behv=>mk-on
                   %control-conditioncurrency = if_abap_behv=>mk-on
                   %control-conditionquantity = if_abap_behv=>mk-on
                   %control-ConditionQuantityUnit = if_abap_behv=>mk-on ) ) )  TO it_prcd .
        ENDIF.

        IF <fs_maks>-zdr1 IS NOT INITIAL.
          APPEND  VALUE #( %cid_ref = |My%CID_ITEM{ lv_posnr }|   "<<< must refer to ITEM %cid
            %target = VALUE #(
              ( %cid = cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( )
                conditiontype = 'ZDR1'
                conditionrateamount = <fs_maks>-zdr1
                conditioncurrency   = <fs_maks>-currency
                conditionquantity   = '1'
                ConditionQuantityUnit = 'EA'
                %control-conditiontype = if_abap_behv=>mk-on
                %control-conditionrateamount = if_abap_behv=>mk-on
                %control-conditioncurrency = if_abap_behv=>mk-on
                %control-conditionquantity = if_abap_behv=>mk-on
                %control-ConditionQuantityUnit = if_abap_behv=>mk-on ) ) )  TO it_prcd .
        ENDIF.

        IF <fs_maks>-zfa1 IS NOT INITIAL.
          APPEND  VALUE #( %cid_ref = |My%CID_ITEM{ lv_posnr }|   "<<< must refer to ITEM %cid
            %target = VALUE #(
              ( %cid = cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( )
                conditiontype = 'ZFA1'
                conditionrateamount = <fs_maks>-zfa1
                conditioncurrency   = <fs_maks>-currency
                conditionquantity   = '1'
                ConditionQuantityUnit = 'EA'
                %control-conditiontype = if_abap_behv=>mk-on
                %control-conditionrateamount = if_abap_behv=>mk-on
                %control-conditioncurrency = if_abap_behv=>mk-on
                %control-conditionquantity = if_abap_behv=>mk-on
                %control-ConditionQuantityUnit = if_abap_behv=>mk-on ) ) )  TO it_prcd .
        ENDIF.

        IF <fs_maks>-zia1 IS NOT INITIAL.
          APPEND  VALUE #( %cid_ref = |My%CID_ITEM{ lv_posnr }|   "<<< must refer to ITEM %cid
            %target = VALUE #(
              ( %cid = cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( )
                conditiontype = 'ZIA1'
                conditionrateamount = <fs_maks>-zia1
                conditioncurrency   = <fs_maks>-currency
                conditionquantity   = '1'
                ConditionQuantityUnit = 'EA'
                %control-conditiontype = if_abap_behv=>mk-on
                %control-conditionrateamount = if_abap_behv=>mk-on
                %control-conditioncurrency = if_abap_behv=>mk-on
                %control-conditionquantity = if_abap_behv=>mk-on
                %control-ConditionQuantityUnit = if_abap_behv=>mk-on ) ) )  TO it_prcd .
        ENDIF.

        IF <fs_maks>-zmf1 IS NOT INITIAL.
          APPEND  VALUE #( %cid_ref = |My%CID_ITEM{ lv_posnr }|   "<<< must refer to ITEM %cid
            %target = VALUE #(
              ( %cid = cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( )
                conditiontype = 'ZMF1'
                conditionrateamount = <fs_maks>-zmf1
                conditioncurrency   = <fs_maks>-currency
                conditionquantity   = '1'
                ConditionQuantityUnit = 'EA'
                %control-conditiontype = if_abap_behv=>mk-on
                %control-conditionrateamount = if_abap_behv=>mk-on
                %control-conditioncurrency = if_abap_behv=>mk-on
                %control-conditionquantity = if_abap_behv=>mk-on
                %control-ConditionQuantityUnit = if_abap_behv=>mk-on ) ) )  TO it_prcd .
        ENDIF.

        IF <fs_maks>-zot1 IS NOT INITIAL.
          APPEND  VALUE #( %cid_ref = |My%CID_ITEM{ lv_posnr }|   "<<< must refer to ITEM %cid
              %target = VALUE #(
              ( %cid = cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( )
               conditiontype = 'ZOT1'
               conditionrateamount = <fs_maks>-zot1
               conditioncurrency   = <fs_maks>-currency
               conditionquantity   = '1'
               ConditionQuantityUnit = 'EA'
               %control-conditiontype = if_abap_behv=>mk-on
               %control-conditionrateamount = if_abap_behv=>mk-on
               %control-conditioncurrency = if_abap_behv=>mk-on
               %control-conditionquantity = if_abap_behv=>mk-on
               %control-ConditionQuantityUnit = if_abap_behv=>mk-on ) ) )  TO it_prcd .
        ENDIF.

        IF <fs_maks>-zpf1 IS NOT INITIAL.
          APPEND  VALUE #( %cid_ref = |My%CID_ITEM{ lv_posnr }|   "<<< must refer to ITEM %cid
            %target = VALUE #(
              ( %cid = cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( )
                conditiontype = 'ZPF1'
                conditionrateamount = <fs_maks>-zpf1
                conditioncurrency   = <fs_maks>-currency
                conditionquantity   = '1'
                ConditionQuantityUnit = 'EA'
                %control-conditiontype = if_abap_behv=>mk-on
                %control-conditionrateamount = if_abap_behv=>mk-on
                %control-conditioncurrency = if_abap_behv=>mk-on
                %control-conditionquantity = if_abap_behv=>mk-on
                %control-ConditionQuantityUnit = if_abap_behv=>mk-on ) ) )  TO it_prcd .
        ENDIF.

        IF <fs_maks>-zbuy IS NOT INITIAL.
          APPEND  VALUE #( %cid_ref = |My%CID_ITEM{ lv_posnr }|   "<<< must refer to ITEM %cid
            %target = VALUE #(
              ( %cid = cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( )
                conditiontype = 'ZBUY'
                conditionrateamount = <fs_maks>-zbuy
                conditioncurrency   = <fs_maks>-currency
                conditionquantity   = '1'
                ConditionQuantityUnit = 'EA'
                %control-conditiontype = if_abap_behv=>mk-on
                %control-conditionrateamount = if_abap_behv=>mk-on
                %control-conditioncurrency = if_abap_behv=>mk-on
                %control-conditionquantity = if_abap_behv=>mk-on
                %control-ConditionQuantityUnit = if_abap_behv=>mk-on ) ) )  TO it_prcd .
        ENDIF.

        purchase_order_item = VALUE #(  %cid_ref = |My%CID_{ n1 }|
        %target = VALUE #( ( %cid = |My%CID_ITEM{ lv_posnr }|
        material          = <fs_maks>-matnr
        plant             = <fs_maks>-plant
        StorageLocation   = <fs_maks>-Lgort
        InvoiceIsGoodsReceiptBased = 'X'
        orderquantity     = <fs_maks>-gr_quantity
        purchaseorderitem = lv_posnr
        netpriceamount    = <fs_maks>-rate "'5'
        DocumentCurrency  = <fs_maks>-Currency
        TaxCode           = <fs_maks>-tax_code
        AccountAssignmentCategory = <fs_maks>-acct_assignment
*      Batch             = member-Batch "'TEST999111'
                          %control = VALUE #( material          = cl_abap_behv=>flag_changed
                                              plant             = cl_abap_behv=>flag_changed
                                              StorageLocation   = cl_abap_behv=>flag_changed
                                              orderquantity     = cl_abap_behv=>flag_changed
                                              purchaseorderitem = cl_abap_behv=>flag_changed
                                              InvoiceIsGoodsReceiptBased = cl_abap_behv=>flag_changed
                                              netpriceamount    = cl_abap_behv=>flag_changed
                                              DocumentCurrency  = cl_abap_behv=>flag_changed
                                              TaxCode           = cl_abap_behv=>flag_changed
                                              AccountAssignmentCategory = cl_abap_behv=>flag_changed
*                                            Batch    = cl_abap_behv=>flag_changed
                                                              ) ) )  ).
        APPEND purchase_order_item TO purchase_order_items.
      ENDLOOP.
      "Purchase Order Header Data
      MODIFY ENTITIES OF i_purchaseordertp_2
      FORWARDING PRIVILEGED
      ENTITY purchaseorder
      CREATE FROM purchase_orders
      CREATE BY \_purchaseorderitem
      FROM purchase_order_items
      ENTITY purchaseorderitem
      CREATE BY \_PurOrdPricingElement
      FROM it_prcd
      MAPPED DATA(mapped_po_headers)
      REPORTED DATA(reported_po_headers)
      FAILED DATA(failed_po_headers).

      IF failed_po_headers IS NOT INITIAL.
        LOOP AT reported_po_headers-purchaseorder ASSIGNING FIELD-SYMBOL(<ls_reported_deep>).
          wa_error-err_text = <ls_reported_deep>-%msg->if_message~get_text( ).
          wa_error-err_type = <ls_reported_deep>-%msg->m_severity.
          APPEND wa_error TO it_error .
          CLEAR : wa_error .
        ENDLOOP.

        LOOP AT reported_po_headers-purchaseorderitem ASSIGNING FIELD-SYMBOL(<ls_reported_itmdeep>).
          wa_error-err_text = <ls_reported_itmdeep>-%msg->if_message~get_text( ).
          wa_error-err_type = <ls_reported_itmdeep>-%msg->m_severity.
          APPEND wa_error TO it_error .
          CLEAR : wa_error .
        ENDLOOP.

        LOOP AT reported_po_headers-purorderitempricingelement ASSIGNING FIELD-SYMBOL(<ls_reported_prdeep>).
          wa_error-err_text = <ls_reported_prdeep>-%msg->if_message~get_text( ).
          wa_error-err_type = <ls_reported_prdeep>-%msg->m_severity.
          APPEND wa_error TO it_error .
          CLEAR : wa_error .
        ENDLOOP.

      ENDIF.
      "retrieve the generated
      zbp_i_pogrnmiro=>mapped_purchase_order-purchaseorder = mapped_po_headers-purchaseorder.

      LOOP AT keys INTO DATA(key).
        IF line_exists( members[ id = key-id ] ).
          update_line-%tky                   = key-%tky.
          update_line-Ebeln                  = 'X'.
          APPEND update_line TO update_lines.
        ENDIF.
      ENDLOOP.

      MODIFY ENTITIES OF zi_pogrnmiro IN LOCAL MODE
            ENTITY zi_pogrnmiro
              UPDATE
                FIELDS ( Ebeln )
                WITH update_lines
                REPORTED reported
                FAILED failed
                MAPPED mapped.

      IF failed IS INITIAL.
        "Read the changed data for action result
        READ ENTITIES OF zi_pogrnmiro IN LOCAL MODE
          ENTITY zi_pogrnmiro
            ALL FIELDS WITH
            CORRESPONDING #( keys )
          RESULT DATA(result_read).
        "return result entities
        result = VALUE #( FOR result_order IN result_read ( %tky   = result_order-%tky
                                                            %param = result_order ) ).
      ENDIF.


    ENDLOOP.

  ENDMETHOD.

  METHOD fetchname.

    READ ENTITIES OF zi_pogrnmiro IN LOCAL MODE
      ENTITY zi_pogrnmiro
        FIELDS ( Plant  Lifnr Matnr  ) WITH CORRESPONDING #( keys )
      RESULT DATA(members).

    LOOP AT members INTO DATA(member).

      SELECT SINGLE BPSupplierFullName FROM i_supplier
      WHERE Supplier = @member-lifnr
      INTO @DATA(lv_name1).

      MODIFY ENTITIES OF zi_pogrnmiro IN LOCAL MODE
              ENTITY zi_pogrnmiro
                UPDATE
                  FIELDS ( Name1 )
                  WITH VALUE #(
                                ( %tky = member-%tky
                                  Name1 = lv_name1
                                  ) ).

    ENDLOOP.


  ENDMETHOD.

  METHOD createmiro.

    DATA : update_lines TYPE TABLE FOR UPDATE zi_pogrnmiro,
           update_line  TYPE STRUCTURE FOR UPDATE zi_pogrnmiro.

********************************************* Parallel class for PO update **********************************
    DATA(lo_proc1) = NEW cl_abap_parallel( p_percentage = 30 )  .
    DATA: lt_poparallel1 TYPE cl_abap_parallel=>t_in_inst_tab .

    DATA: it_pomiro   TYPE TABLE OF zmm_pogrnmiro,
          wa_pomiro   TYPE zmm_pogrnmiro,
          lv_miro(10) TYPE c,
          lv_miro_yr  TYPE gjahr.
********************************************* Parallel class for PO update **********************************


***    DATA ls_invoice TYPE STRUCTURE FOR ACTION IMPORT i_supplierinvoicetp~create.
***    DATA lt_invoice TYPE TABLE FOR ACTION IMPORT i_supplierinvoicetp~create.
***
***    " Read relevant instance data
    READ ENTITIES OF zi_pogrnmiro IN LOCAL MODE
     ENTITY zi_pogrnmiro
     ALL FIELDS WITH CORRESPONDING #( keys )
*        FIELDS ( Plant  Matnr Quantity Batch Ebeln Mblnr Mjahr Currency ) WITH CORRESPONDING #( keys )
     RESULT DATA(members).


    IF  members[] IS NOT INITIAL.
      LOOP AT members ASSIGNING FIELD-SYMBOL(<fs_member>).
        MOVE-CORRESPONDING <fs_member> TO wa_pomiro .
        APPEND wa_pomiro TO it_pomiro .
        CLEAR : wa_pomiro .
      ENDLOOP.

      IF it_pomiro[] IS NOT INITIAL.
        INSERT NEW zcl_pomiro_parallel(  gt_miro = CORRESPONDING #( it_pomiro )  )
       INTO TABLE lt_poparallel1.

        IF lt_poparallel1 IS NOT INITIAL .

          lo_proc1->run_inst(  EXPORTING p_in_tab = lt_poparallel1
                                       p_debug = abap_false
                              IMPORTING p_out_tab = DATA(lt_finished)  ).
        ENDIF.
      ENDIF.
    ENDIF.
***
***
***    LOOP AT members INTO DATA(member) WHERE Mblnr IS NOT INITIAL
***                                      AND   Mirodoc IS INITIAL.
***
***      TRY.
***          DATA(lv_cid) = cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( ).
***        CATCH cx_uuid_error.
***          "Error handling
***      ENDTRY.
***
***      ls_invoice-%cid = lv_cid.
***      ls_invoice-%param-supplierinvoiceiscreditmemo = abap_false.
***      ls_invoice-%param-companycode                 = member-bukrs.
***      ls_invoice-%param-invoicingparty              = member-Lifnr.
***      ls_invoice-%param-postingdate                 = cl_abap_context_info=>get_system_date(  ).
***      ls_invoice-%param-documentdate                = cl_abap_context_info=>get_system_date(  ).
***      ls_invoice-%param-documentcurrency            = member-Currency.
***      ls_invoice-%param-invoicegrossamount          = member-Quantity * member-Rate.
***      ls_invoice-%param-taxiscalculatedautomatically    = abap_true.
***      ls_invoice-%param-supplierinvoiceidbyinvcgparty   = member-Lifnr.
***      ls_invoice-%param-BusinessPlace                   = '1000'.
***      ls_invoice-%param-BusinessSectionCode             = '1000'.
***      ls_invoice-%param-PaymentMethod                   = 'T'.
***      ls_invoice-%param-TaxDeterminationDate            = cl_abap_context_info=>get_system_date(  ).
***
***      ls_invoice-%param-_itemswithporeference = VALUE #(
***       ( supplierinvoiceitem                        = '000001'
***       purchaseorder                                = member-ebeln
***       purchaseorderitem                            = '00010'
***       ReferenceDocument                            = member-mblnr
***       ReferenceDocumentFiscalYear                  = member-mjahr
***       ReferenceDocumentItem                        = '0001'
***       documentcurrency                             = member-Currency
***       supplierinvoiceitemamount                    = member-Quantity * member-rate
***       purchaseorderquantityunit                    = member-Unit
***       quantityinpurchaseorderunit                  = member-Quantity
***       taxcode                                      = 'V1'
***       )
***       ).
***
***      INSERT ls_invoice INTO TABLE lt_invoice.
***
***
***      MODIFY ENTITIES OF I_SupplierInvoiceTP PRIVILEGED
***      ENTITY supplierinvoice
***      EXECUTE create FROM lt_invoice
***      FAILED DATA(ls_failed)
***      REPORTED DATA(ls_reported)
***      MAPPED DATA(ls_mapped).
***
***      IF ls_failed IS NOT INITIAL.
***        DATA lo_message TYPE REF TO if_message.
***        lo_message = ls_reported-supplierinvoice[ 1 ]-%msg.
***        DATA(lv_result2) = lo_message->get_text( ).
***        "Error handling
***      ENDIF.
***
***      "retrieve the generated
***      zbp_i_pogrnmiro=>mapped_miro-supplierinvoice  = ls_mapped-supplierinvoice.
    SELECT * FROM zdb_po_log
    FOR ALL ENTRIES IN @members[]
    WHERE ap_invoice  = @members-Ap_inv
    INTO TABLE @DATA(it_log).

    IF it_log[] IS NOT INITIAL.
      LOOP AT it_log INTO DATA(wa_log2)  .
        IF wa_log2-grn_101 IS  INITIAL.
          APPEND VALUE #(
           %tky = members[ 1 ]-%tky
         ) TO failed-zi_pogrnmiro.

          APPEND VALUE #(
            %tky = members[ 1 ]-%tky
            %msg = new_message_with_text(
                     severity = if_abap_behv_message=>severity-error
                     text     = wa_log2-mess
                   )
          ) TO reported-zi_pogrnmiro.

          RETURN.
        ELSE.
          lv_miro = wa_log2-miro .
          lv_miro_yr = wa_log2-matyear.
          CONCATENATE 'Document' wa_log2-grn_101 'posted against' wa_log2-ap_invoice INTO DATA(lv_success).
          APPEND VALUE #(
          %tky = members[ 1 ]-%tky
          %msg = new_message_with_text(
                   severity = if_abap_behv_message=>severity-success
                   text     = lv_success
                 )
        ) TO reported-zi_pogrnmiro.

          CLEAR : lv_success .
        ENDIF.
      ENDLOOP.
    ENDIF.
    IF lv_miro IS NOT INITIAL.
      LOOP AT keys INTO DATA(key).
        IF line_exists( members[ Id = key-id ] ).
*        update_line-DirtyFlag              = abap_true.
          update_line-%tky                   = key-%tky.
          update_line-Mirodoc                  = lv_miro.
          update_line-MiroYear                 = lv_miro_yr.
*        update_line-miro_ind                  = 'X'.
          APPEND update_line TO update_lines.
        ENDIF.
      ENDLOOP.
    ENDIF.

    MODIFY ENTITIES OF zi_pogrnmiro IN LOCAL MODE
          ENTITY zi_pogrnmiro
            UPDATE
            FIELDS ( Mirodoc  MiroYear )
            WITH update_lines
            REPORTED reported
            FAILED failed
            MAPPED mapped.
*
    IF failed IS INITIAL.
      "Read the changed data for action result
      READ ENTITIES OF zi_pogrnmiro IN LOCAL MODE
        ENTITY zi_pogrnmiro
          ALL FIELDS WITH
          CORRESPONDING #( keys )
        RESULT DATA(result_read).
      "return result entities
      result = VALUE #( FOR result_order IN result_read ( %tky   = result_order-%tky
                                                          %param = result_order ) ).
    ENDIF.

*    ENDLOOP.


  ENDMETHOD.

ENDCLASS.

CLASS lsc_ZI_POGRNMIRO DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.

    METHODS save_modified REDEFINITION.

    METHODS cleanup_finalize REDEFINITION.

ENDCLASS.

CLASS lsc_ZI_POGRNMIRO IMPLEMENTATION.

  METHOD save_modified.

    DATA : lt_zmm_pogrnmiro           TYPE STANDARD TABLE OF zmm_pogrnmiro,
           ls_zmm_pogrnmiro           TYPE                   zmm_pogrnmiro,
           lt_zmm_pogrnmiro_x_control TYPE STANDARD TABLE OF zmm_pogrnmiro.

    "" Create Operation.
    IF create-zi_pogrnmiro IS NOT INITIAL.
      lt_zmm_pogrnmiro = CORRESPONDING #( create-zi_pogrnmiro MAPPING FROM ENTITY ).
      INSERT zmm_pogrnmiro FROM TABLE @lt_zmm_pogrnmiro.
    ENDIF.

    "" Update Operation.
    IF update-zi_pogrnmiro IS NOT INITIAL.

      READ TABLE update-zi_pogrnmiro ASSIGNING FIELD-SYMBOL(<fs_read>) INDEX 1.

      SELECT SINGLE * FROM zmm_pogrnmiro WHERE id = @<fs_read>-Id INTO @DATA(ls_data).
      IF sy-subrc = 0.
        ls_zmm_pogrnmiro = CORRESPONDING #( ls_data ).

        IF <fs_read>-Lifnr IS NOT INITIAL.
          ls_zmm_pogrnmiro-Lifnr = <fs_read>-Lifnr.
        ENDIF.

        IF <fs_read>-Batch IS NOT INITIAL.
          ls_zmm_pogrnmiro-Batch = <fs_read>-Batch.
        ENDIF.

        IF <fs_read>-Name1 IS NOT INITIAL.
          ls_zmm_pogrnmiro-Name1 = <fs_read>-Name1.
        ENDIF.

        IF <fs_read>-Rate IS NOT INITIAL.
          ls_zmm_pogrnmiro-Rate = <fs_read>-Rate.
        ENDIF.

        IF <fs_read>-Plant IS NOT INITIAL.
          ls_zmm_pogrnmiro-Plant = <fs_read>-Plant.
        ENDIF.

        IF <fs_read>-Currency IS NOT INITIAL.
          ls_zmm_pogrnmiro-Currency = <fs_read>-Currency.
        ENDIF.

        IF <fs_read>-Quantity IS NOT INITIAL.
          ls_zmm_pogrnmiro-Quantity = <fs_read>-Quantity.
        ENDIF.

        IF <fs_read>-Unit IS NOT INITIAL.
          ls_zmm_pogrnmiro-Unit = <fs_read>-Unit.
        ENDIF.

        IF <fs_read>-Matnr IS NOT INITIAL.
          ls_zmm_pogrnmiro-Matnr = <fs_read>-Matnr.
        ENDIF.

        IF <fs_read>-Bukrs IS NOT INITIAL.
          ls_zmm_pogrnmiro-Bukrs = <fs_read>-Bukrs.
        ENDIF.

        IF <fs_read>-PoType IS NOT INITIAL.
          ls_zmm_pogrnmiro-po_type = <fs_read>-PoType.
        ENDIF.

        IF <fs_read>-Ekorg IS NOT INITIAL.
          ls_zmm_pogrnmiro-Ekorg = <fs_read>-Ekorg.
        ENDIF.

        IF <fs_read>-Ekgrp IS NOT INITIAL.
          ls_zmm_pogrnmiro-Ekgrp = <fs_read>-Ekgrp.
        ENDIF.

        IF <fs_read>-PymtTrm IS NOT INITIAL.
          ls_zmm_pogrnmiro-pymt_trm = <fs_read>-PymtTrm.
        ENDIF.

        IF <fs_read>-Lgort IS NOT INITIAL.
          ls_zmm_pogrnmiro-Lgort = <fs_read>-Lgort.
        ENDIF.

        IF <fs_read>-miro_ind IS NOT INITIAL.
          ls_zmm_pogrnmiro-miro_ind = 'X' .
        ENDIF.

      ENDIF.

      APPEND ls_zmm_pogrnmiro TO lt_zmm_pogrnmiro.

      MODIFY zmm_pogrnmiro FROM TABLE @lt_zmm_pogrnmiro.
    ENDIF.

    "" Delete Operation.
    IF delete-zi_pogrnmiro IS NOT INITIAL.
      LOOP AT delete-zi_pogrnmiro INTO DATA(delete_record).

        SELECT SINGLE ebeln FROM zmm_pogrnmiro  WHERE id = @delete_record-Id
          INTO @DATA(lv_ebeln).
        IF sy-subrc = 0 AND lv_ebeln IS INITIAL.
          DELETE FROM zmm_pogrnmiro WHERE id = @delete_record-Id.
        ENDIF.
      ENDLOOP.
    ENDIF.


    IF zbp_i_pogrnmiro=>mapped_purchase_order IS NOT INITIAL
        AND update IS NOT INITIAL.
      LOOP AT zbp_i_pogrnmiro=>mapped_purchase_order-purchaseorder ASSIGNING FIELD-SYMBOL(<fs_pr_mapped>).
        CONVERT KEY OF i_purchaseordertp_2 FROM <fs_pr_mapped>-%pid TO DATA(ls_pr_key).
        <fs_pr_mapped>-purchaseorder = ls_pr_key-purchaseorder.
      ENDLOOP.
      LOOP AT update-zi_pogrnmiro INTO  DATA(ls_pogrnmiro). " WHERE %control-OverallStatus = if_abap_behv=>mk-on.
        " Creates internal table with instance data
*      DATA(creation_date) = cl_abap_context_info=>get_system_date(  ).
        UPDATE zmm_pogrnmiro SET ebeln = @ls_pr_key-purchaseorder
         WHERE id = @ls_pogrnmiro-id.

      ENDLOOP.

    ENDIF.

    IF zbp_i_pogrnmiro=>mapped_material_document IS NOT INITIAL
        AND update IS NOT INITIAL.
      LOOP AT zbp_i_pogrnmiro=>mapped_material_document-materialdocument ASSIGNING FIELD-SYMBOL(<fs_md_mapped>).
        CONVERT KEY OF i_materialdocumenttp FROM <fs_md_mapped>-%pid TO DATA(ls_md_key).
        <fs_md_mapped>-MaterialDocument = ls_md_key-MaterialDocument.
        <fs_md_mapped>-MaterialDocumentYear = ls_md_key-MaterialDocumentYear.
      ENDLOOP.
      LOOP AT update-zi_pogrnmiro INTO  ls_pogrnmiro. " WHERE %control-OverallStatus = if_abap_behv=>mk-on.
        " Creates internal table with instance data
*      DATA(creation_date) = cl_abap_context_info=>get_system_date(  ).
        UPDATE zmm_pogrnmiro SET mblnr = @ls_md_key-MaterialDocument,
                                 mjahr = @ls_md_key-MaterialDocumentYear
         WHERE id = @ls_pogrnmiro-id.
      ENDLOOP.

    ENDIF.


    LOOP AT update-zi_pogrnmiro INTO  ls_pogrnmiro. " WHERE %control-OverallStatus = if_abap_behv=>mk-on.
      UPDATE zmm_pogrnmiro SET mirodoc = @ls_pogrnmiro-Mirodoc,
                               miro_year = @ls_pogrnmiro-MiroYear
       WHERE id = @ls_pogrnmiro-id.
    ENDLOOP.
*    IF zbp_i_pogrnmiro=>mapped_miro IS NOT INITIAL
***    IF update IS NOT INITIAL.
******      LOOP AT zbp_i_pogrnmiro=>mapped_miro-supplierinvoice ASSIGNING FIELD-SYMBOL(<fs_mr_mapped>).
******        CONVERT KEY OF i_supplierinvoicetp FROM <fs_mr_mapped>-%pid TO DATA(ls_mr_key).
******        <fs_mr_mapped>-SupplierInvoice = ls_mr_key-SupplierInvoice.
******        <fs_mr_mapped>-SupplierInvoiceFiscalYear = ls_mr_key-SupplierInvoiceFiscalYear.
******      ENDLOOP.
******      LOOP AT update-zi_pogrnmiro INTO  DATA(ls_milkmiro).
******        " Creates internal table with instance data
*******      DATA(creation_date) = cl_abap_context_info=>get_system_date(  ).
******        UPDATE zmm_pogrnmiro SET mirodoc = @ls_mr_key-SupplierInvoice,
******                                miro_year = @ls_mr_key-SupplierInvoiceFiscalYear
******         WHERE id = @ls_milkmiro-id.
******      ENDLOOP.
***      READ TABLE update-zi_pogrnmiro ASSIGNING FIELD-SYMBOL(<fs_read1>) INDEX 1.
***      IF sy-subrc IS INITIAL.
***
***        UPDATE zmm_pogrnmiro SET miro_ind = 'X'
***        WHERE id = @<fs_read1>-id.
***      ENDIF.
***    ENDIF.



  ENDMETHOD.

  METHOD cleanup_finalize.

  ENDMETHOD.

ENDCLASS.
