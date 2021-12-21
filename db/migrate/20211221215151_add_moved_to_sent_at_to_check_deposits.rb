class AddMovedToSentAtToCheckDeposits < ActiveRecord::Migration[6.1]
  def change
    add_column :check_deposits, :sent_at, :datetime
  end
end
