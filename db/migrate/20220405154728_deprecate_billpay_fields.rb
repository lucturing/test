class DeprecateBillpayFields < ActiveRecord::Migration[6.1]
  def change
    remove_index :bill_payments, [:bill_counterparty_id]
    remove_index :bill_payments, [:deliver_by_date]
    remove_index :bill_payments, [:from_id, :from_type]
    remove_index :bill_payments, [:send_date, :processed_at]
    remove_index :bill_payments, [:tp_id]
    remove_index :bill_payments, [:tp_status]
    remove_index :bill_payments, [:will_deliver]
    
    rename_column :bill_payments, :creator_id, :deprecated_creator_id
    rename_column :bill_payments, :deliver_by_date, :deprecated_deliver_by_date
    rename_column :bill_payments, :from_type, :deprecated_from_type
    rename_column :bill_payments, :from_id, :deprecated_from_id
    rename_column :bill_payments, :original_send_date, :deprecated_original_send_date
    rename_column :bill_payments, :send_date, :deprecated_send_date
    rename_column :bill_payments, :tp_error, :deprecated_tp_error
    rename_column :bill_payments, :tp_status, :deprecated_tp_status
    rename_column :bill_payments, :tp_id, :deprecated_tp_id
    rename_column :bill_payments, :will_deliver, :deprecated_will_deliver
    rename_column :bill_payments, :bill_counterparty_id, :deprecated_bill_counterparty_id
    
    change_column_null :bill_payments, :deprecated_from_type, true
    change_column_null :bill_payments, :deprecated_will_deliver, true
    change_column_null :bill_payments, :deprecated_creator_id, true
    change_column_null :bill_payments, :deprecated_from_id, true
    change_column_null :bill_payments, :deprecated_send_date, true
  end
end