class AddBillReserveTargetInCentsToAccounts < ActiveRecord::Migration[6.0]
  def change
    add_column :accounts,
               :bill_reserve_target_in_cents,
               :integer,
               null: false, default: 0
  end
end
