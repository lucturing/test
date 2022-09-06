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
require 'rails_helper'

RSpec.describe RiskDatum, type: :model do
  let(:user) { create(:user) }
  let(:subject) { build(:risk_datum, source: user) }

  describe '#update_fraud' do
    it 'updates fraud notifs when created' do
      expect(Notifications::Event).to receive(:instrument).with(
        'fraud.update',
        user_id: user.id
      )
      subject.save
    end
  end
end
