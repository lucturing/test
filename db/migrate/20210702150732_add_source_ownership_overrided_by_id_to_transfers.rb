class AddSourceOwnershipOverridedByIdToTransfers < ActiveRecord::Migration[6.1]
  def change
    add_column :transfers, :source_ownership_overrider_id, :integer
    add_column :transfers, :source_ownership_overrider_type, :string
  end
end
