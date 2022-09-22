class AddReviewPromptedAtToUsers < ActiveRecord::Migration[6.1]
  def change
    add_column :users, :store_review_prompted_at, :datetime
  end
end
