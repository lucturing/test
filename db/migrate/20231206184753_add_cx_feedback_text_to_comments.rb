class AddCxFeedbackTextToComments < ActiveRecord::Migration[7.0]
  def change
    add_column :comments, :cx_feedback_text, :string
  end
end
