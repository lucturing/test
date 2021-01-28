class ChangeDefaultPaymentMethod < ActiveRecord::Migration[6.0]
  def change
    change_column :bill_counterparties,
                  :payment_method,
                  :string,
                  null: false, default: 'tracked'
  end
end
