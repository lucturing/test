class AddForeignTransactionFieldToCardEvent < ActiveRecord::Migration[7.0]
  def change
    add_column :card_events, :foreign_transaction, :boolean, default: false, null: false
  end
end
