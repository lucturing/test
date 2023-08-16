class AddTypeToAutomationsForSti < ActiveRecord::Migration[7.0]
  def change
    add_column :automations, :type, :string, null: false, default: 'Paycheck'
    add_index :automations, :type
  end
end
