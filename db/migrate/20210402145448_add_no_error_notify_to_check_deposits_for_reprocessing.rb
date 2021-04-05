class AddNoErrorNotifyToCheckDepositsForReprocessing < ActiveRecord::Migration[
  6.1
]
  def change
    add_column :check_deposits,
               :no_error_notify,
               :boolean,
               null: false, default: false
  end
end
