class AddCompletionEstimateToCheckDeposits < ActiveRecord::Migration[6.0]
  def change
    add_column :check_deposits, :completion_estimate, :datetime
  end
end
