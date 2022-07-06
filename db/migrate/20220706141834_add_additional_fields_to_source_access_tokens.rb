class AddAdditionalFieldsToSourceAccessTokens < ActiveRecord::Migration[6.1]
  def change
    add_column :source_access_tokens, :active, :boolean
    add_column :source_access_tokens, :needs_deleted, :boolean
    add_column :source_access_tokens, :deleted_at, :datetime
    add_column :source_access_tokens, :source_type, :string
    add_column :source_access_tokens, :source_id, :integer
  end
end
