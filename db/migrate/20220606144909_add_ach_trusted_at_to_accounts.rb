class AddAchTrustedAtToAccounts < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts, :ach_trusted_at, :datetime
  end
end
