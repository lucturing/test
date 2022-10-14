class RemoveGroupTypeField < ActiveRecord::Migration[6.1]
  def change
    remove_column :teams, :group_type
  end
end
