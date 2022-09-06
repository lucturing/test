# == Schema Information
#
# Table name: risk_data
#
#  id          :bigint           not null, primary key
#  result      :jsonb            not null
#  source_type :string           not null
#  system      :string           not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  source_id   :integer          not null
#
# Indexes
#
#  index_risk_data_on_source_id_and_source_type  (source_id,source_type)
#
class RiskDatum < ApplicationRecord
  belongs_to :source, polymorphic: true

  after_create :update_fraud

  def update_fraud
    return unless source_type == 'User'
    Notifications::Event.instrument(
      Notifications::Event::FRAUD_DATA_UPDATE,
      user_id: source_id
    )
  end
end
