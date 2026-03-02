@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Consuption view for PO GNR MIRO'
@Metadata.ignorePropagatedAnnotations: true
@Metadata.allowExtensions: true
@ObjectModel.usageType:{
    serviceQuality: #X,
    sizeCategory: #S,
    dataClass: #MIXED
}
define root view entity ZC_POGRNMIRO
  provider contract transactional_query
  as projection on ZI_POGRNMIRO
{

      @EndUserText.label: 'ID'
  key Id,


      @EndUserText.label: 'Supplier Name'
      Name1,

      @EndUserText.label: 'Supplier'
      @Search.defaultSearchElement: true
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_Supplier', element: 'Supplier' } }]
      Lifnr,

      @EndUserText.label: 'Ap Invoice'
      Ap_inv,

      @EndUserText.label: 'Company Code'
      @Search.defaultSearchElement: true
      bukrs,

      @EndUserText.label: 'PO Type'
      PoType,

      @EndUserText.label: 'Purchasing Organization'
      @Search.defaultSearchElement: true
      Ekorg,

      @EndUserText.label: 'Purchasing Group'
      Ekgrp,

      @EndUserText.label: 'Payment Terms'
      PymtTrm,

      @EndUserText.label: 'Plant'
      @Search.defaultSearchElement: true
      //      @Consumption.filter:{ mandatory:true }
      @Consumption.valueHelpDefinition: [{ entity: { name: 'i_plant', element: 'Plant' } }]
      Plant,

      @EndUserText.label: 'Storage Location'
      Lgort,

      @EndUserText.label: 'Material'
      @Search.defaultSearchElement: true
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_ProductStdVH', element: 'Product' } }]
      Matnr,

      @EndUserText.label: 'PO Quantity'
      @Semantics.quantity.unitOfMeasure : 'unit'
      Quantity,

      @EndUserText.label: 'Unit'
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_UnitOfMeasureStdVH', element: 'UnitOfMeasure' } }]
      Unit,

      @EndUserText.label: 'Batch'
      Batch,

      @EndUserText.label: 'Rate'
      @Semantics.amount.currencyCode : 'Currency'
      Rate,

      @EndUserText.label: 'Currency'
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_CurrencyStdVH', element: 'Currency' } }]
      Currency,

      @EndUserText.label: 'PO Number'
      Ebeln,

      @EndUserText.label: 'GRN Number'
      Mblnr,

      @EndUserText.label: 'GRN Year'
      Mjahr,

      @EndUserText.label: 'MIRO Doc'
      Mirodoc,

      @EndUserText.label: 'MIRO Year'
      MiroYear,

      @EndUserText.label: 'Created By'
      CreatedBy,
      @EndUserText.label: 'Created on Date'
      Createddt,
      CreatedOn,
      miro_ind
}
