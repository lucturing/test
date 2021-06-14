class BackfillAccountIdOnGoals < ActiveRecord::Migration[6.1]
  def change
    Goal.all.map do |goal|
      next unless goal.creator

      goal.update(account_id: goal.creator.main_account.id)
    end
  end
end
