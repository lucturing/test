class AddChatbotFieldsToComments < ActiveRecord::Migration[7.0]
  def change
    add_column :comments, :flagged_for_sam, :boolean, default: false, null: false
    add_column :comments, :sam_processed_at, :datetime
    add_column :comments, :user_rating, :integer
    add_column :comments, :user_rated_at, :datetime
    add_column :comments, :external_api_log_id, :integer
  end
end
