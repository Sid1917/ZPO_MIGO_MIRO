@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Interface view for PO GNR MIRO'
define root view entity ZI_POGRNMIRO
  as select from zmm_pogrnmiro
{
  key id         as Id,
      lifnr      as Lifnr,
      ap_inv     as Ap_inv,
      name1      as Name1,
      bukrs      as bukrs,
      po_type    as PoType,
      ekorg      as Ekorg,
      ekgrp      as Ekgrp,
      pymt_trm   as PymtTrm,
      plant      as Plant,
      lgort      as Lgort,
      matnr      as Matnr,
      quantity   as Quantity,
      unit       as Unit,
      batch      as Batch,
      currency   as Currency,
      @Semantics.amount.currencyCode: 'Currency'
      rate       as Rate,
      ebeln      as Ebeln,
      mblnr      as Mblnr,
      mjahr      as Mjahr,
      mirodoc    as Mirodoc,
      miro_year  as MiroYear,
      created_by as CreatedBy,
      created_dt as Createddt,
      created_on as CreatedOn,
      miro_ind   as miro_ind
}
where created_dt =  $session.system_date
