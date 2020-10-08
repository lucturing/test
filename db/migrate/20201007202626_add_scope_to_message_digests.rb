class AddScopeToMessageDigests < ActiveRecord::Migration[6.0]
  def change
    add_column :message_digests, :scope, :string, default: 'user'
    add_index :message_digests, :scope
  end
end
