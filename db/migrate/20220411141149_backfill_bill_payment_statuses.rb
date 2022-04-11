class BackfillBillPaymentStatuses < ActiveRecord::Migration[6.1]
  def change
    default_statuses = BillPayment.pending

    default_statuses.where.not(canceled_at: nil).update_all(
      status: BillPayment::CANCELED_STATUS
    )
    default_statuses.where(canceled_at: nil).where.not(transaction_appeared_at: nil).update_all(
      status: BillPayment::COMPLETED_STATUS
    )
    default_statuses.where('due_date <= ?', 4.months.ago).update_all(
      status: BillPayment::CANCELED_STATUS
    )
    default_statuses.where.not(deprecated_tp_error: nil).update_all(
      status: BillPayment::ERROR_STATUS
    )
  end
end
