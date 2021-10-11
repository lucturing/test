class AddEnabledFeaturesToAccount < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts, :enabled_bank_features, :text, array: true, null: false, default: []
  end
end
