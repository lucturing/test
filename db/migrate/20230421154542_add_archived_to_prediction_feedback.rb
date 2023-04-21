class AddArchivedToPredictionFeedback < ActiveRecord::Migration[6.1]
  def change
    add_column :prediction_feedbacks, :reviewed_at, :datetime
    add_column :prediction_feedbacks, :notes, :string
  end
end
