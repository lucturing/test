class ChangeBillToPolymorhpicOnRis < ActiveRecord::Migration[6.1]
  def change
    rename_column :recurring_item_streams, :bill_id, :result_id
    add_column :recurring_item_streams, :result_type, :string
    add_index :recurring_item_streams, [:result_id, :result_type]
  end
end
