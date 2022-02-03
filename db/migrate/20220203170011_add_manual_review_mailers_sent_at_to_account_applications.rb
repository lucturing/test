class AddManualReviewMailersSentAtToAccountApplications < ActiveRecord::Migration[6.1]
  def change
    add_column :account_applications, :last_manual_review_mailers_sent_at, :datetime 
  end
end
