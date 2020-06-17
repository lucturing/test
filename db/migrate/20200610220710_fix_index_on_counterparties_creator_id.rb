class FixIndexOnCounterpartiesCreatorId < ActiveRecord::Migration[6.0]
  def change
    remove_index :counterparties, :creator_id
    add_index :counterparties, :creator_id
  end
end
