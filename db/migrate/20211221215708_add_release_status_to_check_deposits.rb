class AddReleaseStatusToCheckDeposits < ActiveRecord::Migration[6.1]
  def change
    add_column :check_deposits, :release_status, :string
  end
end
