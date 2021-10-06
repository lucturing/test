class BackfillAccountFeatures < ActiveRecord::Migration[6.1]
  def up
    Bank.all.pluck(:id).each do |id|
      Accounts::FeatureGateUpdaterJob.perform_later(bank_id: id)
    end
  end

  def down
    # no-op
  end
end
