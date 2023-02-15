class AddScopeToContentUpdates < ActiveRecord::Migration[6.1]
  def change
    add_column :content_updates, :segment, :string, null: :false, default: 'unrestricted'
  end
end
