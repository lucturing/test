BillPayment
  .where.not(transaction_appeared_at: nil)
  .where.not(status: BillPayment::COMPLETED_STATUSES)
  .update_all(status: BillPayment::COMPLETED_STATUS)
