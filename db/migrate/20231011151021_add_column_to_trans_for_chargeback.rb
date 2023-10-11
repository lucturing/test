class AddColumnToTransForChargeback < ActiveRecord::Migration[7.0]
  def change
    add_column :tran_events, :chargeback_type, :string
    add_column :trans, :chargeback_type, :string
  end
end
