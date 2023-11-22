class AddFteRelatedFieldsToAccounts < ActiveRecord::Migration[7.0]
  def change
    add_column :accounts, :has_had_bill, :boolean, default: false
    add_column :accounts, :has_had_goal, :boolean, default: false
    add_column :accounts, :has_had_transfer, :boolean, default: false
  end
end
