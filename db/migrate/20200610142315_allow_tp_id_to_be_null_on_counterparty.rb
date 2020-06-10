class AllowTpIdToBeNullOnCounterparty < ActiveRecord::Migration[6.0]
  def change
    remove_column :counterparties, :tp_id
    add_column :counterparties, :tp_id, :string
    add_index :counterparties, :tp_id
  end
end
