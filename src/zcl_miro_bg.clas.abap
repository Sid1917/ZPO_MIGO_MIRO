CLASS zcl_miro_bg DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .
  PUBLIC SECTION.
    INTERFACES : if_oo_adt_classrun ,
      if_apj_dt_exec_object,
      if_apj_rt_exec_object.
  PROTECTED SECTION.
  PRIVATE SECTION.
    METHODS: update_miro.
ENDCLASS.



CLASS ZCL_MIRO_BG IMPLEMENTATION.


  METHOD if_apj_dt_exec_object~get_parameters.


  ENDMETHOD.


  METHOD if_apj_rt_exec_object~execute.
* " This is the method that will be called by the background job
    DATA: application_log           TYPE REF TO if_bali_log,
          application_log_free_text TYPE REF TO if_bali_free_text_setter.
    TRY.
*        update_miro( ).
        application_log = cl_bali_log=>create_with_header(
                                       header = cl_bali_header_setter=>create( object = 'XYZ' " Use your custom log object/subobject
                                                                               subobject = 'INSERT' ) ).
        application_log_free_text = cl_bali_free_text_setter=>create(
                                        severity = if_bali_constants=>c_severity_information " Or c_severity_success
                                        text     = 'Sample data inserted successfully.' ).

        application_log->add_item( item = application_log_free_text ).
        cl_bali_log_db=>get_instance( )->save_log(
            log                        = application_log
            assign_to_current_appl_job = abap_true  ).

      CATCH cx_root INTO DATA(lx_error).

    ENDTRY.
  ENDMETHOD.


  METHOD if_oo_adt_classrun~main.

    TYPES : BEGIN OF ty_msg,
              docid(10) TYPE c,
              belnr     TYPE belnr_d,
              msgty(1)  TYPE c,
              msg(200)  TYPE c,
            END OF ty_msg.

    DATA : wa_ppomiro       TYPE zmm_pogrnmiro,
           it_pomiro        TYPE TABLE OF zmm_pogrnmiro,
           lv_result        TYPE string,
           it_msg           TYPE STANDARD TABLE OF ty_msg,
           wa_msg           TYPE ty_msg,
           lv_posnr         TYPE posnr,
           lv_gross_amt(13) TYPE p DECIMALS 2,
           lv_tax_amt(13)   TYPE p DECIMALS 2.

    DATA(lv_today) = cl_abap_context_info=>get_system_date( ).

    SELECT * FROM zmm_pogrnmiro
*    WHERE created_on = @lv_today
    WHERE   miro_ind = 'X'
    AND   mirodoc = ''
    INTO TABLE @DATA(it_pogrnmiro).

    SELECT * FROM zmaks_excel_data
   FOR ALL ENTRIES IN @it_pogrnmiro
   WHERE ap_invoice = @it_pogrnmiro-ap_inv
   INTO TABLE @DATA(it_maks).

    DATA ls_invoice TYPE STRUCTURE FOR ACTION IMPORT i_supplierinvoicetp~create.
    DATA lt_invoice TYPE TABLE FOR ACTION IMPORT i_supplierinvoicetp~create.

    DATA: lt_items        LIKE  ls_invoice-%param-_itemswithporeference,
          wa_items        LIKE LINE OF lt_items,
          lv_miro_item(6) TYPE c,
          lv_migo_item(4) TYPE c.

    SORT it_maks BY line_id line_no .

    IF it_pogrnmiro[] IS NOT INITIAL.

      LOOP AT it_pogrnmiro ASSIGNING FIELD-SYMBOL(<fs_miro>).
        TRY.
            DATA(lv_cid) = cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( ).
          CATCH cx_uuid_error.
            "Error handling
        ENDTRY.
        READ TABLE it_maks INTO DATA(wa_maks1) with key ap_invoice = <fs_miro>-ap_inv.
        IF wa_maks1-post_dt IS INITIAL.
          wa_maks1-post_dt =  cl_abap_context_info=>get_system_date(  ).
        ENDIF.


        ls_invoice-%cid = lv_cid.
        ls_invoice-%param-supplierinvoiceiscreditmemo = abap_false.
        ls_invoice-%param-companycode                 = <fs_miro>-bukrs.
        ls_invoice-%param-invoicingparty              = <fs_miro>-Lifnr.
        ls_invoice-%param-postingdate                 = wa_maks1-post_dt.
        ls_invoice-%param-documentdate                = wa_maks1-post_dt.
*        ls_invoice-%param-documentcurrency            = <fs_miro>-Currency.
**        ls_invoice-%param-invoicegrossamount          = <fs_miro>-Quantity * <fs_miro>-Rate.
*        ls_invoice-%param-invoicegrossamount = <fs_maks>-inv_rate .
        ls_invoice-%param-taxiscalculatedautomatically    = abap_true.
        ls_invoice-%param-supplierinvoiceidbyinvcgparty   = <fs_miro>-ap_inv.
*        ls_invoice-%param-BusinessPlace                   = 'MH'.
*        ls_invoice-%param-BusinessSectionCode             = 'LCPL'.
*        ls_invoice-%param-PaymentMethod                   = 'C'.
        ls_invoice-%param-BusinessPlace                   = wa_maks1-bus_place.
        ls_invoice-%param-BusinessSectionCode             = wa_maks1-bus_sec.
        ls_invoice-%param-PaymentMethod                   = wa_maks1-pymt_method.
        ls_invoice-%param-TaxDeterminationDate            = cl_abap_context_info=>get_system_date(  ).
        LOOP AT it_maks ASSIGNING FIELD-SYMBOL(<fs_maks>) WHERE ap_invoice = <fs_miro>-ap_inv.
          lv_posnr += 10 .
          lv_miro_item += 1.
          lv_migo_item += 1.
          lv_miro_item = |{ lv_miro_item ALPHA = IN }|.
          lv_migo_item = |{ lv_migo_item ALPHA = IN }|.
          lv_posnr = |{ lv_posnr ALPHA = IN }|.
          IF <fs_maks>-tax_code = 'X4' OR <fs_maks>-tax_code = 'Y4'.
            lv_tax_amt = <fs_maks>-rate * '0.18' .
          ENDIF.

          lv_gross_amt += <fs_maks>-rate + lv_tax_amt .
          APPEND VALUE #(
           supplierinvoiceitem         = lv_miro_item
           purchaseorder               = <fs_miro>-ebeln
           purchaseorderitem           = lv_posnr
           ReferenceDocument           = <fs_miro>-mblnr
           ReferenceDocumentFiscalYear = <fs_miro>-mjahr
           ReferenceDocumentItem       = lv_migo_item
           documentcurrency            = <fs_maks>-currency
           supplierinvoiceitemamount   = <fs_maks>-rate
           purchaseorderquantityunit   = <fs_maks>-unit_of_measure
           quantityinpurchaseorderunit = <fs_maks>-gr_quantity
           taxcode                     = <fs_maks>-tax_code
         ) TO lt_items.

          ls_invoice-%param-documentcurrency            = <fs_maks>-currency.

          CLEAR : lv_tax_amt , wa_maks1.
        ENDLOOP.
        ls_invoice-%param-invoicegrossamount          = lv_gross_amt.
        ls_invoice-%param-_itemswithporeference = lt_items[].
        INSERT ls_invoice INTO TABLE lt_invoice.
        MODIFY ENTITIES OF I_SupplierInvoiceTP PRIVILEGED
        ENTITY supplierinvoice
        EXECUTE create FROM lt_invoice
        FAILED DATA(ls_failed)
        REPORTED DATA(ls_reported)
        MAPPED DATA(ls_mapped).

        IF ls_failed IS NOT INITIAL.
          LOOP AT ls_reported-supplierinvoice ASSIGNING FIELD-SYMBOL(<ls_reported_deep>).
            lv_result = <ls_reported_deep>-%msg->if_message~get_text( ).
          ENDLOOP.


        ELSE.
          COMMIT ENTITIES BEGIN
          RESPONSE OF i_supplierinvoicetp
          FAILED DATA(lt_commit_failed)
          REPORTED DATA(lt_commit_reported).


          IF lt_commit_reported IS NOT INITIAL.
            LOOP AT lt_commit_reported-supplierinvoice ASSIGNING FIELD-SYMBOL(<ls_invoice>).
              IF <ls_invoice>-SupplierInvoice IS NOT INITIAL.
                <fs_miro>-mirodoc = <ls_invoice>-SupplierInvoice .
                UPDATE zmm_pogrnmiro SET mirodoc = @<fs_miro>-mirodoc,
                                        miro_year = @<ls_invoice>-SupplierInvoiceFiscalYear

                                  WHERE id = @<fs_miro>-id.
                COMMIT WORK.

              ELSE.

              ENDIF.

            ENDLOOP.

          ENDIF.
*        ENDIF.
          COMMIT ENTITIES END.
        ENDIF.

        CLEAR : lt_invoice[], ls_failed , ls_reported , ls_mapped , lt_commit_failed , lt_commit_reported,
        lv_gross_amt, lv_tax_amt, lv_posnr, lv_migo_item, lv_miro_item, lt_commit_reported , lt_commit_failed,
        lt_items .
      ENDLOOP.
    ENDIF.

  ENDMETHOD.


  METHOD  update_miro.

    TYPES : BEGIN OF ty_msg,
              docid(10) TYPE c,
              belnr     TYPE belnr_d,
              msgty(1)  TYPE c,
              msg(200)  TYPE c,
            END OF ty_msg.

    DATA : wa_ppomiro       TYPE zmm_pogrnmiro,
           it_pomiro        TYPE TABLE OF zmm_pogrnmiro,
           lv_result        TYPE string,
           it_msg           TYPE STANDARD TABLE OF ty_msg,
           wa_msg           TYPE ty_msg,
           lv_posnr         TYPE posnr,
           lv_gross_amt(13) TYPE p DECIMALS 2,
           lv_tax_amt(13)   TYPE p DECIMALS 2.

    DATA(lv_today) = cl_abap_context_info=>get_system_date( ).

    SELECT * FROM zmm_pogrnmiro
*    WHERE created_on = @lv_today
    WHERE   miro_ind = 'X'
    AND   mirodoc = ''
    INTO TABLE @DATA(it_pogrnmiro).

    SELECT * FROM zmaks_excel_data
   FOR ALL ENTRIES IN @it_pogrnmiro
   WHERE ap_invoice = @it_pogrnmiro-ap_inv
   INTO TABLE @DATA(it_maks).

    DATA ls_invoice TYPE STRUCTURE FOR ACTION IMPORT i_supplierinvoicetp~create.
    DATA lt_invoice TYPE TABLE FOR ACTION IMPORT i_supplierinvoicetp~create.

    DATA: lt_items        LIKE  ls_invoice-%param-_itemswithporeference,
          wa_items        LIKE LINE OF lt_items,
          lv_miro_item(6) TYPE c,
          lv_migo_item(4) TYPE c.

    SORT it_maks BY line_id line_no .

    IF it_pogrnmiro[] IS NOT INITIAL.

      LOOP AT it_pogrnmiro ASSIGNING FIELD-SYMBOL(<fs_miro>).
        TRY.
            DATA(lv_cid) = cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( ).
          CATCH cx_uuid_error.
            "Error handling
        ENDTRY.
        ls_invoice-%cid = lv_cid.
        ls_invoice-%param-supplierinvoiceiscreditmemo = abap_false.
        ls_invoice-%param-companycode                 = <fs_miro>-bukrs.
        ls_invoice-%param-invoicingparty              = <fs_miro>-Lifnr.
        ls_invoice-%param-postingdate                 = cl_abap_context_info=>get_system_date(  ).
        ls_invoice-%param-documentdate                = cl_abap_context_info=>get_system_date(  ).
*        ls_invoice-%param-documentcurrency            = <fs_miro>-Currency.
**        ls_invoice-%param-invoicegrossamount          = <fs_miro>-Quantity * <fs_miro>-Rate.
*        ls_invoice-%param-invoicegrossamount = <fs_maks>-inv_rate .
        ls_invoice-%param-taxiscalculatedautomatically    = abap_true.
        ls_invoice-%param-supplierinvoiceidbyinvcgparty   = <fs_miro>-ap_inv.
        ls_invoice-%param-BusinessPlace                   = 'MH'.
        ls_invoice-%param-BusinessSectionCode             = 'LCPL'.
        ls_invoice-%param-PaymentMethod                   = 'C'.
        ls_invoice-%param-TaxDeterminationDate            = cl_abap_context_info=>get_system_date(  ).
        LOOP AT it_maks ASSIGNING FIELD-SYMBOL(<fs_maks>) WHERE ap_invoice = <fs_miro>-ap_inv.
          lv_posnr += 10 .
          lv_miro_item += 1.
          lv_migo_item += 1.
          lv_miro_item = |{ lv_miro_item ALPHA = IN }|.
          lv_migo_item = |{ lv_migo_item ALPHA = IN }|.
          lv_posnr = |{ lv_posnr ALPHA = IN }|.
          IF <fs_maks>-tax_code = 'X4' OR <fs_maks>-tax_code = 'Y4'.
            lv_tax_amt = <fs_maks>-rate * '0.18' .
          ENDIF.

          lv_gross_amt += <fs_maks>-rate + lv_tax_amt .
          APPEND VALUE #(
           supplierinvoiceitem         = lv_miro_item
           purchaseorder               = <fs_miro>-ebeln
           purchaseorderitem           = lv_posnr
           ReferenceDocument           = <fs_miro>-mblnr
           ReferenceDocumentFiscalYear = <fs_miro>-mjahr
           ReferenceDocumentItem       = lv_migo_item
           documentcurrency            = <fs_maks>-currency
           supplierinvoiceitemamount   = <fs_maks>-rate
           purchaseorderquantityunit   = <fs_maks>-unit_of_measure
           quantityinpurchaseorderunit = <fs_maks>-gr_quantity
           taxcode                     = <fs_maks>-tax_code
         ) TO lt_items.

          ls_invoice-%param-documentcurrency            = <fs_maks>-currency.

          CLEAR : lv_tax_amt .
        ENDLOOP.
        ls_invoice-%param-invoicegrossamount          = lv_gross_amt.
        ls_invoice-%param-_itemswithporeference = lt_items[].
        INSERT ls_invoice INTO TABLE lt_invoice.
        MODIFY ENTITIES OF I_SupplierInvoiceTP PRIVILEGED
        ENTITY supplierinvoice
        EXECUTE create FROM lt_invoice
        FAILED DATA(ls_failed)
        REPORTED DATA(ls_reported)
        MAPPED DATA(ls_mapped).

        IF ls_failed IS NOT INITIAL.
          LOOP AT ls_reported-supplierinvoice ASSIGNING FIELD-SYMBOL(<ls_reported_deep>).
            lv_result = <ls_reported_deep>-%msg->if_message~get_text( ).
          ENDLOOP.


        ELSE.
          COMMIT ENTITIES BEGIN
          RESPONSE OF i_supplierinvoicetp
          FAILED DATA(lt_commit_failed)
          REPORTED DATA(lt_commit_reported).


          IF lt_commit_reported IS NOT INITIAL.
            LOOP AT lt_commit_reported-supplierinvoice ASSIGNING FIELD-SYMBOL(<ls_invoice>).
              IF <ls_invoice>-SupplierInvoice IS NOT INITIAL.
                <fs_miro>-mirodoc = <ls_invoice>-SupplierInvoice .
                UPDATE zmm_pogrnmiro SET mirodoc = @<fs_miro>-mirodoc,
                                        miro_year = @<ls_invoice>-SupplierInvoiceFiscalYear

                                  WHERE id = @<fs_miro>-id.
                COMMIT WORK.

              ELSE.

              ENDIF.

            ENDLOOP.

          ENDIF.
*        ENDIF.
          COMMIT ENTITIES END.
        ENDIF.

        CLEAR : lt_invoice[], ls_failed , ls_reported , ls_mapped , lt_commit_failed , lt_commit_reported,
        lv_gross_amt, lv_tax_amt, lv_posnr, lv_migo_item, lv_miro_item, lt_commit_reported , lt_commit_failed,
        lt_items .
      ENDLOOP.
    ENDIF.

  ENDMETHOD.
ENDCLASS.
