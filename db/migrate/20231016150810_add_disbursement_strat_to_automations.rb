class AddDisbursementStratToAutomations < ActiveRecord::Migration[7.0]
  def change
    add_column :automations, :disbursement_strategy, :string, null: false, default: 'user_defined'
  end
end
