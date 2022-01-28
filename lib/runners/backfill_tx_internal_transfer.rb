Tran
  .joins(:transfer)
  .where(transfers: { source_type: 'InternalAdjustment' })
  .update_all(internal_adjustment: true)
