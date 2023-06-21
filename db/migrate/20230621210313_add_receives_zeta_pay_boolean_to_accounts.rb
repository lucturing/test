class AddReceivesZetaPayBooleanToAccounts < ActiveRecord::Migration[7.0]
  def change
    add_column :accounts, :zeta_pay_eligible, :boolean, default: false, null: false
  end
end
