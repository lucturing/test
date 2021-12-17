class BackFillAccountOverdraft < ActiveRecord::Migration[6.1]
  def change
    Account
      .not_closed
      .not_demo
      .not_pending_closure
      .where('last_current_balance < 0')
      .map { |account| account.update_consecutive_overdraft_days }
  end
end
