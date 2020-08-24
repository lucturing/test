class AddLinkTargetToComments < ActiveRecord::Migration[6.0]
  def change
    add_column :comments, :link_target, :string
  end
end
