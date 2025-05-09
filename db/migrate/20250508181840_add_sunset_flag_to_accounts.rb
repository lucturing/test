class AddSunsetFlagToAccounts < ActiveRecord::Migration[7.0]
  def change
    add_column :accounts, :sunset_at, :datetime
    add_column :accounts, :sunset_method, :string
  end
end
