# == Schema Information
#
# Table name: prediction_feedbacks
#
#  id                 :bigint           not null, primary key
#  notes              :string
#  response           :jsonb
#  reviewed_at        :datetime
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  possible_tran_id   :integer
#  prediction_item_id :integer          not null
#  user_id            :integer          not null
#
# Indexes
#
#  index_prediction_feedbacks_on_prediction_item_id  (prediction_item_id)
#  index_prediction_feedbacks_on_user_id             (user_id)
#
class PredictionFeedback < ApplicationRecord
  belongs_to :prediction_item
  belongs_to :possible_tran, optional: true
  belongs_to :user
  after_create :handle_response

  def handle_response
    return unless prediction_item.source_type == 'RecurringItemStream'
    Predictive::FeedbackResponder.new(feedback: self).process
  end
end
