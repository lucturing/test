class AddEnvironmentSetupAtToAccounts < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts, :environment_setup_at, :datetime
  end
end
