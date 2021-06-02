class AddFirstAchTimestamps < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts, :first_ach_deposit_processed_at, :datetime
    add_column :accounts, :first_ach_deposit_posted_at, :datetime
    add_column :accounts, :first_ach_deposit_available_at, :datetime

    Account.where.not(initially_funded_at: nil).update_all(
      [
        'first_ach_deposit_processed_at = initially_funded_at',
        'first_ach_deposit_posted_at = initially_funded_at',
        'first_ach_deposit_available_at = initially_funded_at'
      ].join(', ')
    )
  end
end
