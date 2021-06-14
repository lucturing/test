class AddAdditionalFieldsToCards < ActiveRecord::Migration[6.1]
  def change
    add_column :cards, :pin_is_set, :boolean, default: false, null: false
    add_column :cards, :terminated_at, :datetime
    add_column :cards, :termination_reason, :string
    add_column :cards, :first_transaction_at, :datetime
    add_index :cards, :activated_at
  end
end
