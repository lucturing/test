class ChangeNameOnBcp < ActiveRecord::Migration[6.0]
  def change
    change_column :bill_counterparties, :name, :string, null: true
  end
end
