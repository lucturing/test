class BackfillBillPaymentStatuses < ActiveRecord::Migration[6.1]
  def change
    BillPayment
      .pending
      .where('due_date <= ?', 4.months.ago)
      .update_all(status: BillPayment::EXPIRED_STATUS)
    BillPayment
      .pending
      .where(canceled_at: nil)
      .where.not(transaction_appeared_at: nil)
      .update_all(status: BillPayment::COMPLETED_STATUS)
    BillPayment
      .pending
      .where.not(deprecated_tp_error: nil)
      .update_all(status: BillPayment::ERROR_STATUS)
    BillPayment
      .pending
      .where.not(canceled_at: nil)
      .update_all(status: BillPayment::CANCELED_STATUS)
  end
end
