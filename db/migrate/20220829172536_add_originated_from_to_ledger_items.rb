class AddOriginatedFromToLedgerItems < ActiveRecord::Migration[6.1]
  def change
    add_column :ledger_items, :originated_from, :string
  end
end
