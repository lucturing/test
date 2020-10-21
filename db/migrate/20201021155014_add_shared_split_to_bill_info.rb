class AddSharedSplitToBillInfo < ActiveRecord::Migration[6.0]
  def change
    add_column :bill_infos, :shared_split_data, :jsonb, null: false, default: {}
  end
end
