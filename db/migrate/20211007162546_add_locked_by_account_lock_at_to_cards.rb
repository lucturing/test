class AddLockedByAccountLockAtToCards < ActiveRecord::Migration[6.1]
  def change
    add_column :cards, :locked_by_account_at, :datetime
  end
end
