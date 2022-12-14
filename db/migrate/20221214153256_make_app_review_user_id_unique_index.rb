class MakeAppReviewUserIdUniqueIndex < ActiveRecord::Migration[6.1]
  def change
    remove_index :app_review_requests, :user_id
    add_index :app_review_requests, :user_id, unique: true
  end
end
