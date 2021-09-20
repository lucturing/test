class AddMoreFeaturesToBanks < ActiveRecord::Migration[6.1]
  def change
    add_column :banks, :billpay_check, :boolean, null: false, default: false
    add_column :banks, :billpay_ach, :boolean, null: false, default: false

    Bank.find_by(name: 'LendingClub Bank').update(billpay_check: true, billpay_ach: true)
  end
end
