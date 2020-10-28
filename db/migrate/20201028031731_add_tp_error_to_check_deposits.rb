class AddTpErrorToCheckDeposits < ActiveRecord::Migration[6.0]
  def change
    add_column :check_deposits, :tp_error, :string
  end
end
