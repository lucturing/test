class SeedMasterCategories < ActiveRecord::Migration[6.0]
  def up
    Relationship.all.map { |rel| Category.generate_for_relationship(rel) }
  end

  def down
    Category.delete_all
  end
end
