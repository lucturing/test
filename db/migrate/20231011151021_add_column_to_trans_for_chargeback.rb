class AddColumnToTransForChargeback < ActiveRecord::Migration[7.0]
  def change
    add_column :tran_events, :is_chargeback, :boolean, default: false
    add_column :trans, :is_chargeback, :boolean, default: false
  end
end
