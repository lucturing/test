class ChangeBillsOriginalTransIdToPolySource < ActiveRecord::Migration[6.0]
  def change
    rename_column :bills, :original_trans_id, :source_id
    add_column :bills, :source_type, :string
    add_index :bills, %i[source_type source_id]
  end
end
