class AddTpStatusToCheckDeposits < ActiveRecord::Migration[6.0]
  def change
    add_column :check_deposits, :tp_status, :string
    add_index :check_deposits, :tp_status
  end
end
