class AddLockFieldsToAccounts < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts, :zeta_locked_at, :datetime
    add_column :accounts, :lock_type, :string

    add_index :accounts, :zeta_locked_at
    add_index :accounts, :lock_type
  end
end
