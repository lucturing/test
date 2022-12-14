class CreateAppReviewRequests < ActiveRecord::Migration[6.1]
  def change
    create_table :app_review_requests do |t|
      t.datetime :processed_at
      t.string :processing_errors
      t.bigint :user_id, null: false
      t.string :modality

      t.timestamps
    end

    add_index :app_review_requests, :user_id
  end
end
