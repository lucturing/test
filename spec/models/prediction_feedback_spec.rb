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
require 'rails_helper'

RSpec.describe PredictionFeedback, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
