class RenameCashedOnToTransactionAppearedAtOnBillPayments < ActiveRecord::Migration[
  6.0
]
  def change
    rename_column :bill_payments, :cashed_on, :transaction_appeared_at
  end
end
