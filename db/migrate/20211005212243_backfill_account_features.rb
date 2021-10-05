class BackfillAccountFeatures < ActiveRecord::Migration[6.1]
  def up
    Bank.find_each do |bank|
      bank.accounts.update_all(
        enabled_bank_features: bank.active_features
      )
    end
  end

  def down
    # no-op
  end
end
