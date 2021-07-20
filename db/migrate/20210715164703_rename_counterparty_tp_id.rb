class RenameCounterpartyTpId < ActiveRecord::Migration[6.1]
  def change
    rename_column :counterparties, :tp_id, :archived_tp_id
  end
end
