class AddCreatorToTransfers < ActiveRecord::Migration[6.0]
  def change
    add_column :transfers, :creator_id, :integer, null: false
    add_column :transfers, :creator_type, :string, null: false

    add_index :transfers, %i[creator_id creator_type]
  end
end
