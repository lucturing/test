class RelaxUniquenessOnAstraId < ActiveRecord::Migration[7.0]
  def change
    remove_index :counterparties, :astra_id
    add_index :counterparties, :astra_id
    add_index :counterparties, [:astra_id, :creator_id, :deleted_at], unique: true, name: 'cp_astra_unique'
  end
end
