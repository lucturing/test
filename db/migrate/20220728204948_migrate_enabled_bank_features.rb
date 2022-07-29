class MigrateEnabledBankFeatures < ActiveRecord::Migration[6.1]
  def change
    rename_column :accounts, :enabled_bank_features, :deprecated_enabled_bank_features
    Account.fbo.open.find_each do |a|
      Accounts::FeatureGate::Updater.new(account: a).process
      a.reload
      a.deprecated_enabled_bank_features.map do |f|
        feature = a.bank_features.find_by(name: f)
        next unless feature
        feature.enable!
      end
    end
  end
end
