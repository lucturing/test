class AddScopeToCounterparties < ActiveRecord::Migration[6.0]
  def change
    add_column :counterparties, :scope, :string, null: true, default: 'personal'
  end
end
