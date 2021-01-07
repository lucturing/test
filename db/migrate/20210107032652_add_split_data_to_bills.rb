class AddSplitDataToBills < ActiveRecord::Migration[6.0]
  def change
    add_column :bills, :split_data, :jsonb, null: false, default: {}
  end
end
