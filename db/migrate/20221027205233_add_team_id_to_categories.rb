class AddTeamIdToCategories < ActiveRecord::Migration[6.1]
  def change
    add_reference :categories, :team
    change_column_null :categories, :relationship_id, null: true
  end
end
