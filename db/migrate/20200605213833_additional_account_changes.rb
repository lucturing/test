class AdditionalAccountChanges < ActiveRecord::Migration[6.0]
  def change
    remove_column :accounts, :last_current_balance
    add_column :accounts, :name, :string
    add_column :accounts, :tp_locked, :boolean
    add_column :accounts, :tp_funded, :boolean
    add_column :accounts, :tp_type, :string
  end
end
