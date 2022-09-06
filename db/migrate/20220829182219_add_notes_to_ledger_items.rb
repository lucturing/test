class AddNotesToLedgerItems < ActiveRecord::Migration[6.1]
  def change
    add_column :ledger_items, :notes, :string
  end
end
