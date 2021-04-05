class AddContextToCounterparties < ActiveRecord::Migration[6.1]
  def change
    add_column :counterparties,
               :context,
               :string,
               null: false, default: 'transfer'
    add_index :counterparties, :context
  end
end
