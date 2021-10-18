class AddNicknameToAccounts < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts, :nickname, :string, default: 'Available to Spend', null: false
  end
end
