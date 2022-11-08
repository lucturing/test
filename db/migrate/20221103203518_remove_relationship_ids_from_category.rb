class RemoveRelationshipIdsFromCategory < ActiveRecord::Migration[6.1]
  def change
    remove_column :categories, :relationship_id
  end
end
