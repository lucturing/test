class RemovePolymorphism < ActiveRecord::Migration[6.0]
  def change
    remove_column :comments, :source_type
    remove_column :comments, :source_id
  end
end
